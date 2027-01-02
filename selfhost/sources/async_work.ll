; Files for tasks. To `kqueue` and `epoll` a file is always ready, and then `read` holds up everything. So a few threads read and write, and the thread
; of `main` goes on. None of them runs anything that is written in Wyve.
;
; Jobs go to them through one pipe and come back through another, as addresses of 8 bytes, which a pipe never cuts. So there is no lock, the one that
; has a job is the only one that looks at it, and `main` can wait for the end of a pipe together with other things. No more than 1024 are on their way at once: so
; neither pipe is ever full, and nobody waits to put something into it while the other one does the same.

; next: in the list of those that wait for their turn. who: the coroutine, or null if nobody waits any more. kind: 0 reads, 1 writes, 2 adds at the end, 3 runs another program: see `async_process.ll`.
; text: for a file that is read a byte that is 0, or 1 if it could not be, and then what is in it. Else what is to be written, which lies behind the path.
%wyve.job = type { ptr, ptr, i64, ptr, ptr, i64, i64, i64 }

@wyve_work_busy = weak_odr hidden global i64 0
@wyve_work_threads = weak_odr hidden global i64 0
@wyve_work_first = weak_odr hidden global ptr null
@wyve_work_last = weak_odr hidden global ptr null
; to the threads and back: the end to read from, and the one to write to
@wyve_work_to = weak_odr hidden global [2 x i32] zeroinitializer
@wyve_work_back = weak_odr hidden global [2 x i32] zeroinitializer

; the address of a job through a pipe. NO: nobody is at the other end
define weak_odr hidden i1 @wyve_work_put(i32 %fd, ptr %job) nounwind {
entry:
  %a = alloca ptr
  store ptr %job, ptr %a
  br label %again
again:
  %n = call i64 @write(i32 %fd, ptr %a, i64 8)
  %done = icmp eq i64 %n, 8
  br i1 %done, label %yes, label %failed
failed:
  ; a signal came in between
  %e = call i32 @wyve_work_errno()
  %signal = icmp eq i32 %e, 4
  br i1 %signal, label %again, label %no
yes:
  ret i1 true
no:
  ret i1 false
}

define weak_odr hidden i32 @wyve_work_errno() nounwind {
  %p = call ptr @ERRNO()
  %e = load i32, ptr %p
  ret i32 %e
}

; all of it, or NO
define weak_odr hidden i1 @wyve_work_all(i32 %fd, ptr %text, i64 %length) nounwind {
entry:
  br label %each
each:
  %at = phi i64 [ 0, %entry ], [ %at, %failed ], [ %next, %some ]
  %end = icmp uge i64 %at, %length
  br i1 %end, label %yes, label %put
put:
  %p = getelementptr i8, ptr %text, i64 %at
  %left = sub i64 %length, %at
  ; a Mac takes less than 2 GB at once
  %most = call i64 @llvm.umin.i64(i64 %left, i64 1073741824)
  %n = call i64 @write(i32 %fd, ptr %p, i64 %most)
  %ok = icmp sgt i64 %n, 0
  br i1 %ok, label %some, label %failed
some:
  %next = add i64 %at, %n
  br label %each
failed:
  %e = call i32 @wyve_work_errno()
  %signal = icmp eq i32 %e, 4
  br i1 %signal, label %each, label %no
yes:
  ret i1 true
no:
  ret i1 false
}

define weak_odr hidden void @wyve_work_read(ptr %job, ptr %path) nounwind {
entry:
  %tp = getelementptr %wyve.job, ptr %job, i64 0, i32 4
  %np = getelementptr %wyve.job, ptr %job, i64 0, i32 5
  %fd = call i32 (ptr, i32, ...) @open(ptr %path, i32 READ)
  %there = icmp sge i32 %fd, 0
  br i1 %there, label %open, label %nothing
open:
  ; what is no file, or is none that knows its length, says something else
  %size = call i64 @lseek(i32 %fd, i64 0, i32 2)
  %back = call i64 @lseek(i32 %fd, i64 0, i32 0)
  %less = add i64 %size, -1
  %known = icmp ult i64 %less, 1099511627775
  ; the byte before it, and one more, so that the end shows
  %whole = add i64 %size, 2
  %first = select i1 %known, i64 %whole, i64 65536
  br label %room
room:
  %had = phi ptr [ null, %open ], [ %text, %full ]
  %has = phi i64 [ %first, %open ], [ %twice, %full ]
  %from = phi i64 [ 1, %open ], [ %next, %full ]
  %text = call ptr @realloc(ptr %had, i64 %has)
  %none = icmp eq ptr %text, null
  br i1 %none, label %lost, label %each
each:
  %at = phi i64 [ %from, %room ], [ %next, %some ], [ %at, %failed ]
  %p = getelementptr i8, ptr %text, i64 %at
  %left = sub i64 %has, %at
  %most = call i64 @llvm.umin.i64(i64 %left, i64 1073741824)
  %n = call i64 @read(i32 %fd, ptr %p, i64 %most)
  %end = icmp eq i64 %n, 0
  br i1 %end, label %done, label %ask
ask:
  %bad = icmp slt i64 %n, 0
  br i1 %bad, label %failed, label %some
some:
  %next = add i64 %at, %n
  %isFull = icmp eq i64 %next, %has
  br i1 %isFull, label %full, label %each
full:
  %twice = shl i64 %has, 1
  br label %room
failed:
  %e = call i32 @wyve_work_errno()
  %signal = icmp eq i32 %e, 4
  br i1 %signal, label %each, label %lost
done:
  %c = call i32 @close(i32 %fd)
  store i8 0, ptr %text
  store ptr %text, ptr %tp
  store i64 %at, ptr %np
  ret void
lost:
  %old = phi ptr [ %had, %room ], [ %text, %failed ]
  call void @free(ptr %old)
  %d = call i32 @close(i32 %fd)
  br label %nothing
nothing:
  ; null: it could not be read
  store ptr null, ptr %tp
  ret void
}

; does one job after the other, and ends with the program
define weak_odr hidden ptr @wyve_work_thread(ptr %nothing) nounwind {
entry:
  %a = alloca ptr
  %in = load i32, ptr @wyve_work_to
  %outp = getelementptr [2 x i32], ptr @wyve_work_back, i64 0, i64 1
  %out = load i32, ptr %outp
  br label %next
next:
  %n = call i64 @read(i32 %in, ptr %a, i64 8)
  %got = icmp eq i64 %n, 8
  br i1 %got, label %do, label %none
none:
  %e = call i32 @wyve_work_errno()
  %signal = icmp eq i32 %e, 4
  %failed = icmp slt i64 %n, 0
  %again = and i1 %signal, %failed
  br i1 %again, label %next, label %leave
leave:
  ret ptr null
do:
  %job = load ptr, ptr %a
  %kp = getelementptr %wyve.job, ptr %job, i64 0, i32 2
  %kind = load i64, ptr %kp
  %pp = getelementptr %wyve.job, ptr %job, i64 0, i32 3
  %path = load ptr, ptr %pp
  %reads = icmp eq i64 %kind, 0
  br i1 %reads, label %read, label %write
read:
  call void @wyve_work_read(ptr %job, ptr %path)
  br label %back
write:
  %adds = icmp eq i64 %kind, 2
  %flags = select i1 %adds, i32 ADD, i32 WRITE
  %fd = call i32 (ptr, i32, ...) @open(ptr %path, i32 %flags, i32 438)
  %there = icmp sge i32 %fd, 0
  br i1 %there, label %put, label %back
put:
  %tp = getelementptr %wyve.job, ptr %job, i64 0, i32 4
  %text = load ptr, ptr %tp
  %lp = getelementptr %wyve.job, ptr %job, i64 0, i32 5
  %length = load i64, ptr %lp
  %ok = call i1 @wyve_work_all(i32 %fd, ptr %text, i64 %length)
  %c = call i32 @close(i32 %fd)
  %closed = icmp eq i32 %c, 0
  %both = and i1 %ok, %closed
  %is = zext i1 %both to i64
  %op = getelementptr %wyve.job, ptr %job, i64 0, i32 6
  store i64 %is, ptr %op
  br label %back
back:
  %sent = call i1 @wyve_work_put(i32 %out, ptr %job)
  br label %next
}

; both ends go when another program takes the place of this one
define weak_odr hidden void @wyve_work_pipe(ptr %two) nounwind {
  %r = call i32 @pipe(ptr %two)
  %bad = icmp ne i32 %r, 0
  br i1 %bad, label %stop, label %ok
stop:
  call void @llvm.trap()
  unreachable
ok:
  %a = load i32, ptr %two
  %bp = getelementptr i32, ptr %two, i64 1
  %b = load i32, ptr %bp
  %x = call i32 (i32, i32, ...) @fcntl(i32 %a, i32 2, i32 1)
  %y = call i32 (i32, i32, ...) @fcntl(i32 %b, i32 2, i32 1)
  ret void
}

; gives a job to the threads. There are four at most, and one more only if all have something to do
define weak_odr hidden void @wyve_work_give(ptr %job) nounwind {
entry:
  %id = alloca ptr
  %busy = load i64, ptr @wyve_work_busy
  %more = add i64 %busy, 1
  store i64 %more, ptr @wyve_work_busy
  %threads = load i64, ptr @wyve_work_threads
  %none = icmp eq i64 %threads, 0
  ; a program needs the pipes, and none of these threads
  %back = load i32, ptr @wyve_work_back
  %first = icmp eq i32 %back, 0
  br i1 %first, label %pipes, label %ask
pipes:
  call void @wyve_work_pipe(ptr @wyve_work_to)
  call void @wyve_work_pipe(ptr @wyve_work_back)
  br label %ask
ask:
RUNS  %few = icmp ult i64 %threads, 4
  %idle = icmp ult i64 %busy, %threads
  %not = xor i1 %idle, true
  %start = and i1 %few, %not
  br i1 %start, label %new, label %put
new:
  %r = call i32 @pthread_create(ptr %id, ptr null, ptr @wyve_work_thread, ptr null)
  %ok = icmp eq i32 %r, 0
  br i1 %ok, label %started, label %fewer
started:
  %t = load ptr, ptr %id
  %d = call i32 @pthread_detach(ptr %t)
  %one = add i64 %threads, 1
  store i64 %one, ptr @wyve_work_threads
  br label %put
fewer:
  ; those that are there do it
  br i1 %none, label %stop, label %put
put:
  %toP = getelementptr [2 x i32], ptr @wyve_work_to, i64 0, i64 1
  %to = load i32, ptr %toP
  %sent = call i1 @wyve_work_put(i32 %to, ptr %job)
  br i1 %sent, label %end, label %stop
stop:
  call void @llvm.trap()
  unreachable
end:
  ret void
}

define weak_odr hidden ptr @wyve_work_new(i64 %kind, ptr %path, i64 %pathLength, ptr %text, i64 %length, ptr %who) nounwind {
  ; the job, the path with a zero behind it, and the text
  %a = add i64 %pathLength, 65
  %all = add i64 %a, %length
  %job = call ptr @wyve_async_more(i64 %all)
  call void @llvm.memset.p0.i64(ptr %job, i8 0, i64 64, i1 false)
  %to = getelementptr i8, ptr %job, i64 64
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %path, i64 %pathLength, i1 false)
  %zero = getelementptr i8, ptr %to, i64 %pathLength
  store i8 0, ptr %zero
  %own = getelementptr i8, ptr %zero, i64 1
  call void @llvm.memcpy.p0.p0.i64(ptr %own, ptr %text, i64 %length, i1 false)
  %wp = getelementptr %wyve.job, ptr %job, i64 0, i32 1
  store ptr %who, ptr %wp
  %kp = getelementptr %wyve.job, ptr %job, i64 0, i32 2
  store i64 %kind, ptr %kp
  %pp = getelementptr %wyve.job, ptr %job, i64 0, i32 3
  store ptr %to, ptr %pp
  %tp = getelementptr %wyve.job, ptr %job, i64 0, i32 4
  store ptr %own, ptr %tp
  %lp = getelementptr %wyve.job, ptr %job, i64 0, i32 5
  store i64 %length, ptr %lp
  %busy = load i64, ptr @wyve_work_busy
  %full = icmp uge i64 %busy, 1024
  br i1 %full, label %wait, label %give
give:
  call void @wyve_work_give(ptr %job)
  ret ptr %job
wait:
  %last = load ptr, ptr @wyve_work_last
  %empty = icmp eq ptr %last, null
  %place = select i1 %empty, ptr @wyve_work_first, ptr %last
  store ptr %job, ptr %place
  store ptr %job, ptr @wyve_work_last
  ret ptr %job
}

define weak_odr hidden void @wyve_work_free(ptr %job) nounwind {
  %kp = getelementptr %wyve.job, ptr %job, i64 0, i32 2
  %kind = load i64, ptr %kp
  %file = icmp eq i64 %kind, 0
  %program = icmp eq i64 %kind, 3
  %reads = or i1 %file, %program
  br i1 %reads, label %text, label %end
text:
  %tp = getelementptr %wyve.job, ptr %job, i64 0, i32 4
  %t = load ptr, ptr %tp
  call void @free(ptr %t)
  br label %end
end:
  call void @free(ptr %job)
  ret void
}

; waits until a job is done or a timer is due, and lets those go on who waited. Only called while there are jobs
define weak_odr hidden void @wyve_work_turn() nounwind {
entry:
  %ask = alloca [2 x i32]
  %jobs = alloca [64 x ptr]
  %count = load i64, ptr @wyve_async_count
  %none = icmp eq i64 %count, 0
  br i1 %none, label %poll, label %timer
timer:
  %heap = load ptr, ptr @wyve_async_timers
  %e = getelementptr [3 x i64], ptr %heap, i64 1
  %when = load i64, ptr %e
  %now = call i64 @wyve_async_now()
  %left = call i64 @llvm.usub.sat.i64(i64 %when, i64 %now)
  %up = call i64 @llvm.uadd.sat.i64(i64 %left, i64 999999)
  %ms = udiv i64 %up, 1000000
  %most = call i64 @llvm.umin.i64(i64 %ms, i64 1000000000)
  %short = trunc i64 %most to i32
  br label %poll
poll:
  %wait = phi i32 [ -1, %entry ], [ %short, %timer ]
  %waits = icmp ne i32 %wait, 0
  br i1 %waits, label %flush, label %look
flush:
  FLUSH
  br label %look
look:
  %back = load i32, ptr @wyve_work_back
  store i32 %back, ptr %ask
  %what = getelementptr i32, ptr %ask, i64 1
  ; POLLIN, and nothing said yet
  store i32 1, ptr %what
  %r = call i32 @poll(ptr %ask, i64 1, i32 %wait)
  %ready = icmp sgt i32 %r, 0
  br i1 %ready, label %take, label %timers
take:
  %n = call i64 @read(i32 %back, ptr %jobs, i64 512)
  %some = icmp sgt i64 %n, 0
  br i1 %some, label %go, label %timers
go:
  %many = lshr i64 %n, 3
  br label %each
each:
  %i = phi i64 [ 0, %go ], [ %i1, %done ]
  %jp = getelementptr ptr, ptr %jobs, i64 %i
  %job = load ptr, ptr %jp
  %busy = load i64, ptr @wyve_work_busy
  %less = sub i64 %busy, 1
  store i64 %less, ptr @wyve_work_busy
  %first = load ptr, ptr @wyve_work_first
  %empty = icmp eq ptr %first, null
  br i1 %empty, label %who, label %another
another:
  ; one that waited for its turn
  %next = load ptr, ptr %first
  store ptr %next, ptr @wyve_work_first
  store ptr null, ptr %first
  %isLast = icmp eq ptr %next, null
  br i1 %isLast, label %nobody, label %give
nobody:
  store ptr null, ptr @wyve_work_last
  br label %give
give:
  call void @wyve_work_give(ptr %first)
  br label %who
who:
  %wp = getelementptr %wyve.job, ptr %job, i64 0, i32 1
  %w = load ptr, ptr %wp
  %gone = icmp eq ptr %w, null
  br i1 %gone, label %free, label %resume
free:
  call void @wyve_work_free(ptr %job)
  br label %done
resume:
  ; the job is its own from now on. Others of these may be stopped by it: then there is nobody who waits for them
  call void @llvm.coro.resume(ptr %w)
  br label %done
done:
  %i1 = add i64 %i, 1
  %more = icmp ult i64 %i1, %many
  br i1 %more, label %each, label %timers
timers:
  %c = load i64, ptr @wyve_async_count
  %no = icmp eq i64 %c, 0
  br i1 %no, label %end, label %due
due:
  %h = load ptr, ptr @wyve_async_timers
  %f = getelementptr [3 x i64], ptr %h, i64 1
  %t = load i64, ptr %f
  %n2 = call i64 @wyve_async_now()
  %is = icmp ule i64 %t, %n2
  br i1 %is, label %run, label %end
run:
  call void @wyve_async_run()
  br label %end
end:
  ret void
}

; Gives a string: 0 and what is in the file, or 1 if it could not be read. For what is written 0 or 1 alone.
define weak_odr i64 @Wyve$Async_workOf_path_text_(i64 %kind, ptr %path.bytes, i64 %path.length, ptr %text.bytes, i64 %text.length) presplitcoroutine nounwind {
entry:
  ; done, who waits, and the string
  %promise = alloca [4 x i64], align 16
  %jobp = alloca ptr
  %small = alloca i8
  %id = call token @llvm.coro.id(i32 16, ptr %promise, ptr null, ptr null)
  %size = call i64 @llvm.coro.size.i64()
  %mem = call ptr @wyve_async_memory(i64 %size)
  %h = call ptr @llvm.coro.begin(token %id, ptr %mem)
  call void @llvm.memset.p0.i64(ptr %promise, i8 0, i64 32, i1 false)
  store i8 1, ptr %small
  %smallp = getelementptr i64, ptr %promise, i64 2
  store ptr %small, ptr %smallp
  %onep = getelementptr i64, ptr %promise, i64 3
  store i64 1, ptr %onep
  %save = call token @llvm.coro.save(ptr %h)
  %job = call ptr @wyve_work_new(i64 %kind, ptr %path.bytes, i64 %path.length, ptr %text.bytes, i64 %text.length, ptr %h)
  store ptr %job, ptr %jobp
  %s = call i8 @llvm.coro.suspend(token %save, i1 false)
  switch i8 %s, label %out [i8 0, label %go
                            i8 1, label %leave]
go:
  %j = load ptr, ptr %jobp
  %kp = getelementptr %wyve.job, ptr %j, i64 0, i32 2
  %k = load i64, ptr %kp
  %file = icmp eq i64 %k, 0
  %program = icmp eq i64 %k, 3
  %reads = or i1 %file, %program
  br i1 %reads, label %read, label %wrote
read:
  %tp = getelementptr %wyve.job, ptr %j, i64 0, i32 4
  %t = load ptr, ptr %tp
  %cannot = icmp eq ptr %t, null
  br i1 %cannot, label %why, label %has
why:
  ; 1, or for a program what it says
  %whyp = getelementptr %wyve.job, ptr %j, i64 0, i32 6
  %whyn = load i64, ptr %whyp
  %atleast = call i64 @llvm.umax.i64(i64 %whyn, i64 1)
  %whyb = trunc i64 %atleast to i8
  store i8 %whyb, ptr %small
  br label %ready
has:
  store ptr %t, ptr %smallp
  %lp = getelementptr %wyve.job, ptr %j, i64 0, i32 5
  %l = load i64, ptr %lp
  store i64 %l, ptr %onep
  br label %ready
wrote:
  %okp = getelementptr %wyve.job, ptr %j, i64 0, i32 6
  %ok = load i64, ptr %okp
  %failed = icmp eq i64 %ok, 0
  %byte = zext i1 %failed to i8
  store i8 %byte, ptr %small
  br label %ready
ready:
  %last = call token @llvm.coro.save(ptr %h)
  call void @wyve_async_done(ptr %promise)
  %f = call i8 @llvm.coro.suspend(token %last, i1 true)
  switch i8 %f, label %out [i8 0, label %never
                            i8 1, label %clean]
never:
  unreachable
leave:
  ; a thread may have it now, and it frees itself when it comes back
  %lj = load ptr, ptr %jobp
  %wp = getelementptr %wyve.job, ptr %lj, i64 0, i32 1
  store ptr null, ptr %wp
DROPS  br label %free
clean:
  %cj = load ptr, ptr %jobp
  call void @wyve_work_free(ptr %cj)
  br label %free
free:
  %frame = call ptr @llvm.coro.free(token %id, ptr %h)
  %bytes = call i64 @llvm.coro.size.i64()
  call void @wyve_async_free(ptr %frame, i64 %bytes)
  br label %out
out:
  %e = call i1 @llvm.coro.end(ptr %h, i1 false, token none)
  %task = ptrtoint ptr %h to i64
  ret i64 %task
}
