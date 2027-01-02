; Another program for a task, beside `async_work.ll`. Each has a thread of its own that reads what it prints until it ends, as that may take long, and the four for
; files would have nothing left.
;
; The last word of a job says how far it is: 0 not started, above 0 the number of the program, -1 nobody waits any more, -2 it has ended, and -3 it was told to end. The
; number may be given to another program as soon as the thread has asked for how it ended. So it asks only when nobody can be about to stop that number.

; what was read so far, how much of it, and for how much there is room
%wyve.said = type { ptr, i64, i64 }

; one more piece of what comes through the pipe. NO at its end
define weak_odr hidden i1 @wyve_work_hear(i32 %fd, ptr %said) nounwind {
entry:
  %lp = getelementptr %wyve.said, ptr %said, i64 0, i32 1
  %cp = getelementptr %wyve.said, ptr %said, i64 0, i32 2
  %had = load ptr, ptr %said
  %n = load i64, ptr %lp
  %cap = load i64, ptr %cp
  %need = add i64 %n, 4096
  %small = icmp ugt i64 %need, %cap
  br i1 %small, label %grow, label %read
grow:
  %twice = shl i64 %cap, 1
  %least = add i64 %n, 65536
  %new = call i64 @llvm.umax.i64(i64 %twice, i64 %least)
  %more = call ptr @realloc(ptr %had, i64 %new)
  %none = icmp eq ptr %more, null
  br i1 %none, label %stop, label %grown
stop:
  call void @llvm.trap()
  unreachable
grown:
  store ptr %more, ptr %said
  store i64 %new, ptr %cp
  br label %read
read:
  %text = phi ptr [ %had, %entry ], [ %more, %grown ], [ %text, %failed ]
  %room = phi i64 [ %cap, %entry ], [ %new, %grown ], [ %room, %failed ]
  %at = getelementptr i8, ptr %text, i64 %n
  %left = sub i64 %room, %n
  %most = call i64 @llvm.umin.i64(i64 %left, i64 1073741824)
  %got = call i64 @read(i32 %fd, ptr %at, i64 %most)
  %some = icmp sgt i64 %got, 0
  br i1 %some, label %yes, label %ask
ask:
  %bad = icmp slt i64 %got, 0
  br i1 %bad, label %failed, label %no
failed:
  ; a signal came in between
  %e = call i32 @wyve_work_errno()
  %signal = icmp eq i32 %e, 4
  br i1 %signal, label %read, label %no
yes:
  %next = add i64 %n, %got
  store i64 %next, ptr %lp
  ret i1 true
no:
  ret i1 false
}

; starts it with nothing to read and with pipes for what it prints. Gives what `errno` would be, or 0
define weak_odr hidden i32 @wyve_work_spawn(ptr %job, i32 %out, i32 %err, ptr %pid) nounwind {
entry:
  ; larger than these are on any system
  %actions = alloca [64 x i64], align 16
  %how = alloca [64 x i64], align 16
  %pp = getelementptr %wyve.job, ptr %job, i64 0, i32 3
  %path = load ptr, ptr %pp
  %tp = getelementptr %wyve.job, ptr %job, i64 0, i32 4
  %text = load ptr, ptr %tp
  %np = getelementptr %wyve.job, ptr %job, i64 0, i32 5
  %length = load i64, ptr %np
  ; no more arguments than bytes, as there is a zero behind each
  %many = add i64 %length, 2
  %size = shl i64 %many, 3
  %argv = call ptr @wyve_async_more(i64 %size)
  store ptr %path, ptr %argv
  br label %each
each:
  %at = phi i64 [ 0, %entry ], [ %next, %one ]
  %k = phi i64 [ 1, %entry ], [ %k1, %one ]
  %slot = getelementptr ptr, ptr %argv, i64 %k
  %end = icmp uge i64 %at, %length
  br i1 %end, label %go, label %one
one:
  %arg = getelementptr i8, ptr %text, i64 %at
  store ptr %arg, ptr %slot
  %long = call i64 @strlen(ptr %arg)
  %past = add i64 %at, %long
  %next = add i64 %past, 1
  %k1 = add i64 %k, 1
  br label %each
go:
  store ptr null, ptr %slot
  %a = call i32 @posix_spawn_file_actions_init(ptr %actions)
  %b = call i32 @posix_spawn_file_actions_addopen(ptr %actions, i32 0, ptr @wyve_work_empty, i32 0, i16 0)
  %c = call i32 @posix_spawn_file_actions_adddup2(ptr %actions, i32 %out, i32 1)
  %d = call i32 @posix_spawn_file_actions_adddup2(ptr %actions, i32 %err, i32 2)
  %e = call i32 @posix_spawnattr_init(ptr %how)
  %f = call i32 @posix_spawnattr_setflags(ptr %how, i16 CLOSES)
  %env = ENVIRON
  %r = call i32 @posix_spawn(ptr %pid, ptr %path, ptr %actions, ptr %how, ptr %argv, ptr %env)
  %g = call i32 @posix_spawnattr_destroy(ptr %how)
  %h = call i32 @posix_spawn_file_actions_destroy(ptr %actions)
  call void @free(ptr %argv)
  ret i32 %r
}
@wyve_work_empty = linkonce_odr hidden unnamed_addr constant [10 x i8] c"/dev/null\00"

; Runs it to its end. In the job is then a byte that is 0, how it ended, how much it printed, that, and what it printed as errors. Without any text it did not start, and
; the word behind the length says why: 2 there is no such program, 1 anything else.
define weak_odr hidden void @wyve_work_process(ptr %job) nounwind {
entry:
  %out = alloca [2 x i32]
  %err = alloca [2 x i32]
  %pid = alloca i32
  %status = alloca i32
  %ask = alloca [2 x { i32, i16, i16 }], align 8
  %a = alloca %wyve.said
  %b = alloca %wyve.said
  %info = alloca [64 x i64], align 16
  %tp = getelementptr %wyve.job, ptr %job, i64 0, i32 4
  %np = getelementptr %wyve.job, ptr %job, i64 0, i32 5
  %wp = getelementptr %wyve.job, ptr %job, i64 0, i32 6
  %sp = getelementptr %wyve.job, ptr %job, i64 0, i32 7
  %far = load atomic i64, ptr %sp acquire, align 8
  %gone = icmp ne i64 %far, 0
  br i1 %gone, label %nothing, label %first
first:
  %p = call i32 PIPE(ptr %out PIPED)
  %pok = icmp eq i32 %p, 0
  br i1 %pok, label %second, label %nothing
second:
  %or = load i32, ptr %out
  %owp = getelementptr i32, ptr %out, i64 1
  %ow = load i32, ptr %owp
  %q = call i32 PIPE(ptr %err PIPED)
  %qok = icmp eq i32 %q, 0
  br i1 %qok, label %start, label %one
one:
  %c1 = call i32 @close(i32 %or)
  %c2 = call i32 @close(i32 %ow)
  br label %nothing
start:
  %er = load i32, ptr %err
  %ewp = getelementptr i32, ptr %err, i64 1
  %ew = load i32, ptr %ewp
  %why = call i32 @wyve_work_spawn(ptr %job, i32 %ow, i32 %ew, ptr %pid)
  %c3 = call i32 @close(i32 %ow)
  %c4 = call i32 @close(i32 %ew)
  %runs = icmp eq i32 %why, 0
  br i1 %runs, label %running, label %failed
failed:
  %c5 = call i32 @close(i32 %or)
  %c6 = call i32 @close(i32 %er)
  ; ENOENT, and ENOTDIR for what lies in something that is no folder
  %isNone = icmp eq i32 %why, 2
  %isIn = icmp eq i32 %why, 20
  %isNot = or i1 %isNone, %isIn
  %what = select i1 %isNot, i64 2, i64 1
  br label %nothing
nothing:
  %says = phi i64 [ 1, %entry ], [ 1, %first ], [ 1, %one ], [ %what, %failed ]
  store ptr null, ptr %tp
  store i64 %says, ptr %wp
  ret void
running:
  %id = load i32, ptr %pid
  %id64 = zext i32 %id to i64
  %was = cmpxchg ptr %sp, i64 0, i64 %id64 acq_rel acquire, align 8
  %known = extractvalue { i64, i1 } %was, 1
  br i1 %known, label %hears, label %late
late:
  ; who waited went while it started, and could not know its number
  %l = call i32 @kill(i32 %id, i32 15)
  br label %hears
hears:
  call void @llvm.memset.p0.i64(ptr %a, i8 0, i64 24, i1 false)
  call void @llvm.memset.p0.i64(ptr %b, i8 0, i64 24, i1 false)
  ; room for what stands before it
  %alp = getelementptr %wyve.said, ptr %a, i64 0, i32 1
  %blp = getelementptr %wyve.said, ptr %b, i64 0, i32 1
  store i64 17, ptr %alp
  %fd2 = getelementptr { i32, i16, i16 }, ptr %ask, i64 1
  store { i32, i16, i16 } { i32 0, i16 1, i16 0 }, ptr %ask
  store { i32, i16, i16 } { i32 0, i16 1, i16 0 }, ptr %fd2
  store i32 %or, ptr %ask
  store i32 %er, ptr %fd2
  br label %each
each:
  ; what is at its end has the number -1, and nobody looks at that
  %f1 = load i32, ptr %ask
  %f2 = load i32, ptr %fd2
  %both = and i32 %f1, %f2
  %ended = icmp eq i32 %both, -1
  br i1 %ended, label %over, label %poll
poll:
  %r = call i32 @poll(ptr %ask, i64 2, i32 -1)
  %ready = icmp sgt i32 %r, 0
  br i1 %ready, label %look, label %each
look:
  %r1p = getelementptr { i32, i16, i16 }, ptr %ask, i64 0, i32 2
  %r1 = load i16, ptr %r1p
  %is1 = icmp ne i16 %r1, 0
  br i1 %is1, label %hear1, label %look2
hear1:
  %h1 = call i1 @wyve_work_hear(i32 %f1, ptr %a)
  br i1 %h1, label %look2, label %end1
end1:
  %c7 = call i32 @close(i32 %f1)
  store i32 -1, ptr %ask
  br label %look2
look2:
  %r2p = getelementptr { i32, i16, i16 }, ptr %fd2, i64 0, i32 2
  %r2 = load i16, ptr %r2p
  %is2 = icmp ne i16 %r2, 0
  br i1 %is2, label %hear2, label %each
hear2:
  %h2 = call i1 @wyve_work_hear(i32 %f2, ptr %b)
  br i1 %h2, label %each, label %end2
end2:
  %c8 = call i32 @close(i32 %f2)
  store i32 -1, ptr %fd2
  br label %each
over:
  ; until it has ended, and its number stays its own
  %w = call i32 @waitid(i32 1, i32 %id, ptr %info, i32 STAYS)
  %wbad = icmp ne i32 %w, 0
  br i1 %wbad, label %werr, label %agree
werr:
  %we = call i32 @wyve_work_errno()
  %wsignal = icmp eq i32 %we, 4
  br i1 %wsignal, label %over, label %agree
agree:
  br i1 %known, label %tell, label %reap
tell:
  %then = atomicrmw xchg ptr %sp, i64 -2 acq_rel, align 8
  %stopping = icmp eq i64 %then, -1
  br i1 %stopping, label %until, label %reap
until:
  ; somebody is just telling it to end
  %now = load atomic i64, ptr %sp acquire, align 8
  %told = icmp eq i64 %now, -3
  br i1 %told, label %reap, label %rest
rest:
  %y = call i32 @sched_yield()
  br label %until
reap:
  %x = call i32 @waitpid(i32 %id, ptr %status, i32 0)
  %xbad = icmp slt i32 %x, 0
  br i1 %xbad, label %xerr, label %known.status
xerr:
  %xe = call i32 @wyve_work_errno()
  %xsignal = icmp eq i32 %xe, 4
  br i1 %xsignal, label %reap, label %lost
lost:
  ; the program has said that it does not want to know how others end
  store i32 0, ptr %status
  br label %known.status
known.status:
  ; what it gave, or as in a shell 128 and the signal that ended it
  %st = load i32, ptr %status
  %sig = and i32 %st, 127
  %high = lshr i32 %st, 8
  %gave = and i32 %high, 255
  %by = add i32 %sig, 128
  %plain = icmp eq i32 %sig, 0
  %code = select i1 %plain, i32 %gave, i32 %by
  %code64 = zext i32 %code to i64
  %al = load i64, ptr %alp
  %bl = load i64, ptr %blp
  %whole = add i64 %al, %bl
  %at = load ptr, ptr %a
  %all = call ptr @realloc(ptr %at, i64 %whole)
  %none = icmp eq ptr %all, null
  br i1 %none, label %stop, label %write
stop:
  call void @llvm.trap()
  unreachable
write:
  store i8 0, ptr %all
  %sat = getelementptr i8, ptr %all, i64 1
  store i64 %code64, ptr %sat, align 1
  %lat = getelementptr i8, ptr %all, i64 9
  %printed = sub i64 %al, 17
  store i64 %printed, ptr %lat, align 1
  %eat = getelementptr i8, ptr %all, i64 %al
  %bt = load ptr, ptr %b
  call void @llvm.memcpy.p0.p0.i64(ptr %eat, ptr %bt, i64 %bl, i1 false)
  call void @free(ptr %bt)
  store ptr %all, ptr %tp
  store i64 %whole, ptr %np
  ret void
}

define weak_odr hidden ptr @wyve_work_process_thread(ptr %job) nounwind {
  call void @wyve_work_process(ptr %job)
  %outp = getelementptr [2 x i32], ptr @wyve_work_back, i64 0, i64 1
  %out = load i32, ptr %outp
  %sent = call i1 @wyve_work_put(i32 %out, ptr %job)
  ret ptr null
}

; the thread for one. Where there is none to be had it did not start
define weak_odr hidden void @wyve_work_run(ptr %job) nounwind {
  %id = alloca ptr
  %r = call i32 @pthread_create(ptr %id, ptr null, ptr @wyve_work_process_thread, ptr %job)
  %ok = icmp eq i32 %r, 0
  br i1 %ok, label %started, label %not
started:
  %t = load ptr, ptr %id
  %d = call i32 @pthread_detach(ptr %t)
  ret void
not:
  %tp = getelementptr %wyve.job, ptr %job, i64 0, i32 4
  store ptr null, ptr %tp
  %outp = getelementptr [2 x i32], ptr @wyve_work_back, i64 0, i64 1
  %out = load i32, ptr %outp
  %sent = call i1 @wyve_work_put(i32 %out, ptr %job)
  ret void
}

; nobody waits for it any more
define weak_odr hidden void @wyve_work_drop(ptr %job) nounwind {
  %kp = getelementptr %wyve.job, ptr %job, i64 0, i32 2
  %kind = load i64, ptr %kp
  %runs = icmp eq i64 %kind, 3
  br i1 %runs, label %program, label %end
program:
  %sp = getelementptr %wyve.job, ptr %job, i64 0, i32 7
  %was = atomicrmw xchg ptr %sp, i64 -1 acq_rel, align 8
  %is = icmp sgt i64 %was, 0
  br i1 %is, label %kill, label %end
kill:
  %id = trunc i64 %was to i32
  %k = call i32 @kill(i32 %id, i32 15)
  store atomic i64 -3, ptr %sp release, align 8
  br label %end
end:
  ret void
}

; Gives a string as `workOf:path:text:` does, with a zero behind each argument in the text
define weak_odr hidden i64 @Wyve$Async_runOf_text_(ptr %path.bytes, i64 %path.length, ptr %text.bytes, i64 %text.length) nounwind {
  %t = call i64 @Wyve$Async_workOf_path_text_(i64 3, ptr %path.bytes, i64 %path.length, ptr %text.bytes, i64 %text.length)
  ret i64 %t
}
