
; Work that waits. A call of an `@async` method is a coroutine of LLVM. What it gives, and who waits for it, is in its
; promise, 16 bytes into its frame: is it done, who goes on then, and the values. Everything goes on, on the thread of `main`.

; when, in what order they came, and the coroutine: the next one first, as a heap that begins at 1
@wyve_async_timers = weak_odr hidden global ptr null
@wyve_async_count = weak_odr hidden global i64 0
@wyve_async_room = weak_odr hidden global i64 0
@wyve_async_order = weak_odr hidden global i64 0

; frames that are done with, by their size in pieces of 64 bytes: the next one takes the last, which is still in the cache
@wyve_async_spare = weak_odr hidden global [17 x ptr] zeroinitializer

define weak_odr hidden ptr @wyve_async_memory(i64 %size) nounwind alwaysinline {
  %up = add i64 %size, 63
  %n = lshr i64 %up, 6
  %small = icmp ule i64 %n, 16
  br i1 %small, label %look, label %new
look:
  %list = getelementptr [17 x ptr], ptr @wyve_async_spare, i64 0, i64 %n
  %spare = load ptr, ptr %list
  %empty = icmp eq ptr %spare, null
  br i1 %empty, label %new, label %take
take:
  %next = load ptr, ptr %spare
  store ptr %next, ptr %list
  ret ptr %spare
new:
  %bytes = shl i64 %n, 6
  %p = call ptr @wyve_async_more(i64 %bytes)
  ret ptr %p
}

define weak_odr hidden ptr @wyve_async_more(i64 %size) nounwind noinline {
  %p = call ptr @malloc(i64 %size)
  %none = icmp eq ptr %p, null
  br i1 %none, label %stop, label %ok
stop:
  call void @llvm.trap()
  unreachable
ok:
  ret ptr %p
}

define weak_odr hidden i64 @wyve_async_now() nounwind {
  %t = alloca [2 x i64]
  %r = call i32 @clock_gettime(i32 CLOCK, ptr %t)
  %s = load i64, ptr %t
  %np = getelementptr i64, ptr %t, i64 1
  %n = load i64, ptr %np
  %sn = mul i64 %s, 1000000000
  %now = add i64 %sn, %n
  ret i64 %now
}

; it is done: whoever waits for it goes on, and may take its frame away
define weak_odr hidden void @wyve_async_done(ptr %promise) nounwind {
  store i64 1, ptr %promise
  %wp = getelementptr i64, ptr %promise, i64 1
  %w = load ptr, ptr %wp
  %nobody = icmp eq ptr %w, null
  br i1 %nobody, label %end, label %go
go:
  call void @llvm.coro.resume(ptr %w)
  br label %end
end:
  ret void
}

define weak_odr hidden i1 @wyve_async_is_done(i64 %task) nounwind alwaysinline {
  %p = add i64 %task, 16
  %q = inttoptr i64 %p to ptr
  %d = load i64, ptr %q
  %is = icmp ne i64 %d, 0
  ret i1 %is
}

define weak_odr hidden void @wyve_async_await(i64 %task, ptr %who) nounwind alwaysinline {
  %p = add i64 %task, 24
  %q = inttoptr i64 %p to ptr
  store ptr %who, ptr %q
  ret void
}

; puts %e at place %i of the heap, and tells it so
define weak_odr hidden void @wyve_async_put(ptr %heap, i64 %i, i64 %when, i64 %order, ptr %who) nounwind alwaysinline {
  %e = getelementptr [3 x i64], ptr %heap, i64 %i
  store i64 %when, ptr %e
  %o = getelementptr i64, ptr %e, i64 1
  store i64 %order, ptr %o
  %w = getelementptr i64, ptr %e, i64 2
  store ptr %who, ptr %w
  %place = getelementptr i64, ptr %who, i64 4
  store i64 %i, ptr %place
  ret void
}

define weak_odr hidden i1 @wyve_async_before(i64 %when, i64 %order, ptr %e) nounwind alwaysinline {
  %w = load i64, ptr %e
  %op = getelementptr i64, ptr %e, i64 1
  %o = load i64, ptr %op
  %lt = icmp ult i64 %when, %w
  %eq = icmp eq i64 %when, %w
  %first = icmp ult i64 %order, %o
  %both = and i1 %eq, %first
  %r = or i1 %lt, %both
  ret i1 %r
}

; the place %from is free: finds the one where this belongs, up or down from there
define weak_odr hidden void @wyve_async_settle(i64 %from, i64 %when, i64 %order, ptr %who) nounwind {
entry:
  %heap = load ptr, ptr @wyve_async_timers
  %n = load i64, ptr @wyve_async_count
  br label %up
up:
  %i = phi i64 [ %from, %entry ], [ %half, %rise ]
  %top = icmp ule i64 %i, 1
  br i1 %top, label %down, label %ask
ask:
  %half = lshr i64 %i, 1
  %he = getelementptr [3 x i64], ptr %heap, i64 %half
  %b = call i1 @wyve_async_before(i64 %when, i64 %order, ptr %he)
  br i1 %b, label %rise, label %down
rise:
  %rw = load i64, ptr %he
  %rop = getelementptr i64, ptr %he, i64 1
  %ro = load i64, ptr %rop
  %rhp = getelementptr i64, ptr %he, i64 2
  %rh = load ptr, ptr %rhp
  call void @wyve_async_put(ptr %heap, i64 %i, i64 %rw, i64 %ro, ptr %rh)
  br label %up
down:
  %j = phi i64 [ %i, %up ], [ %i, %ask ], [ %c, %fall ]
  %l = shl i64 %j, 1
  %has = icmp ule i64 %l, %n
  br i1 %has, label %two, label %here
two:
  %r = or i64 %l, 1
  %more = icmp ule i64 %r, %n
  br i1 %more, label %which, label %one
which:
  %lp = getelementptr [3 x i64], ptr %heap, i64 %l
  %rp = getelementptr [3 x i64], ptr %heap, i64 %r
  %rpw = load i64, ptr %rp
  %rpop = getelementptr i64, ptr %rp, i64 1
  %rpo = load i64, ptr %rpop
  %right = call i1 @wyve_async_before(i64 %rpw, i64 %rpo, ptr %lp)
  %pick = select i1 %right, i64 %r, i64 %l
  br label %one
one:
  %c = phi i64 [ %l, %two ], [ %pick, %which ]
  %ce = getelementptr [3 x i64], ptr %heap, i64 %c
  %stay = call i1 @wyve_async_before(i64 %when, i64 %order, ptr %ce)
  br i1 %stay, label %here, label %fall
fall:
  %fw = load i64, ptr %ce
  %fop = getelementptr i64, ptr %ce, i64 1
  %fo = load i64, ptr %fop
  %fhp = getelementptr i64, ptr %ce, i64 2
  %fh = load ptr, ptr %fhp
  call void @wyve_async_put(ptr %heap, i64 %j, i64 %fw, i64 %fo, ptr %fh)
  br label %down
here:
  call void @wyve_async_put(ptr %heap, i64 %j, i64 %when, i64 %order, ptr %who)
  ret void
}

define weak_odr hidden void @wyve_async_add(i64 %when, ptr %who) nounwind {
  %n = load i64, ptr @wyve_async_count
  %room = load i64, ptr @wyve_async_room
  %n1 = add i64 %n, 1
  %full = icmp uge i64 %n1, %room
  br i1 %full, label %grow, label %put
grow:
  %twice = shl i64 %room, 1
  %more = add i64 %twice, 64
  %bytes = mul i64 %more, 24
  %old = load ptr, ptr @wyve_async_timers
  %new = call ptr @realloc(ptr %old, i64 %bytes)
  %none = icmp eq ptr %new, null
  br i1 %none, label %stop, label %grown
stop:
  call void @llvm.trap()
  unreachable
grown:
  store ptr %new, ptr @wyve_async_timers
  store i64 %more, ptr @wyve_async_room
  br label %put
put:
  store i64 %n1, ptr @wyve_async_count
  %o = load i64, ptr @wyve_async_order
  %o1 = add i64 %o, 1
  store i64 %o1, ptr @wyve_async_order
  call void @wyve_async_settle(i64 %n1, i64 %when, i64 %o, ptr %who)
  ret void
}

; the last one takes its place
define weak_odr hidden void @wyve_async_remove(i64 %place) nounwind {
  %heap = load ptr, ptr @wyve_async_timers
  %n = load i64, ptr @wyve_async_count
  %n1 = sub i64 %n, 1
  store i64 %n1, ptr @wyve_async_count
  %last = icmp eq i64 %place, %n
  br i1 %last, label %end, label %fill
fill:
  %e = getelementptr [3 x i64], ptr %heap, i64 %n
  %w = load i64, ptr %e
  %op = getelementptr i64, ptr %e, i64 1
  %o = load i64, ptr %op
  %hp = getelementptr i64, ptr %e, i64 2
  %h = load ptr, ptr %hp
  call void @wyve_async_settle(i64 %place, i64 %w, i64 %o, ptr %h)
  br label %end
end:
  ret void
}

define weak_odr i64 @Wyve$Async_sleepForTimeInterval_(double %seconds) presplitcoroutine nounwind {
entry:
  ; done, who waits, and where it is among the timers, or 0
  %promise = alloca [3 x i64], align 16
  %id = call token @llvm.coro.id(i32 16, ptr %promise, ptr null, ptr null)
  %size = call i64 @llvm.coro.size.i64()
  %mem = call ptr @wyve_async_memory(i64 %size)
  %h = call ptr @llvm.coro.begin(token %id, ptr %mem)
  %placep = getelementptr i64, ptr %promise, i64 2
  call void @llvm.memset.p0.i64(ptr %promise, i8 0, i64 24, i1 false)
  %nanos = fmul double %seconds, 1.0e9
  %long = call i64 @llvm.fptoui.sat.i64.f64(double %nanos)
  %now = call i64 @wyve_async_now()
  %when = call i64 @llvm.uadd.sat.i64(i64 %now, i64 %long)
  %save = call token @llvm.coro.save(ptr %h)
  call void @wyve_async_add(i64 %when, ptr %h)
  %s = call i8 @llvm.coro.suspend(token %save, i1 false)
  switch i8 %s, label %out [i8 0, label %go
                            i8 1, label %clean]
go:
  %last = call token @llvm.coro.save(ptr %h)
  call void @wyve_async_done(ptr %promise)
  %f = call i8 @llvm.coro.suspend(token %last, i1 true)
  switch i8 %f, label %out [i8 0, label %never
                            i8 1, label %clean]
never:
  unreachable
clean:
  %place = load i64, ptr %placep
  %waits = icmp ne i64 %place, 0
  br i1 %waits, label %leave, label %free
leave:
  call void @wyve_async_remove(i64 %place)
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

; until this is done, `main` does what comes next
define weak_odr void @Wyve$Async_waitFor_(i64 %task) nounwind {
entry:
  %pause = alloca [2 x i64]
  br label %ask
ask:
  %is = call i1 @wyve_async_is_done(i64 %task)
  br i1 %is, label %end, label %next
end:
  ret void
next:
WORK  %n = load i64, ptr @wyve_async_count
  %none = icmp eq i64 %n, 0
  br i1 %none, label %stop, label %look
stop:
  call void @llvm.trap()
  unreachable
look:
  %heap = load ptr, ptr @wyve_async_timers
  %e = getelementptr [3 x i64], ptr %heap, i64 1
  %when = load i64, ptr %e
  %now = call i64 @wyve_async_now()
  %due = icmp ule i64 %when, %now
  br i1 %due, label %run, label %wait
wait:
  FLUSH
  %left = sub i64 %when, %now
  %s = udiv i64 %left, 1000000000
  %most = call i64 @llvm.umin.i64(i64 %s, i64 1000000)
  %ns = urem i64 %left, 1000000000
  store i64 %most, ptr %pause
  %nsp = getelementptr i64, ptr %pause, i64 1
  store i64 %ns, ptr %nsp
  %slept = call i32 @nanosleep(ptr %pause, ptr null)
  br label %ask
run:
  call void @wyve_async_run()
  br label %ask
}

; the first timer is due: who waits for it goes on
define weak_odr hidden void @wyve_async_run() nounwind {
  %heap = load ptr, ptr @wyve_async_timers
  %hp = getelementptr [3 x i64], ptr %heap, i64 1, i64 2
  %h = load ptr, ptr %hp
  call void @wyve_async_remove(i64 1)
  %place = getelementptr i64, ptr %h, i64 4
  store i64 0, ptr %place
  call void @llvm.coro.resume(ptr %h)
  ret void
}

define weak_odr hidden void @wyve_async_free(ptr %frame, i64 %size) nounwind alwaysinline {
  %up = add i64 %size, 63
  %n = lshr i64 %up, 6
  %small = icmp ule i64 %n, 16
  br i1 %small, label %keep, label %free
keep:
  %list = getelementptr [17 x ptr], ptr @wyve_async_spare, i64 0, i64 %n
  %next = load ptr, ptr %list
  store ptr %next, ptr %frame
  store ptr %frame, ptr %list
  ret void
free:
  call void @free(ptr %frame)
  ret void
}

; it stops, with all that it waits for
define weak_odr void @Wyve$Async_drop_(i64 %task) nounwind {
  %none = icmp eq i64 %task, 0
  br i1 %none, label %end, label %go
go:
  %h = inttoptr i64 %task to ptr
  call void @llvm.coro.destroy(ptr %h)
  br label %end
end:
  ret void
}

define weak_odr hidden void @Wyve$Async_giveInt32_at_(ptr %promise, i32 %value, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store i32 %value, ptr %p
  ret void
}

define weak_odr hidden i32 @Wyve$Async_takeInt32_of_(i64 %place, i64 %task) nounwind alwaysinline {
  %h = inttoptr i64 %task to ptr
  %at = add i64 %place, 4
  %p = getelementptr i64, ptr %h, i64 %at
  %v = load i32, ptr %p
  ret i32 %v
}

define weak_odr hidden void @Wyve$Async_giveUInt32_at_(ptr %promise, i32 %value, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store i32 %value, ptr %p
  ret void
}

define weak_odr hidden i32 @Wyve$Async_takeUInt32_of_(i64 %place, i64 %task) nounwind alwaysinline {
  %h = inttoptr i64 %task to ptr
  %at = add i64 %place, 4
  %p = getelementptr i64, ptr %h, i64 %at
  %v = load i32, ptr %p
  ret i32 %v
}

define weak_odr hidden void @Wyve$Async_giveUInt64_at_(ptr %promise, i64 %value, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store i64 %value, ptr %p
  ret void
}

define weak_odr hidden i64 @Wyve$Async_takeUInt64_of_(i64 %place, i64 %task) nounwind alwaysinline {
  %h = inttoptr i64 %task to ptr
  %at = add i64 %place, 4
  %p = getelementptr i64, ptr %h, i64 %at
  %v = load i64, ptr %p
  ret i64 %v
}

define weak_odr hidden void @Wyve$Async_giveFloat_at_(ptr %promise, float %value, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store float %value, ptr %p
  ret void
}

define weak_odr hidden float @Wyve$Async_takeFloat_of_(i64 %place, i64 %task) nounwind alwaysinline {
  %h = inttoptr i64 %task to ptr
  %at = add i64 %place, 4
  %p = getelementptr i64, ptr %h, i64 %at
  %v = load float, ptr %p
  ret float %v
}

define weak_odr hidden void @Wyve$Async_giveDouble_at_(ptr %promise, double %value, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store double %value, ptr %p
  ret void
}

define weak_odr hidden double @Wyve$Async_takeDouble_of_(i64 %place, i64 %task) nounwind alwaysinline {
  %h = inttoptr i64 %task to ptr
  %at = add i64 %place, 4
  %p = getelementptr i64, ptr %h, i64 %at
  %v = load double, ptr %p
  ret double %v
}

define weak_odr hidden void @Wyve$Async_giveByte_at_(ptr %promise, i8 zeroext %value, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store i8 %value, ptr %p
  ret void
}

define weak_odr hidden zeroext i8 @Wyve$Async_takeByte_of_(i64 %place, i64 %task) nounwind alwaysinline {
  %h = inttoptr i64 %task to ptr
  %at = add i64 %place, 4
  %p = getelementptr i64, ptr %h, i64 %at
  %v = load i8, ptr %p
  ret i8 %v
}

define weak_odr hidden void @Wyve$Async_giveInt64_at_(ptr %promise, i64 %value, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store i64 %value, ptr %p
  ret void
}

define weak_odr hidden i64 @Wyve$Async_takeInt64_of_(i64 %place, i64 %task) nounwind alwaysinline {
  %h = inttoptr i64 %task to ptr
  %at = add i64 %place, 4
  %p = getelementptr i64, ptr %h, i64 %at
  %v = load i64, ptr %p
  ret i64 %v
}

define weak_odr hidden void @Wyve$Async_giveBool_at_(ptr %promise, i1 zeroext %value, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store i1 %value, ptr %p
  ret void
}

define weak_odr hidden zeroext i1 @Wyve$Async_takeBool_of_(i64 %place, i64 %task) nounwind alwaysinline {
  %h = inttoptr i64 %task to ptr
  %at = add i64 %place, 4
  %p = getelementptr i64, ptr %h, i64 %at
  %v = load i1, ptr %p
  ret i1 %v
}

define weak_odr hidden void @Wyve$Async_giveAt_string_(ptr %promise, i64 %place, ptr %text.bytes, i64 %text.length) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store ptr %text.bytes, ptr %p
  %n = getelementptr i64, ptr %p, i64 1
  store i64 %text.length, ptr %n
  ret void
}

define weak_odr hidden void @Wyve$Async_bytesAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind alwaysinline {
  %from = inttoptr i64 %address to ptr
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %count, i1 false)
  ret void
}

define weak_odr hidden void @Wyve$Async_giveInt32s_count_at_(ptr %promise, ptr %values, i64 %count, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store ptr %values, ptr %p
  %n = getelementptr i64, ptr %p, i64 1
  store i64 %count, ptr %n
  ret void
}

define weak_odr hidden void @Wyve$Async_int32sAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind alwaysinline {
  %from = inttoptr i64 %address to ptr
  %size = shl i64 %count, 2
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %size, i1 false)
  ret void
}

define weak_odr hidden void @Wyve$Async_giveUInt32s_count_at_(ptr %promise, ptr %values, i64 %count, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store ptr %values, ptr %p
  %n = getelementptr i64, ptr %p, i64 1
  store i64 %count, ptr %n
  ret void
}

define weak_odr hidden void @Wyve$Async_uint32sAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind alwaysinline {
  %from = inttoptr i64 %address to ptr
  %size = shl i64 %count, 2
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %size, i1 false)
  ret void
}

define weak_odr hidden void @Wyve$Async_giveUInt64s_count_at_(ptr %promise, ptr %values, i64 %count, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store ptr %values, ptr %p
  %n = getelementptr i64, ptr %p, i64 1
  store i64 %count, ptr %n
  ret void
}

define weak_odr hidden void @Wyve$Async_uint64sAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind alwaysinline {
  %from = inttoptr i64 %address to ptr
  %size = shl i64 %count, 3
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %size, i1 false)
  ret void
}

define weak_odr hidden void @Wyve$Async_giveFloats_count_at_(ptr %promise, ptr %values, i64 %count, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store ptr %values, ptr %p
  %n = getelementptr i64, ptr %p, i64 1
  store i64 %count, ptr %n
  ret void
}

define weak_odr hidden void @Wyve$Async_floatsAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind alwaysinline {
  %from = inttoptr i64 %address to ptr
  %size = shl i64 %count, 2
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %size, i1 false)
  ret void
}

define weak_odr hidden void @Wyve$Async_giveDoubles_count_at_(ptr %promise, ptr %values, i64 %count, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store ptr %values, ptr %p
  %n = getelementptr i64, ptr %p, i64 1
  store i64 %count, ptr %n
  ret void
}

define weak_odr hidden void @Wyve$Async_doublesAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind alwaysinline {
  %from = inttoptr i64 %address to ptr
  %size = shl i64 %count, 3
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %size, i1 false)
  ret void
}

define weak_odr hidden void @Wyve$Async_giveBytes_count_at_(ptr %promise, ptr %values, i64 %count, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store ptr %values, ptr %p
  %n = getelementptr i64, ptr %p, i64 1
  store i64 %count, ptr %n
  ret void
}

define weak_odr hidden void @Wyve$Async_giveInt64s_count_at_(ptr %promise, ptr %values, i64 %count, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store ptr %values, ptr %p
  %n = getelementptr i64, ptr %p, i64 1
  store i64 %count, ptr %n
  ret void
}

define weak_odr hidden void @Wyve$Async_int64sAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind alwaysinline {
  %from = inttoptr i64 %address to ptr
  %size = shl i64 %count, 3
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %size, i1 false)
  ret void
}

define weak_odr hidden void @Wyve$Async_giveBools_count_at_(ptr %promise, ptr %values, i64 %count, i64 %place) nounwind alwaysinline {
  %at = add i64 %place, 2
  %p = getelementptr i64, ptr %promise, i64 %at
  store ptr %values, ptr %p
  %n = getelementptr i64, ptr %p, i64 1
  store i64 %count, ptr %n
  ret void
}

define weak_odr hidden void @Wyve$Async_boolsAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind alwaysinline {
  %from = inttoptr i64 %address to ptr
  %size = shl i64 %count, 0
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %size, i1 false)
  ret void
}
