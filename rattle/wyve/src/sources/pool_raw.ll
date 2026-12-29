
define weak_odr noalias ptr @wyve_pool_alloc_raw(i64 %bytes) nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %more = add i64 %bytes, 15
  %bad = icmp ult i64 %more, %bytes
  br i1 %bad, label %trap, label %fine
fine:
  %up = and i64 %more, -16
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  ; also for nothing at all when there is no chunk yet: null is for an array that is gone
  %full = icmp ule i64 %left, %up
  br i1 %full, label %grow, label %take
take:
  %next = getelementptr i8, ptr %cur, i64 %up
  store ptr %next, ptr %s
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %zero = load ptr, ptr %high
  %used = icmp ult ptr %cur, %zero
  br i1 %used, label %clear, label %clean
clear:
  br label %clean
clean:
  ret ptr %cur
grow:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %up, i1 false)
  ret ptr %new
trap:
  call void @llvm.trap()
  unreachable
}
