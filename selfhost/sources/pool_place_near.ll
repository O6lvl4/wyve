; The same where addresses are memory, as for WebAssembly: a place has just the room that was asked for. To get longer it goes to `realloc`, which makes it longer
; where it is, if nothing lies behind it, or gives the old one back. Only an array that nobody else sees may do that: any other gets a new place, and the old one
; stays until the pool closes.
define weak_odr hidden ptr @wyve_pool_place(ptr %from, i64 %had, i64 %up, i1 %alone) nounwind noinline cold {
entry:
  %l = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_places)
  %size = add i64 %up, 64
  %huge = icmp ugt i64 %size, 4294901760
  br i1 %huge, label %no, label %may
may:
  br i1 %alone, label %each, label %new
each:
  %link = phi ptr [ %l, %may ], [ %p, %other ]
  %p = load ptr, ptr %link
  %none = icmp eq ptr %p, null
  br i1 %none, label %new, label %is
is:
  %a = getelementptr i8, ptr %p, i64 64
  %it = icmp eq ptr %a, %from
  br i1 %it, label %longer, label %other
other:
  br label %each
longer:
  ; it keeps its owner, and its place in the list
  %r = call ptr @realloc(ptr %p, i64 %size)
  %gone = icmp eq ptr %r, null
  br i1 %gone, label %no, label %moved
moved:
  store ptr %r, ptr %link
  %r.to = getelementptr i8, ptr %r, i64 64
  %r.rest = getelementptr i8, ptr %r.to, i64 %had
  %r.more = sub i64 %up, %had
  call void @llvm.memset.p0.i64(ptr %r.rest, i8 0, i64 %r.more, i1 false)
  ret ptr %r.to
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
  br i1 %has, label %ask, label %no
ask:
  %n = call ptr @calloc(i64 1, i64 %size)
  %empty = icmp eq ptr %n, null
  br i1 %empty, label %no, label %made
made:
  %head = load ptr, ptr %l
  store ptr %head, ptr %n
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
define weak_odr hidden void @wyve_pool_place_back(ptr %p) nounwind noinline cold {
  %one.less = atomicrmw sub ptr @wyve_pool_placed, i64 1 monotonic
  call void @free(ptr %p)
  ret void
}
