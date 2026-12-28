/-
  Threads that help one that calls. `wyve_team_run(f, job, n)` does `f(job, 0)` to
  `f(job, n - 1)`, each once, at the same time if it can, and returns when all are done. The
  helpers stay for the next call: they look out for work for a while, as waking one takes
  longer than a small product, and then sleep. If the team is busy with another caller, or a
  helper cannot be had, the caller does the work itself, which gives the same.
-/
namespace Wyve

/-- How many threads there can be, the caller among them. -/
def teamMost : Nat := 8

def teamRuntime : String := "
; threads that help
; what is done now, and how often anything was; whether it sleeps, is there; its lock and bell
%wyve.helper = type { i64, [120 x i8], i64, [120 x i8], i32, i32, i64, [128 x i8], [128 x i8] }
@wyve_team = weak_odr global [8 x %wyve.helper] zeroinitializer, align 128
@wyve_team_busy = weak_odr global i32 0
@wyve_team_work = weak_odr global ptr null
@wyve_team_job = weak_odr global ptr null

define weak_odr ptr @wyve_team_help(ptr %me) nounwind {
.entry:
  %go = getelementptr %wyve.helper, ptr %me, i64 0, i32 0
  %done = getelementptr %wyve.helper, ptr %me, i64 0, i32 2
  %sleeps = getelementptr %wyve.helper, ptr %me, i64 0, i32 4
  %which.p = getelementptr %wyve.helper, ptr %me, i64 0, i32 6
  %lock = getelementptr %wyve.helper, ptr %me, i64 0, i32 7
  %bell = getelementptr %wyve.helper, ptr %me, i64 0, i32 8
  %which = load i64, ptr %which.p
  br label %idle
idle:
  %seen = phi i64 [ 0, %.entry ], [ %now, %work ]
  br label %look
look:
  %tries = phi i32 [ 0, %idle ], [ %tries.next, %again ]
  %g = load atomic i64, ptr %go seq_cst, align 8
  %new = icmp ne i64 %g, %seen
  br i1 %new, label %work, label %none
none:
  %tries.next = add i32 %tries, 1
  %long = icmp ugt i32 %tries.next, 10000
  br i1 %long, label %sleep, label %again
again:
  call void @llvm.aarch64.isb(i32 15)
  br label %look
sleep:
  %r1 = call i32 @pthread_mutex_lock(ptr %lock)
  store atomic i32 1, ptr %sleeps seq_cst, align 4
  br label %asleep
asleep:
  %h = load atomic i64, ptr %go seq_cst, align 8
  %still = icmp eq i64 %h, %seen
  br i1 %still, label %wait, label %awake
wait:
  %r2 = call i32 @pthread_cond_wait(ptr %bell, ptr %lock)
  br label %asleep
awake:
  store atomic i32 0, ptr %sleeps seq_cst, align 4
  %r3 = call i32 @pthread_mutex_unlock(ptr %lock)
  br label %work
work:
  %now = phi i64 [ %g, %look ], [ %h, %awake ]
  %f = load ptr, ptr @wyve_team_work
  %job = load ptr, ptr @wyve_team_job
  call void %f(ptr %job, i64 %which)
  store atomic i64 %now, ptr %done seq_cst, align 8
  br label %idle
}

; give helper %t something to do; false if it cannot be had
define weak_odr i1 @wyve_team_call(i64 %t) nounwind noinline {
.entry:
  %me = getelementptr [8 x %wyve.helper], ptr @wyve_team, i64 0, i64 %t
  %there = getelementptr %wyve.helper, ptr %me, i64 0, i32 5
  %is = load i32, ptr %there
  %has = icmp ne i32 %is, 0
  br i1 %has, label %ring, label %make
make:
  %which = getelementptr %wyve.helper, ptr %me, i64 0, i32 6
  store i64 %t, ptr %which
  %lock0 = getelementptr %wyve.helper, ptr %me, i64 0, i32 7
  %bell0 = getelementptr %wyve.helper, ptr %me, i64 0, i32 8
  %r1 = call i32 @pthread_mutex_init(ptr %lock0, ptr null)
  %r2 = call i32 @pthread_cond_init(ptr %bell0, ptr null)
  %id = alloca ptr
  %r3 = call i32 @pthread_create(ptr %id, ptr null, ptr @wyve_team_help, ptr %me)
  %bad = icmp ne i32 %r3, 0
  br i1 %bad, label %no, label %made
made:
  %thread = load ptr, ptr %id
  %r4 = call i32 @pthread_detach(ptr %thread)
  store i32 1, ptr %there
  br label %ring
ring:
  %go = getelementptr %wyve.helper, ptr %me, i64 0, i32 0
  %r5 = atomicrmw add ptr %go, i64 1 seq_cst
  %sleeps = getelementptr %wyve.helper, ptr %me, i64 0, i32 4
  %s = load atomic i32, ptr %sleeps seq_cst, align 4
  %asleep = icmp ne i32 %s, 0
  br i1 %asleep, label %wake, label %yes
wake:
  %lock = getelementptr %wyve.helper, ptr %me, i64 0, i32 7
  %bell = getelementptr %wyve.helper, ptr %me, i64 0, i32 8
  %r6 = call i32 @pthread_mutex_lock(ptr %lock)
  %r7 = call i32 @pthread_cond_signal(ptr %bell)
  %r8 = call i32 @pthread_mutex_unlock(ptr %lock)
  br label %yes
yes:
  ret i1 true
no:
  ret i1 false
}

define weak_odr void @wyve_team_run(ptr %f, ptr %job, i64 %n) nounwind noinline {
.entry:
  %x = cmpxchg ptr @wyve_team_busy, i32 0, i32 1 seq_cst seq_cst
  %free = extractvalue {i32, i1} %x, 1
  br i1 %free, label %start, label %self
start:
  store ptr %f, ptr @wyve_team_work
  store ptr %job, ptr @wyve_team_job
  br label %call
call:
  %t = phi i64 [ 1, %start ], [ %t.next, %called ]
  %more = icmp ult i64 %t, %n
  br i1 %more, label %one, label %mine
one:
  %ok = call i1 @wyve_team_call(i64 %t)
  br i1 %ok, label %called, label %mine
called:
  %t.next = add i64 %t, 1
  br label %call
mine:
  ; helpers 1 to %t - 1 are at it, the rest is done here
  call void %f(ptr %job, i64 0)
  br label %rest
rest:
  %u = phi i64 [ %t, %mine ], [ %u.next, %extra ]
  %left = icmp ult i64 %u, %n
  br i1 %left, label %extra, label %wait
extra:
  call void %f(ptr %job, i64 %u)
  %u.next = add i64 %u, 1
  br label %rest
wait:
  %v = phi i64 [ 1, %rest ], [ %v.next, %finished ]
  %w = icmp ult i64 %v, %t
  br i1 %w, label %poll, label %end
poll:
  %h = getelementptr [8 x %wyve.helper], ptr @wyve_team, i64 0, i64 %v
  %h.go = getelementptr %wyve.helper, ptr %h, i64 0, i32 0
  %h.done = getelementptr %wyve.helper, ptr %h, i64 0, i32 2
  %want = load atomic i64, ptr %h.go seq_cst, align 8
  br label %look
look:
  %tries = phi i32 [ 0, %poll ], [ %tries.next, %pause ], [ 0, %yield ]
  %is = load atomic i64, ptr %h.done seq_cst, align 8
  %ready = icmp eq i64 %is, %want
  br i1 %ready, label %finished, label %later
later:
  %tries.next = add i32 %tries, 1
  %long = icmp ugt i32 %tries.next, 10000
  br i1 %long, label %yield, label %pause
pause:
  call void @llvm.aarch64.isb(i32 15)
  br label %look
yield:
  %r = call i32 @sched_yield()
  br label %look
finished:
  %v.next = add i64 %v, 1
  br label %wait
end:
  store atomic i32 0, ptr @wyve_team_busy seq_cst, align 4
  ret void
self:
  %s = phi i64 [ 0, %.entry ], [ %s.next, %do ]
  %s.more = icmp ult i64 %s, %n
  br i1 %s.more, label %do, label %out
do:
  call void %f(ptr %job, i64 %s)
  %s.next = add i64 %s, 1
  br label %self
out:
  ret void
}
"

def teamIntrinsics : List (String × String) :=
  [("@llvm.aarch64.isb", "declare void @llvm.aarch64.isb(i32)"),
   ("@pthread_mutex_init", "declare i32 @pthread_mutex_init(ptr, ptr)"),
   ("@pthread_mutex_lock", "declare i32 @pthread_mutex_lock(ptr)"),
   ("@pthread_mutex_unlock", "declare i32 @pthread_mutex_unlock(ptr)"),
   ("@pthread_cond_init", "declare i32 @pthread_cond_init(ptr, ptr)"),
   ("@pthread_cond_wait", "declare i32 @pthread_cond_wait(ptr, ptr)"),
   ("@pthread_cond_signal", "declare i32 @pthread_cond_signal(ptr)"),
   ("@pthread_create", "declare i32 @pthread_create(ptr, ptr, ptr, ptr)"),
   ("@pthread_detach", "declare i32 @pthread_detach(ptr)"),
   ("@sched_yield", "declare i32 @sched_yield()")]

end Wyve
