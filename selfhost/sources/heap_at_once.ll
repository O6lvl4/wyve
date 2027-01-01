; Where no pool has an object in sight from before, nothing is counted. What was made in a pool goes at once at its end: each kind of object goes back to where it was
; when the pool began, which is remembered here. Only what has strings or arrays of its own is looked at one by one, to free those.
;
; This has a list of its own. What `@wyve_heap` has noted are addresses of objects and nothing else, as others read them as such.
;
; How far a kind was used, and in which piece
%wyve.mark = type { ptr, ptr }
; All of them, how many there are, and room for how many
%wyve.marks = type { ptr, i64, i64 }
@wyve_heap_marks = linkonce_odr thread_local global %wyve.marks zeroinitializer

define linkonce_odr i64 @Wyve$Heap_enter() nounwind {
  %u = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_used)
  %many = load i64, ptr %u
  %m = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_marks)
  %m.many.at = getelementptr %wyve.marks, ptr %m, i64 0, i32 1
  %m.room.at = getelementptr %wyve.marks, ptr %m, i64 0, i32 2
  %from = load i64, ptr %m.many.at
  %need = add i64 %from, %many
  %room = load i64, ptr %m.room.at
  %fits = icmp ule i64 %need, %room
  br i1 %fits, label %fine, label %grow
grow:
  call void @wyve_heap_marks_grow(ptr %m, i64 %need)
  br label %fine
fine:
  %all = load ptr, ptr %m
  store i64 %need, ptr %m.many.at
  br label %each
each:
  %i = phi i64 [ 0, %fine ], [ %i.next, %one ]
  %done = icmp eq i64 %i, %many
  br i1 %done, label %out, label %one
one:
  %at = getelementptr {i64, [256 x ptr]}, ptr %u, i64 0, i32 1, i64 %i
  %k = load ptr, ptr %at
  %k.at = getelementptr %wyve.kind, ptr %k, i64 0, i32 1
  %k.piece = getelementptr %wyve.kind, ptr %k, i64 0, i32 4
  %far = load ptr, ptr %k.at
  %piece = load ptr, ptr %k.piece
  %to = add i64 %from, %i
  %far.at = getelementptr %wyve.mark, ptr %all, i64 %to, i32 0
  %piece.at = getelementptr %wyve.mark, ptr %all, i64 %to, i32 1
  store ptr %far, ptr %far.at
  store ptr %piece, ptr %piece.at
  %i.next = add i64 %i, 1
  br label %each
out:
  ; there are at most 256 kinds
  %high = shl i64 %from, 9
  %mark = or i64 %high, %many
  ret i64 %mark
}
define linkonce_odr void @wyve_heap_marks_grow(ptr %m, i64 %need) nounwind noinline cold {
  %all = load ptr, ptr %m
  %room = shl i64 %need, 1
  %bytes = shl i64 %need, 5
  %new = call ptr @realloc(ptr %all, i64 %bytes)
  %no = icmp eq ptr %new, null
  br i1 %no, label %trap, label %fine
fine:
  store ptr %new, ptr %m
  %m.room.at = getelementptr %wyve.marks, ptr %m, i64 0, i32 2
  store i64 %room, ptr %m.room.at
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

; `mark`: 512 times where those of this pool begin, and how many kinds had a piece then
define linkonce_odr void @Wyve$Heap_leave_(i64 %mark) nounwind {
  %u = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_used)
  %many = load i64, ptr %u
  %m = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_marks)
  %all = load ptr, ptr %m
  %from.mark = lshr i64 %mark, 9
  %had = and i64 %mark, 511
  %m.many.at = getelementptr %wyve.marks, ptr %m, i64 0, i32 1
  store i64 %from.mark, ptr %m.many.at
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
  %to.i = add i64 %from.mark, %i
  %far.at = getelementptr %wyve.mark, ptr %all, i64 %to.i, i32 0
  %piece.at = getelementptr %wyve.mark, ptr %all, i64 %to.i, i32 1
  %far = load ptr, ptr %far.at
  %piece = load ptr, ptr %piece.at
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
  ; the objects in an array are not counted, and may have gone just before. So only the place of the elements goes
  %has.objects = icmp eq i64 %many, 65535
  br i1 %has.objects, label %elements, label %words
elements:
  %all.at = load ptr, ptr %first
  call void @free(ptr %all.at)
  br label %next
words:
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
