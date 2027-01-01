; some that nobody has now: memory that was used before is faster than new memory
@wyve_pool_idle = weak_odr hidden global [4 x ptr] zeroinitializer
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
  call void @wyve_pool_place_large(ptr %p, i64 %had, i64 %up)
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
  ; whole pages, also of 64 KB, and so many addresses that it hardly ever has to move again
  %four.0 = shl i64 %up, 6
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
  call void @wyve_pool_place_large(ptr %n, i64 %had, i64 %up)
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %chunk = load ptr, ptr %newest
  %n.chunk = getelementptr %wyve.place, ptr %n, i64 0, i32 2
  store ptr %chunk, ptr %n.chunk
  %n.pos = getelementptr %wyve.place, ptr %n, i64 0, i32 3
  store ptr %cur, ptr %n.pos
  store ptr %n, ptr %l
  %one.more = atomicrmw add ptr @wyve_pool_placed, i64 1 monotonic
  %o = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_outside)
  %o.was = load i64, ptr %o
  %o.now = add i64 %o.was, %up
  store i64 %o.now, ptr %o
  store atomic ptr @wyve_pool_leave_some, ptr @wyve_pool_leaver monotonic, align 8
  %cur.next = getelementptr i8, ptr %cur, i64 16
  store ptr %cur.next, ptr %s
  %to = getelementptr i8, ptr %n, i64 64
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %from, i64 %had, i1 false)
  ret ptr %to
no:
  ret ptr null
}
; From 1 MB on Linux may give 2 MB at a time, which it is asked for less often. With less than that, each place would take 2 MB for a few KB.
define weak_odr hidden void @wyve_pool_place_large(ptr %p, i64 %had, i64 %up) nounwind {
  ; by what was full: the new length may be four times that, and most of it stays empty. Of 16 MB enough is filled in any case
  %full = icmp uge i64 %had, 1048576
  %much = icmp uge i64 %up, 16777216
  %large = or i1 %full, %much
  br i1 %large, label %ask, label %done
ask:
  %more = add i64 %up, 2097215
  %whole = and i64 %more, -2097152
MANY  br label %done
done:
  ret void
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
  ; before the first byte is written: that would already take 2 MB
QUIET  %n.end = getelementptr %wyve.place, ptr %n, i64 0, i32 1
  %limit = getelementptr i8, ptr %n, i64 %most
  store ptr %limit, ptr %n.end
  ret ptr %n
no:
  ret ptr null
}

define weak_odr hidden void @wyve_pool_place_back(ptr %p.0) nounwind noinline cold {
entry:
  %one.less = atomicrmw sub ptr @wyve_pool_placed, i64 1 monotonic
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
