
; the rounds of a loop, shared out among threads. They stay until the program ends, and there is one loop at a time: one that
; is started from within another, or by another thread meanwhile, is done where it is
@wyve_loop_busy = weak_odr hidden global i32 0
; which loop: odd while others may join in, even after that
@wyve_loop_which = weak_odr hidden global [16 x i64] zeroinitializer, align 128
; the next round that nobody has
@wyve_loop_next = weak_odr hidden global [16 x i64] zeroinitializer, align 128
; how many have joined in, and how many sleep
@wyve_loop_in = weak_odr hidden global [16 x i64] zeroinitializer, align 128
@wyve_loop_asleep = weak_odr hidden global [16 x i64] zeroinitializer, align 128
@wyve_loop_work = weak_odr hidden global ptr null
@wyve_loop_job = weak_odr hidden global ptr null
@wyve_loop_end = weak_odr hidden global i64 0
@wyve_loop_piece = weak_odr hidden global i64 0
; how many threads there are besides the one that starts a loop, and 1 more: 0 is not known yet
@wyve_loop_many = weak_odr hidden global i64 0
@wyve_loop_lock = weak_odr hidden global [128 x i8] zeroinitializer, align 128
@wyve_loop_bell = weak_odr hidden global [128 x i8] zeroinitializer, align 128
@wyve_loop_setting = weak_odr hidden constant [13 x i8] c"WYVE_THREADS\00"

; takes pieces until there is none
define weak_odr hidden void @wyve_loop_pieces() nounwind {
.entry:
  %f = load ptr, ptr @wyve_loop_work
  %job = load ptr, ptr @wyve_loop_job
  %end = load i64, ptr @wyve_loop_end
  %piece = load i64, ptr @wyve_loop_piece
  br label %take
take:
  %from = atomicrmw add ptr @wyve_loop_next, i64 %piece monotonic
  %some = icmp ult i64 %from, %end
  br i1 %some, label %do, label %done
do:
  %left = sub i64 %end, %from
  %last = icmp ult i64 %left, %piece
  %n = select i1 %last, i64 %left, i64 %piece
  %to = add i64 %from, %n
  call void %f(ptr %job, i64 %from, i64 %to)
  br label %take
done:
  ret void
}

define weak_odr hidden ptr @wyve_loop_help(ptr %none) nounwind {
.entry:
  br label %idle
idle:
  %seen = phi i64 [ 0, %.entry ], [ %now, %out ]
  br label %look
look:
  %tries = phi i64 [ 0, %idle ], [ %tries.next, %again ]
  %w = load atomic i64, ptr @wyve_loop_which seq_cst, align 8
  %new = icmp ne i64 %w, %seen
  %odd = trunc i64 %w to i1
  %open = and i1 %new, %odd
  br i1 %open, label %join, label %none.yet
none.yet:
  %tries.next = add i64 %tries, 1
  %long = icmp ugt i64 %tries.next, 20000
  br i1 %long, label %sleep, label %again
again:
  PAUSE
  br label %look
sleep:
  %r1 = call i32 @pthread_mutex_lock(ptr @wyve_loop_lock)
  %r2 = atomicrmw add ptr @wyve_loop_asleep, i64 1 seq_cst
  br label %asleep
asleep:
  %v = load atomic i64, ptr @wyve_loop_which seq_cst, align 8
  %v.new = icmp ne i64 %v, %seen
  %v.odd = trunc i64 %v to i1
  %v.open = and i1 %v.new, %v.odd
  br i1 %v.open, label %awake, label %wait
wait:
  %r3 = call i32 @pthread_cond_wait(ptr @wyve_loop_bell, ptr @wyve_loop_lock)
  br label %asleep
awake:
  %r4 = atomicrmw sub ptr @wyve_loop_asleep, i64 1 seq_cst
  %r5 = call i32 @pthread_mutex_unlock(ptr @wyve_loop_lock)
  br label %join
join:
  %now = phi i64 [ %w, %look ], [ %v, %awake ]
  %r6 = atomicrmw add ptr @wyve_loop_in, i64 1 seq_cst
  ; it may be over by now, and what stands there may belong to the next one
  %is = load atomic i64, ptr @wyve_loop_which seq_cst, align 8
  %same = icmp eq i64 %is, %now
  br i1 %same, label %work, label %out
work:
  call void @wyve_loop_pieces()
  br label %out
out:
  %r7 = atomicrmw sub ptr @wyve_loop_in, i64 1 seq_cst
  br label %idle
}

; the threads, when there is something for them for the first time
define weak_odr hidden i64 @wyve_loop_start() nounwind noinline cold {
.entry:
  %said = call ptr @getenv(ptr @wyve_loop_setting)
  %none = icmp eq ptr %said, null
  br i1 %none, label %count, label %read
read:
  %asked = call i64 @strtol(ptr %said, ptr null, i32 10)
  br label %known
count:
  %cores = CORES
  br label %known
known:
  %c = phi i64 [ %asked, %read ], [ %cores, %count ]
  %few = icmp slt i64 %c, 1
  %c1 = select i1 %few, i64 1, i64 %c
  %lots = icmp sgt i64 %c1, 256
  %many = select i1 %lots, i64 256, i64 %c1
  %r1 = call i32 @pthread_mutex_init(ptr @wyve_loop_lock, ptr null)
  %r2 = call i32 @pthread_cond_init(ptr @wyve_loop_bell, ptr null)
  %id = alloca ptr
  br label %next
next:
  %i = phi i64 [ 1, %known ], [ %i.next, %made ]
  %more = icmp ult i64 %i, %many
  br i1 %more, label %make, label %all
make:
  %r3 = call i32 @pthread_create(ptr %id, ptr null, ptr @wyve_loop_help, ptr null)
  %ok = icmp eq i32 %r3, 0
  br i1 %ok, label %made, label %all
made:
  %thread = load ptr, ptr %id
  %r4 = call i32 @pthread_detach(ptr %thread)
  %i.next = add i64 %i, 1
  br label %next
all:
  store i64 %i, ptr @wyve_loop_many
  ret i64 %i
}

define weak_odr hidden i64 @wyve_loop_time() nounwind {
  %t = alloca [2 x i64]
  %r = call i32 @clock_gettime(i32 CLOCK, ptr %t)
  %s = load i64, ptr %t
  %n.p = getelementptr i64, ptr %t, i64 1
  %n = load i64, ptr %n.p
  %a = mul i64 %s, 1000000000
  %b = add i64 %a, %n
  ret i64 %b
}

; `%n` rounds of what `%f` does. The first ones are done here, twice as many each time, until some microseconds are over: a loop
; that ends before that never leaves this thread, and for a longer one it is then known how many rounds make a good piece
define weak_odr hidden void @wyve_loop_run(ptr %f, ptr %job, i64 %n, i64 %first) nounwind noinline {
.entry:
  %x = cmpxchg ptr @wyve_loop_busy, i32 0, i32 1 seq_cst seq_cst
  %free = extractvalue {i32, i1} %x, 1
  br i1 %free, label %begin, label %alone
alone:
  call void %f(ptr %job, i64 0, i64 %n)
  ret void
begin:
  %start = call i64 @wyve_loop_time()
  br label %some
some:
  %at = phi i64 [ 0, %begin ], [ %to, %longer ]
  %k = phi i64 [ %first, %begin ], [ %k2, %longer ]
  %left = sub i64 %n, %at
  %rest = icmp ule i64 %left, %k
  %do = select i1 %rest, i64 %left, i64 %k
  %to = add i64 %at, %do
  call void %f(ptr %job, i64 %at, i64 %to)
  br i1 %rest, label %over, label %ask
ask:
  %now = call i64 @wyve_loop_time()
  %took = sub i64 %now, %start
  %slow = icmp ugt i64 %took, 4000
  br i1 %slow, label %share, label %longer
longer:
  %k2 = shl i64 %k, 1
  br label %some
over:
  store atomic i32 0, ptr @wyve_loop_busy seq_cst, align 4
  ret void
share:
  %have = load i64, ptr @wyve_loop_many
  %new = icmp eq i64 %have, 0
  br i1 %new, label %hire, label %cut
hire:
  %hired = call i64 @wyve_loop_start()
  br label %cut
cut:
  %many = phi i64 [ %have, %share ], [ %hired, %hire ]
  %still = sub i64 %n, %to
  ; as much as was done until now, but no more than an eighth of what is one thread's
  %most = shl i64 %many, 3
  %even = udiv i64 %still, %most
  %large = icmp ugt i64 %even, %to
  %piece = select i1 %large, i64 %even, i64 %to
  %one = icmp ule i64 %still, %piece
  %single = icmp ule i64 %many, 1
  %here = or i1 %one, %single
  br i1 %here, label %finish, label %open
finish:
  call void %f(ptr %job, i64 %to, i64 %n)
  br label %over
open:
  store ptr %f, ptr @wyve_loop_work
  store ptr %job, ptr @wyve_loop_job
  store i64 %n, ptr @wyve_loop_end
  store i64 %piece, ptr @wyve_loop_piece
  store atomic i64 %to, ptr @wyve_loop_next seq_cst, align 8
  %r1 = atomicrmw add ptr @wyve_loop_which, i64 1 seq_cst
  %z = load atomic i64, ptr @wyve_loop_asleep seq_cst, align 8
  %sleepers = icmp ne i64 %z, 0
  br i1 %sleepers, label %ring, label %join
ring:
  %r2 = call i32 @pthread_mutex_lock(ptr @wyve_loop_lock)
  %r3 = call i32 @pthread_cond_broadcast(ptr @wyve_loop_bell)
  %r4 = call i32 @pthread_mutex_unlock(ptr @wyve_loop_lock)
  br label %join
join:
  call void @wyve_loop_pieces()
  %r5 = atomicrmw add ptr @wyve_loop_which, i64 1 seq_cst
  br label %wait
wait:
  %in = load atomic i64, ptr @wyve_loop_in seq_cst, align 8
  %none = icmp eq i64 %in, 0
  br i1 %none, label %over, label %spin
spin:
  PAUSE
  br label %wait
}
