; Where no pool of the program has an object in sight from before, all that were made in one go at its end, and nobody counts them: see `isAtOnce` in
; `Heap.wyv`. Each kind goes back to where it was in its piece. The pieces that were taken since are empty then. Strings and arrays of objects are elsewhere,
; and go back one by one.
;
; The kinds of which there was ever a piece
@wyve_heap_used = linkonce_odr thread_local global {i64, [256 x ptr]} zeroinitializer

; The next piece. What it was before stays known in the new one: `next` is free while a piece is in use.
define linkonce_odr void @wyve_heap_piece_on(ptr %k, i64 %size, i64 %strong) nounwind noinline cold {
  %k.piece = getelementptr %wyve.kind, ptr %k, i64 0, i32 4
  %was = load ptr, ptr %k.piece
  call void @wyve_heap_piece(ptr %k, i64 %size, i64 %strong)
  %now = load ptr, ptr %k.piece
  %next = getelementptr %wyve.piece, ptr %now, i64 0, i32 5
  store ptr %was, ptr %next
  %first = icmp eq ptr %was, null
  br i1 %first, label %note, label %done
note:
  %u = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_used)
  %many = load i64, ptr %u
  %at = getelementptr {i64, [256 x ptr]}, ptr %u, i64 0, i32 1, i64 %many
  store ptr %k, ptr %at
  %more = add i64 %many, 1
  store i64 %more, ptr %u
  br label %done
done:
  ret void
}

; Notes for each kind which piece is in use, and how far. They go where objects are noted elsewhere: here none is.
define linkonce_odr i64 @Wyve$Heap_enter() nounwind {
  %u = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_used)
  %many = load i64, ptr %u
  %mark = call i64 @Wyve$Heap_mark()
  %x = call i64 @Wyve$Heap_note_(i64 %many)
  br label %each
each:
  %i = phi i64 [ 0, %0 ], [ %i.next, %one ]
  %done = icmp eq i64 %i, %many
  br i1 %done, label %out, label %one
one:
  %at = getelementptr {i64, [256 x ptr]}, ptr %u, i64 0, i32 1, i64 %i
  %k = load ptr, ptr %at
  %k.at = getelementptr %wyve.kind, ptr %k, i64 0, i32 1
  %k.piece = getelementptr %wyve.kind, ptr %k, i64 0, i32 4
  %far = load ptr, ptr %k.at
  %piece = load ptr, ptr %k.piece
  %far.n = ptrtoint ptr %far to i64
  %piece.n = ptrtoint ptr %piece to i64
  %y = call i64 @Wyve$Heap_note_(i64 %far.n)
  %z = call i64 @Wyve$Heap_note_(i64 %piece.n)
  %i.next = add i64 %i, 1
  br label %each
out:
  ret i64 %mark
}

; What the objects from `%from` to `%to` have elsewhere. `%what` is as at the start of a piece: how many strong properties, and 65536 for each string.
define linkonce_odr void @wyve_heap_texts(ptr %from, ptr %to, i64 %size, i64 %what) nounwind noinline {
  %strong = and i64 %what, 65535
  %many = lshr i64 %what, 16
  %is.list = icmp uge i64 %many, 65534
  br label %each
each:
  %o = phi ptr [ %from, %0 ], [ %o.next, %next ]
  %done = icmp uge ptr %o, %to
  br i1 %done, label %out, label %one
one:
  %first = getelementptr i8, ptr %o, i64 8
  br i1 %is.list, label %list, label %texts
list:
  call void @wyve_heap_list_gone(ptr %first, i64 %many)
  br label %next
texts:
  %first.text = getelementptr i64, ptr %first, i64 %strong
  br label %text
text:
  %t = phi i64 [ 0, %texts ], [ %t.next, %free ]
  %all = icmp uge i64 %t, %many
  br i1 %all, label %next, label %free
free:
  %two = shl i64 %t, 1
  %at = getelementptr i64, ptr %first.text, i64 %two
  %bytes = load ptr, ptr %at
  call void @free(ptr %bytes)
  %t.next = add i64 %t, 1
  br label %text
next:
  %o.next = getelementptr i8, ptr %o, i64 %size
  br label %each
out:
  ret void
}

define linkonce_odr void @Wyve$Heap_leave_(i64 %mark) nounwind {
  %h = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap)
  %u = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_used)
  %all = load ptr, ptr %h
  %noted = getelementptr i64, ptr %all, i64 %mark
  %had = load i64, ptr %noted
  %many = load i64, ptr %u
  %p.many = getelementptr %wyve.heap, ptr %h, i64 0, i32 1
  store i64 %mark, ptr %p.many
  br label %each
each:
  %i = phi i64 [ 0, %0 ], [ %i.next, %next ]
  %done = icmp eq i64 %i, %many
  br i1 %done, label %out, label %one
one:
  %at = getelementptr {i64, [256 x ptr]}, ptr %u, i64 0, i32 1, i64 %i
  %k = load ptr, ptr %at
  %k.at = getelementptr %wyve.kind, ptr %k, i64 0, i32 1
  %k.end = getelementptr %wyve.kind, ptr %k, i64 0, i32 2
  %k.piece = getelementptr %wyve.kind, ptr %k, i64 0, i32 4
  %k.more = getelementptr %wyve.kind, ptr %k, i64 0, i32 5
  %there = icmp ult i64 %i, %had
  br i1 %there, label %known, label %back
known:
  %two = shl i64 %i, 1
  %one.at = add i64 %two, 1
  %two.at = add i64 %two, 2
  %far.at = getelementptr i64, ptr %noted, i64 %one.at
  %piece.at = getelementptr i64, ptr %noted, i64 %two.at
  %far.n = load i64, ptr %far.at
  %piece.n = load i64, ptr %piece.at
  %far = inttoptr i64 %far.n to ptr
  %piece = inttoptr i64 %piece.n to ptr
  br label %back
back:
  ; the piece that it was in then. One that had none yet keeps its first, which has none before it
  %to = phi ptr [ null, %one ], [ %piece, %known ]
  %until = phi ptr [ null, %one ], [ %far, %known ]
  %now = load ptr, ptr %k.piece
  %now.far = load ptr, ptr %k.at
  %key.at = getelementptr %wyve.kind, ptr %k, i64 0, i32 3
  %key = load i64, ptr %key.at
  %size = lshr i64 %key, 32
  %what = and i64 %key, 4294967295
  %has = icmp uge i64 %what, 65536
  br label %look
look:
  %p = phi ptr [ %now, %back ], [ %before, %through ]
  ; of the one in use not all was taken, and of the others all
  %until.here = phi ptr [ %now.far, %back ], [ %before.end, %through ]
  %is = icmp eq ptr %p, %to
  %p.first = getelementptr i8, ptr %p, i64 64
  %start = select i1 %is, ptr %until, ptr %p.first
  br i1 %has, label %tidy, label %tidied
tidy:
  call void @wyve_heap_texts(ptr %start, ptr %until.here, i64 %size, i64 %what)
  br label %tidied
tidied:
  br i1 %is, label %here, label %see
see:
  %before.at = getelementptr %wyve.piece, ptr %p, i64 0, i32 5
  %before = load ptr, ptr %before.at
  %last = icmp eq ptr %before, null
  br i1 %last, label %first, label %through
through:
  %before.end.at = getelementptr %wyve.piece, ptr %before, i64 0, i32 6
  %before.end = load ptr, ptr %before.end.at
  ; empty again, and for who needs the next
  %used = getelementptr %wyve.piece, ptr %p, i64 0, i32 3
  store i64 0, ptr %used
  %others = load ptr, ptr %k.more
  store ptr %others, ptr %before.at
  store ptr %p, ptr %k.more
  br label %look
first:
  %first.at = getelementptr i8, ptr %p, i64 64
  br label %here
here:
  %from = phi ptr [ %until, %tidied ], [ %first.at, %first ]
  store ptr %p, ptr %k.piece
  store ptr %from, ptr %k.at
  %end.at = getelementptr %wyve.piece, ptr %p, i64 0, i32 6
  %end = load ptr, ptr %end.at
  store ptr %end, ptr %k.end
  br label %next
next:
  %i.next = add i64 %i, 1
  br label %each
out:
  ret void
}
