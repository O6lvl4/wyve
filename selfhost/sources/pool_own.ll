  %l = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_places)
  br label %each
each:
  %link = phi ptr [ %l, %look ], [ %p, %is ]
  %p = load ptr, ptr %link
  %none = icmp eq ptr %p, null
  br i1 %none, label %yes, label %is
is:
  %a = getelementptr i8, ptr %p, i64 64
  %it = icmp eq ptr %a, %now
  br i1 %it, label %no, label %each
