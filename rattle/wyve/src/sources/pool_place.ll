
; A place of its own for a large array that had to move. It has many more addresses than it needs, and gets longer where it is: the system gives memory
; only for what is written to. So no old one stays behind for each time that it grew. The place goes when the pool closes that it was made in.
%wyve.place = type { ptr, ptr, ptr, ptr, i64 } ; the one before, its end, the chunk and the next free byte of the pool when it was made, and how much was used
@wyve_pool_places = weak_odr hidden thread_local global ptr null
; some that nobody has now: memory that was used before is faster than new memory
@wyve_pool_idle = weak_odr hidden global [4 x ptr] zeroinitializer

; before a pool closes: `cur` and `chunk` are its mark
define weak_odr hidden void @wyve_pool_leave(ptr %cur, ptr %chunk) nounwind alwaysinline {
  %l = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_places)
  %p = load ptr, ptr %l
  %none = icmp eq ptr %p, null
  br i1 %none, label %done, label %some
some:
  call void @wyve_pool_leave_some(ptr %cur, ptr %chunk)
  br label %done
done:
  ret void
}

define weak_odr hidden void @wyve_pool_leave_some(ptr %cur, ptr %chunk) nounwind noinline {
entry:
  %l = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_places)
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %first = load ptr, ptr %newest
  br label %each
each:
  %p = load ptr, ptr %l
  %none = icmp eq ptr %p, null
  br i1 %none, label %done, label %ask
ask:
  %p.chunk = getelementptr %wyve.place, ptr %p, i64 0, i32 2
  %c = load ptr, ptr %p.chunk
  %same = icmp eq ptr %c, %chunk
  br i1 %same, label %here, label %look
here:
  %p.pos = getelementptr %wyve.place, ptr %p, i64 0, i32 3
  %pos = load ptr, ptr %p.pos
  %inside = icmp uge ptr %pos, %cur
  br i1 %inside, label %free, label %done
look:
  ; in a chunk that came after the mark, or in one before it?
  %q = phi ptr [ %first, %ask ], [ %before, %next ]
  %at = icmp eq ptr %q, %chunk
  br i1 %at, label %done, label %is
is:
  %it = icmp eq ptr %q, %c
  br i1 %it, label %free, label %next
next:
  %before = load ptr, ptr %q
  %end = icmp eq ptr %before, null
  br i1 %end, label %done, label %look
free:
  %more = load ptr, ptr %p
  store ptr %more, ptr %l
  call void @wyve_pool_place_back(ptr %p)
  br label %each
done:
  ret void
}

; where the array goes that has to have `up` bytes, or null if there is no such place
define weak_odr hidden ptr @wyve_pool_place(ptr %from, i64 %had, i64 %up, i1 %alone) nounwind noinline cold {
entry:
  %l = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_places)
  %head = load ptr, ptr %l
  br i1 %alone, label %each, label %new
each:
  %p = phi ptr [ %head, %entry ], [ %next, %other ]
  %none = icmp eq ptr %p, null
  br i1 %none, label %new, label %is
is:
  %a = getelementptr i8, ptr %p, i64 64
  %it = icmp eq ptr %a, %from
  br i1 %it, label %fits, label %other
other:
  %next = load ptr, ptr %p
  br label %each
fits:
  %p.end = getelementptr %wyve.place, ptr %p, i64 0, i32 1
  %end = load ptr, ptr %p.end
  %e = ptrtoint ptr %end to i64
  %f = ptrtoint ptr %from to i64
  %room = sub i64 %e, %f
  %ok = icmp ule i64 %up, %room
  br i1 %ok, label %stay, label %new
stay:
  %u = getelementptr %wyve.place, ptr %p, i64 0, i32 4
  store i64 %up, ptr %u
  ret ptr %from
new:
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %c.end = load ptr, ptr %s.end
  %cur.a = ptrtoint ptr %cur to i64
  %c.b = ptrtoint ptr %c.end to i64
  %left = sub i64 %c.b, %cur.a
  ; a few bytes of the pool, so that it is plain whether the place or a pool came first
  %has = icmp ugt i64 %left, 16
  %huge = icmp ugt i64 %up, 1099511627776
  %not = xor i1 %huge, true
  %may = and i1 %has, %not
  br i1 %may, label %ask, label %no
ask:
  ; whole pages, also of 64 KB
  %four.0 = shl i64 %up, 2
  %four.1 = add i64 %four.0, 65535
  %four = and i64 %four.1, -65536
  %most = call i64 @llvm.umax.i64(i64 %four, i64 536870912)
  %n = call ptr @wyve_pool_place_get(i64 %most, i64 %had, i64 %up)
  %empty = icmp eq ptr %n, null
  br i1 %empty, label %no, label %made
made:
  store ptr %head, ptr %n
  %n.used = getelementptr %wyve.place, ptr %n, i64 0, i32 4
  store i64 %up, ptr %n.used
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %chunk = load ptr, ptr %newest
  %n.chunk = getelementptr %wyve.place, ptr %n, i64 0, i32 2
  store ptr %chunk, ptr %n.chunk
  %n.pos = getelementptr %wyve.place, ptr %n, i64 0, i32 3
  store ptr %cur, ptr %n.pos
  store ptr %n, ptr %l
  %cur.next = getelementptr i8, ptr %cur, i64 16
  store ptr %cur.next, ptr %s
  %to = getelementptr i8, ptr %n, i64 64
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %from, i64 %had, i1 false)
  ret ptr %to
no:
  ret ptr null
}
; an empty one. What `had` bytes are about to be written to is as it was.
define weak_odr hidden ptr @wyve_pool_place_get(i64 %most, i64 %had, i64 %up) nounwind noinline cold {
entry:
  br label %each
each:
  %i = phi i64 [ 0, %entry ], [ %i.1, %next ]
  %slot = getelementptr [4 x ptr], ptr @wyve_pool_idle, i64 0, i64 %i
  %p = atomicrmw xchg ptr %slot, ptr null acq_rel
  %none = icmp eq ptr %p, null
  br i1 %none, label %next, label %there
next:
  %i.1 = add i64 %i, 1
  %last = icmp eq i64 %i.1, 4
  br i1 %last, label %new, label %each
there:
  %p.end = getelementptr %wyve.place, ptr %p, i64 0, i32 1
  %end = load ptr, ptr %p.end
  %e = ptrtoint ptr %end to i64
  %a = ptrtoint ptr %p to i64
  %size = sub i64 %e, %a
  %fits = icmp uge i64 %size, %most
  br i1 %fits, label %clean, label %small
small:
  %g0 = call i32 @munmap(ptr %p, i64 %size)
  br label %next
clean:
  %p.used = getelementptr %wyve.place, ptr %p, i64 0, i32 4
  %used = load i64, ptr %p.used
  %more = icmp ugt i64 %used, %had
  br i1 %more, label %clear, label %give
clear:
  %from = getelementptr i8, ptr %p, i64 64
  %rest = getelementptr i8, ptr %from, i64 %had
  %many = sub i64 %used, %had
  call void @llvm.memset.p0.i64(ptr %rest, i8 0, i64 %many, i1 false)
  br label %give
give:
  ret ptr %p
new:
  ; not by `calloc`: what was given back to that may be used again, and is all written to then
  %n = call ptr @mmap(ptr null, i64 %most, i32 3, i32 FLAGS, i32 -1, i64 0)
  %n.a = ptrtoint ptr %n to i64
  %empty = icmp eq i64 %n.a, -1
  br i1 %empty, label %no, label %made
made:
  %n.end = getelementptr %wyve.place, ptr %n, i64 0, i32 1
  %limit = getelementptr i8, ptr %n, i64 %most
  store ptr %limit, ptr %n.end
  ret ptr %n
no:
  ret ptr null
}

define weak_odr hidden void @wyve_pool_place_back(ptr %p.0) nounwind noinline cold {
entry:
  %u = getelementptr %wyve.place, ptr %p.0, i64 0, i32 4
  %used = load i64, ptr %u
  ; that much is kept at most, each
  %much = icmp ugt i64 %used, 33554432
  br i1 %much, label %go, label %each
each:
  %i = phi i64 [ 0, %entry ], [ %i.1, %next ]
  %p = phi ptr [ %p.0, %entry ], [ %old, %next ]
  %slot = getelementptr [4 x ptr], ptr @wyve_pool_idle, i64 0, i64 %i
  %old = atomicrmw xchg ptr %slot, ptr %p acq_rel
  %none = icmp eq ptr %old, null
  br i1 %none, label %done, label %next
next:
  %i.1 = add i64 %i, 1
  %last = icmp eq i64 %i.1, 4
  br i1 %last, label %go, label %each
go:
  %q = phi ptr [ %p.0, %entry ], [ %old, %next ]
  %end.p = getelementptr %wyve.place, ptr %q, i64 0, i32 1
  %end = load ptr, ptr %end.p
  %a = ptrtoint ptr %q to i64
  %b = ptrtoint ptr %end to i64
  %n = sub i64 %b, %a
  %gone = call i32 @munmap(ptr %q, i64 %n)
  br label %done
done:
  ret void
}
declare ptr @mmap(ptr, i64, i32, i32, i32, i64)
declare i32 @munmap(ptr, i64)
