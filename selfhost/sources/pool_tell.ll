; what this thread took for such places since a loop was last told of it. They are not in the chunks that a loop looks at, so after 256 KB the pool goes on in a
; new chunk, and the loop asks: see `pool_full.ll`
@wyve_pool_outside = weak_odr hidden thread_local global i64 0
define weak_odr hidden void @wyve_pool_tell(ptr %s, i64 %up) nounwind noinline cold {
  %o = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_outside)
  %was = load i64, ptr %o
  %now = add i64 %was, %up
  %much = icmp ugt i64 %now, 262144
  br i1 %much, label %tell, label %count
count:
  store i64 %now, ptr %o
  ret void
tell:
  store i64 0, ptr %o
  %d = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_due)
  store i1 true, ptr %d
  %new = call ptr @wyve_pool_grow(ptr %s, i64 0, i64 0, i1 false)
  ret void
}
