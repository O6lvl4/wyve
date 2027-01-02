
; The pool of a task: what `@wyve_pool` is for a thread, with a first chunk that is as small as most tasks need.
; That one is only used by this task, and so it is no `wyve_pool_keep` that takes it back.
define weak_odr hidden void @wyve_async_pool_begin(ptr %pool) nounwind {
  %c = call ptr @wyve_async_memory(i64 1024)
  %end = getelementptr i8, ptr %c, i64 1024
  store ptr null, ptr %c
  %c.end = getelementptr i8, ptr %c, i64 8
  store ptr %end, ptr %c.end
  ; nothing in it is known to be zero
  %c.high = getelementptr i8, ptr %c, i64 16
  store ptr %end, ptr %c.high
  %at = getelementptr i8, ptr %c, i64 32
  store ptr %at, ptr %pool
  %p.end = getelementptr ptr, ptr %pool, i64 1
  store ptr %end, ptr %p.end
  %newest = getelementptr ptr, ptr %pool, i64 2
  store ptr %c, ptr %newest
  %high = getelementptr ptr, ptr %pool, i64 3
  store ptr %end, ptr %high
  ret void
}

; the task's and the thread's change places
define weak_odr hidden void @wyve_async_pool_swap(ptr %pool) nounwind alwaysinline {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %a = load <4 x i64>, ptr %s, align 8
  %b = load <4 x i64>, ptr %pool, align 8
  store <4 x i64> %b, ptr %s, align 8
  store <4 x i64> %a, ptr %pool, align 8
  ret void
}

define weak_odr hidden void @wyve_async_pool_end(ptr %pool) nounwind {
entry:
  %newest = getelementptr ptr, ptr %pool, i64 2
  %first = load ptr, ptr %newest
  ; of the newest it is known how far it was used. It may have 512 MB of addresses, and hardly any memory
  %came = load ptr, ptr %pool
  %high = getelementptr ptr, ptr %pool, i64 3
  %was = load ptr, ptr %high
  %past = icmp ugt ptr %came, %was
  %now = select i1 %past, ptr %came, ptr %was
  br label %each
each:
  %c = phi ptr [ %first, %entry ], [ %before, %more ]
  %c.used = phi ptr [ %now, %entry ], [ null, %more ]
  %before = load ptr, ptr %c
  %own = icmp eq ptr %before, null
  br i1 %own, label %last, label %more
more:
  ; and of the others nobody has kept it
  %c.end = getelementptr i8, ptr %c, i64 8
  %end = load ptr, ptr %c.end
  %unknown = icmp eq ptr %c.used, null
  %until = select i1 %unknown, ptr %end, ptr %c.used
  %c.high = getelementptr i8, ptr %c, i64 16
  store ptr %until, ptr %c.high
  call void @wyve_pool_keep(ptr %c)
  br label %each
last:
  call void @wyve_async_free(ptr %c, i64 1024)
  ret void
}
