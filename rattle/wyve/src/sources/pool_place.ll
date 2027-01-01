
; A place of its own for a large array that had to move. It has many more addresses than it needs, and gets longer where it is: the system gives memory
; only for what is written to. So no old one stays behind for each time that it grew. The place goes when the pool closes that it was made in.
%wyve.place = type { ptr, ptr, ptr, ptr } ; the one before, its end, and the chunk and the next free byte of the pool when it was made
@wyve_pool_places = weak_odr hidden thread_local global ptr null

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
  %f.end.p = getelementptr %wyve.place, ptr %p, i64 0, i32 1
  %f.end = load ptr, ptr %f.end.p
  %f.a = ptrtoint ptr %p to i64
  %f.b = ptrtoint ptr %f.end to i64
  %f.n = sub i64 %f.b, %f.a
  %gone = call i32 @munmap(ptr %p, i64 %f.n)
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
  ; not by `calloc`: what was given back to that may be used again, and is all written to then
  %n = call ptr @mmap(ptr null, i64 %most, i32 3, i32 FLAGS, i32 -1, i64 0)
  %n.a = ptrtoint ptr %n to i64
  %empty = icmp eq i64 %n.a, -1
  br i1 %empty, label %no, label %made
made:
  store ptr %head, ptr %n
  %n.end = getelementptr %wyve.place, ptr %n, i64 0, i32 1
  %limit = getelementptr i8, ptr %n, i64 %most
  store ptr %limit, ptr %n.end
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
declare ptr @mmap(ptr, i64, i32, i32, i32, i64)
declare i32 @munmap(ptr, i64)
