; Tasks that are on their way together. To those who stop tasks a group is one, too: where the frame of a coroutine has what ends it, it has
; `wyve_async_group_end`, which stops all that are in it, the last one first.
; nothing, what ends it, how many, room for how many, and the tasks

define weak_odr hidden fastcc void @wyve_async_group_end(ptr %group) nounwind {
entry:
  %np = getelementptr i64, ptr %group, i64 2
  %n = load i64, ptr %np
  %ap = getelementptr i64, ptr %group, i64 4
  %all = load ptr, ptr %ap
  br label %each
each:
  %left = phi i64 [ %n, %entry ], [ %i, %stop ]
  %none = icmp eq i64 %left, 0
  br i1 %none, label %end, label %stop
stop:
  %i = sub i64 %left, 1
  %p = getelementptr ptr, ptr %all, i64 %i
  %task = load ptr, ptr %p
  call void @llvm.coro.destroy(ptr %task)
  br label %each
end:
  call void @free(ptr %all)
  call void @wyve_async_free(ptr %group, i64 40)
  ret void
}

define weak_odr hidden i64 @Wyve$Async_group() nounwind {
  %group = call ptr @wyve_async_memory(i64 40)
  call void @llvm.memset.p0.i64(ptr %group, i8 0, i64 40, i1 false)
  %e = getelementptr ptr, ptr %group, i64 1
  store ptr @wyve_async_group_end, ptr %e
  %r = ptrtoint ptr %group to i64
  ret i64 %r
}

define weak_odr hidden void @Wyve$Async_add_to_(i64 %task, i64 %to) nounwind {
  %group = inttoptr i64 %to to ptr
  %np = getelementptr i64, ptr %group, i64 2
  %n = load i64, ptr %np
  %rp = getelementptr i64, ptr %group, i64 3
  %room = load i64, ptr %rp
  %ap = getelementptr i64, ptr %group, i64 4
  %full = icmp eq i64 %n, %room
  br i1 %full, label %grow, label %put
grow:
  %twice = shl i64 %room, 1
  %first = icmp eq i64 %room, 0
  %more = select i1 %first, i64 8, i64 %twice
  %bytes = shl i64 %more, 3
  %old = load ptr, ptr %ap
  %new = call ptr @realloc(ptr %old, i64 %bytes)
  %none = icmp eq ptr %new, null
  br i1 %none, label %stop, label %grown
stop:
  call void @llvm.trap()
  unreachable
grown:
  store ptr %new, ptr %ap
  store i64 %more, ptr %rp
  br label %put
put:
  %all = load ptr, ptr %ap
  %p = getelementptr i64, ptr %all, i64 %n
  store i64 %task, ptr %p
  %n1 = add i64 %n, 1
  store i64 %n1, ptr %np
  ret void
}

define weak_odr hidden i64 @Wyve$Async_countOf_(i64 %of) nounwind {
  %group = inttoptr i64 %of to ptr
  %np = getelementptr i64, ptr %group, i64 2
  %n = load i64, ptr %np
  ret i64 %n
}

define weak_odr hidden i64 @Wyve$Async_at_of_(i64 %i, i64 %of) nounwind {
  %group = inttoptr i64 %of to ptr
  %np = getelementptr i64, ptr %group, i64 2
  %n = load i64, ptr %np
  %in = icmp ult i64 %i, %n
  br i1 %in, label %take, label %stop
stop:
  call void @llvm.trap()
  unreachable
take:
  %ap = getelementptr i64, ptr %group, i64 4
  %all = load ptr, ptr %ap
  %p = getelementptr i64, ptr %all, i64 %i
  %task = load i64, ptr %p
  ret i64 %task
}
