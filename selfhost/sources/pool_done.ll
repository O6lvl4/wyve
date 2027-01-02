
; An array that is not used any more, before its pool closes: a place of its own is given back at once. What lies in the pool stays there.
define weak_odr hidden void @wyve_pool_done(ptr %from) nounwind noinline cold {
entry:
  %l = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_places)
  br label %each
each:
  %link = phi ptr [ %l, %entry ], [ %p, %other ]
  %p = load ptr, ptr %link
  %none = icmp eq ptr %p, null
  br i1 %none, label %done, label %is
is:
  %a = getelementptr i8, ptr %p, i64 64
  %it = icmp eq ptr %a, %from
  br i1 %it, label %gone, label %other
other:
  br label %each
gone:
  %more = load ptr, ptr %p
  store ptr %more, ptr %link
  call void @wyve_pool_place_back(ptr %p)
  ret void
done:
  ret void
}
