; what this thread took for such places since a loop was last told of it. They are not in the chunks that a loop looks at, so after 256 KB the pool leaves out as
; many addresses of its chunk, which nobody writes to, and the loop asks: see `pool_full.ll`
@wyve_pool_outside = weak_odr hidden thread_local global i64 0
define weak_odr hidden void @wyve_pool_tell(ptr %s, i64 %up) nounwind noinline cold {
  %o = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_outside)
  %was = load i64, ptr %o
  %now = add i64 %was, %up
  %much = icmp ugt i64 %now, TURN_DUE
  br i1 %much, label %tell, label %count
count:
  store i64 %now, ptr %o
  ret void
tell:
  store i64 0, ptr %o
  %d = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_due)
  store i1 true, ptr %d
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  %has = icmp ugt i64 %left, TURN_ROOM
  br i1 %has, label %skip, label %grow
skip:
  %next = getelementptr i8, ptr %cur, i64 TURN_NEXT
  store ptr %next, ptr %s
  ret void
grow:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 0, i64 TURN_CHUNK, i1 false)
  ret void
}
