; The same where no object ever gets a string or an array: then nothing has to be looked at when they go, and they can stand in one row, whatever their kinds.
; The row goes on in the next chunk where one is full. At the end of a pool it is as long again as it was at its start, and the chunks behind that are used again.
;
; The next free place, the end of the chunk, and the chunk. A chunk begins with the one before it, the one behind it, and its end.
%wyve.row = type { ptr, ptr, ptr }
@wyve_heap_row = linkonce_odr thread_local global %wyve.row zeroinitializer

define linkonce_odr void @wyve_heap_row_more(ptr %r) nounwind noinline cold {
  %r.chunk = getelementptr %wyve.row, ptr %r, i64 0, i32 2
  %c = load ptr, ptr %r.chunk
  %none = icmp eq ptr %c, null
  br i1 %none, label %new, label %ask
ask:
  %c.next.at = getelementptr ptr, ptr %c, i64 1
  %c.next = load ptr, ptr %c.next.at
  %last = icmp eq ptr %c.next, null
  br i1 %last, label %new, label %use
new:
  %n = call ptr @malloc(i64 CHUNK)
  %bad = icmp eq ptr %n, null
  br i1 %bad, label %trap, label %fine
fine:
  store ptr %c, ptr %n
  %n.next = getelementptr ptr, ptr %n, i64 1
  store ptr null, ptr %n.next
  %n.end.at = getelementptr ptr, ptr %n, i64 2
  %n.end = getelementptr i8, ptr %n, i64 CHUNK
  store ptr %n.end, ptr %n.end.at
  br i1 %none, label %use, label %link
link:
  %l.at = getelementptr ptr, ptr %c, i64 1
  store ptr %n, ptr %l.at
  br label %use
use:
  %u = phi ptr [ %c.next, %ask ], [ %n, %fine ], [ %n, %link ]
  store ptr %u, ptr %r.chunk
  %first = getelementptr i8, ptr %u, i64 32
  store ptr %first, ptr %r
  %u.end.at = getelementptr ptr, ptr %u, i64 2
  %u.end = load ptr, ptr %u.end.at
  %r.end = getelementptr %wyve.row, ptr %r, i64 0, i32 1
  store ptr %u.end, ptr %r.end
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i64 @Wyve$Heap_make_size_strong_(i64 %start, i64 %size, i64 %strong) nounwind alwaysinline {
  %r = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_row)
  br label %look
look:
  %o = load ptr, ptr %r
  %r.end = getelementptr %wyve.row, ptr %r, i64 0, i32 1
  %end = load ptr, ptr %r.end
  %from = ptrtoint ptr %o to i64
  %to = ptrtoint ptr %end to i64
  %left = sub i64 %to, %from
  %full = icmp ult i64 %left, %size
  br i1 %full, label %more, label %here
more:
  call void @wyve_heap_row_more(ptr %r)
  br label %look
here:
  %next = getelementptr i8, ptr %o, i64 %size
  store ptr %next, ptr %r
  call void @llvm.memset.p0.i64(ptr align 8 %o, i8 0, i64 %size, i1 false)
  ret i64 %from
}

define linkonce_odr i64 @Wyve$Heap_enter() nounwind alwaysinline {
  %r = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_row)
  %o = load ptr, ptr %r
  %mark = ptrtoint ptr %o to i64
  ret i64 %mark
}

define linkonce_odr void @Wyve$Heap_leave_(i64 %mark) nounwind {
  %r = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_row)
  %r.chunk = getelementptr %wyve.row, ptr %r, i64 0, i32 2
  %now = load ptr, ptr %r.chunk
  %none = icmp eq ptr %now, null
  br i1 %none, label %out, label %look
look:
  ; the chunk that the mark is in. It is the first one if there was none yet
  %c = phi ptr [ %now, %0 ], [ %before, %back ]
  %c.end.at = getelementptr ptr, ptr %c, i64 2
  %c.end = load ptr, ptr %c.end.at
  %from = ptrtoint ptr %c to i64
  %to = ptrtoint ptr %c.end to i64
  ; a mark is never at the start of a chunk, but may be at the end of the one that happens to lie before it
  %above = icmp ugt i64 %mark, %from
  %below = icmp ule i64 %mark, %to
  %in = and i1 %above, %below
  br i1 %in, label %here, label %see
see:
  %before = load ptr, ptr %c
  %first = icmp eq ptr %before, null
  br i1 %first, label %start, label %back
back:
  br label %look
start:
  %o = getelementptr i8, ptr %c, i64 32
  %o.n = ptrtoint ptr %o to i64
  br label %here
here:
  %far = phi i64 [ %mark, %look ], [ %o.n, %start ]
  %p = inttoptr i64 %far to ptr
  store ptr %p, ptr %r
  %r.end = getelementptr %wyve.row, ptr %r, i64 0, i32 1
  store ptr %c.end, ptr %r.end
  store ptr %c, ptr %r.chunk
  br label %out
out:
  ret void
}
