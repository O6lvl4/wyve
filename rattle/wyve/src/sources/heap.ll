
; Objects of the program: see `heap.rt`.
;
; Each has 8 bytes before its properties: how many strong properties have it, with the highest bit set while it is noted, and
; how often its place was given to another. They are in pieces of 64 KB, each for one size and number of strong properties, which
; stay for that as long as the thread does. So what is weak can always ask the place whether it is still the same.

; What is free again, the next new one, the end of those, and which size and how many strong properties it is about
%wyve.kind = type { ptr, ptr, ptr, i64 }
@wyve_heap = linkonce_odr thread_local global [256 x %wyve.kind] zeroinitializer

; Its place among those. Libraries that were compiled apart may meet here, so it goes by what they have in common.
define linkonce_odr ptr @wyve_heap_find(i64 %start, i64 %key) nounwind noinline cold {
  br label %look
look:
  %i = phi i64 [ 0, %0 ], [ %i.next, %other ]
  %over = icmp eq i64 %i, 256
  br i1 %over, label %trap, label %one
one:
  %sum = add i64 %start, %i
  %at = and i64 %sum, 255
  %k = getelementptr [256 x %wyve.kind], ptr @wyve_heap, i64 0, i64 %at
  %p = getelementptr i8, ptr %k, i64 24
  %has = load i64, ptr %p
  %same = icmp eq i64 %has, %key
  br i1 %same, label %found, label %else
else:
  %none = icmp eq i64 %has, 0
  br i1 %none, label %take, label %other
other:
  %i.next = add i64 %i, 1
  br label %look
take:
  store i64 %key, ptr %p
  br label %found
found:
  ret ptr %k
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i64 @wyve_heap_piece(ptr %k, i64 %size, i64 %strong) nounwind noinline cold {
  %out = alloca ptr
  %bad = call i32 @posix_memalign(ptr %out, i64 65536, i64 65536)
  %no = icmp ne i32 %bad, 0
  br i1 %no, label %trap, label %fine
fine:
  %p = load ptr, ptr %out
  call void @llvm.memset.p0.i64(ptr align 65536 %p, i8 0, i64 65536, i1 false)
  store i64 %strong, ptr %p
  %p.kind = getelementptr i8, ptr %p, i64 8
  store ptr %k, ptr %p.kind
  %many = udiv i64 65520, %size
  %all = mul i64 %many, %size
  %o = getelementptr i8, ptr %p, i64 16
  %end = getelementptr i8, ptr %o, i64 %all
  %next = getelementptr i8, ptr %o, i64 %size
  %k.at = getelementptr i8, ptr %k, i64 8
  store ptr %next, ptr %k.at
  %k.end = getelementptr i8, ptr %k, i64 16
  store ptr %end, ptr %k.end
  %r = ptrtoint ptr %o to i64
  ret i64 %r
trap:
  call void @llvm.trap()
  unreachable
}

; the size is 8 or more, so a key is never 0
define linkonce_odr i64 @Wyve$Heap_make_size_strong_(i64 %start, i64 %size, i64 %strong) nounwind alwaysinline {
  %high = shl i64 %size, 32
  %key = or i64 %high, %strong
  %k0 = getelementptr [256 x %wyve.kind], ptr @wyve_heap, i64 0, i64 %start
  %k0.key = getelementptr i8, ptr %k0, i64 24
  %has = load i64, ptr %k0.key
  %same = icmp eq i64 %has, %key
  br i1 %same, label %known, label %find
find:
  %k1 = call ptr @wyve_heap_find(i64 %start, i64 %key)
  br label %known
known:
  %k = phi ptr [ %k0, %0 ], [ %k1, %find ]
  %free = load ptr, ptr %k
  %none = icmp eq ptr %free, null
  br i1 %none, label %new, label %again
again:
  %f.at = getelementptr i8, ptr %free, i64 8
  %f.next = load ptr, ptr %f.at
  store ptr %f.next, ptr %k
  %rest = sub i64 %size, 8
  call void @llvm.memset.p0.i64(ptr align 8 %f.at, i8 0, i64 %rest, i1 false)
  %a = ptrtoint ptr %free to i64
  ret i64 %a
new:
  %k.at = getelementptr i8, ptr %k, i64 8
  %at = load ptr, ptr %k.at
  %k.end = getelementptr i8, ptr %k, i64 16
  %end = load ptr, ptr %k.end
  %full = icmp eq ptr %at, %end
  br i1 %full, label %piece, label %here
here:
  %next = getelementptr i8, ptr %at, i64 %size
  store ptr %next, ptr %k.at
  %b = ptrtoint ptr %at to i64
  ret i64 %b
piece:
  %c = call i64 @wyve_heap_piece(ptr %k, i64 %size, i64 %strong)
  ret i64 %c
}

; those that nobody had when they were last seen, the last one last
%wyve.notes = type { ptr, i64, i64 }
@wyve_heap_notes = linkonce_odr thread_local global %wyve.notes zeroinitializer

define linkonce_odr void @wyve_heap_more() nounwind noinline cold {
  %p.room = getelementptr i8, ptr @wyve_heap_notes, i64 16
  %room = load i64, ptr %p.room
  %twice = shl i64 %room, 1
  %more = call i64 @llvm.umax.i64(i64 %twice, i64 512)
  %bytes = shl i64 %more, 3
  %old = load ptr, ptr @wyve_heap_notes
  %p = call ptr @realloc(ptr %old, i64 %bytes)
  %no = icmp eq ptr %p, null
  br i1 %no, label %trap, label %fine
fine:
  store ptr %p, ptr @wyve_heap_notes
  store i64 %more, ptr %p.room
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

; one that is not noted yet
define linkonce_odr i64 @Wyve$Heap_note_(i64 %object) nounwind alwaysinline {
  %o = inttoptr i64 %object to ptr
  %count = load i32, ptr %o
  %noted = or i32 %count, -2147483648
  store i32 %noted, ptr %o
  %p.many = getelementptr i8, ptr @wyve_heap_notes, i64 8
  %many = load i64, ptr %p.many
  %p.room = getelementptr i8, ptr @wyve_heap_notes, i64 16
  %room = load i64, ptr %p.room
  %full = icmp eq i64 %many, %room
  br i1 %full, label %more, label %put
more:
  call void @wyve_heap_more()
  br label %put
put:
  %all = load ptr, ptr @wyve_heap_notes
  %at = getelementptr i64, ptr %all, i64 %many
  store i64 %object, ptr %at
  %now = add i64 %many, 1
  store i64 %now, ptr %p.many
  ret i64 %object
}

define linkonce_odr void @Wyve$Heap_hold_(i64 %object) nounwind alwaysinline {
  %none = icmp eq i64 %object, 0
  br i1 %none, label %done, label %some
some:
  %o = inttoptr i64 %object to ptr
  %count = load i32, ptr %o
  %now = add i32 %count, 1
  %low = and i32 %now, 2147483647
  %over = icmp eq i32 %low, 0
  br i1 %over, label %trap, label %fine
fine:
  store i32 %now, ptr %o
  br label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_lose_(i64 %object) nounwind alwaysinline {
  %none = icmp eq i64 %object, 0
  br i1 %none, label %done, label %some
some:
  %o = inttoptr i64 %object to ptr
  %count = load i32, ptr %o
  %now = sub i32 %count, 1
  store i32 %now, ptr %o
  ; not if it is noted already
  %last = icmp eq i32 %now, 0
  br i1 %last, label %note, label %done
note:
  %x = call i64 @Wyve$Heap_note_(i64 %object)
  br label %done
done:
  ret void
}

define linkonce_odr void @Wyve$Heap_own_at_offset_(i64 %object, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %old = load i64, ptr %p
  call void @Wyve$Heap_hold_(i64 %object)
  store i64 %object, ptr %p
  call void @Wyve$Heap_lose_(i64 %old)
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_see_at_offset_(i64 %object, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  store i64 %object, ptr %p
  %empty = icmp eq i64 %object, 0
  br i1 %empty, label %done, label %some
some:
  %o = inttoptr i64 %object to ptr
  %o.turn = getelementptr i8, ptr %o, i64 4
  %turn = load i32, ptr %o.turn
  %p.turn = getelementptr i8, ptr %p, i64 8
  store i32 %turn, ptr %p.turn
  br label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i64 @Wyve$Heap_seenAt_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %object = load i64, ptr %p
  %empty = icmp eq i64 %object, 0
  br i1 %empty, label %gone, label %some
some:
  %o = inttoptr i64 %object to ptr
  %o.turn = getelementptr i8, ptr %o, i64 4
  %turn = load i32, ptr %o.turn
  %p.turn = getelementptr i8, ptr %p, i64 8
  %was = load i32, ptr %p.turn
  %same = icmp eq i32 %turn, %was
  br i1 %same, label %there, label %gone
there:
  ret i64 %object
gone:
  ret i64 0
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i64 @Wyve$Heap_mark() nounwind alwaysinline {
  %p.many = getelementptr i8, ptr @wyve_heap_notes, i64 8
  %many = load i64, ptr %p.many
  ret i64 %many
}

; What was noted since goes, if nobody has it now, and with it what only that had.
define linkonce_odr void @Wyve$Heap_drain_(i64 %mark) nounwind noinline {
  %p.many = getelementptr i8, ptr @wyve_heap_notes, i64 8
  br label %next
next:
  %many = load i64, ptr %p.many
  %done = icmp ule i64 %many, %mark
  br i1 %done, label %out, label %one
one:
  %last = sub i64 %many, 1
  store i64 %last, ptr %p.many
  %all = load ptr, ptr @wyve_heap_notes
  %at = getelementptr i64, ptr %all, i64 %last
  %object = load i64, ptr %at
  %o = inttoptr i64 %object to ptr
  %noted = load i32, ptr %o
  %count = and i32 %noted, 2147483647
  store i32 %count, ptr %o
  %has = icmp ne i32 %count, 0
  br i1 %has, label %next, label %gone
gone:
  %a.piece = and i64 %object, -65536
  %piece = inttoptr i64 %a.piece to ptr
  %strong = load i64, ptr %piece
  %p.kind = getelementptr i8, ptr %piece, i64 8
  %k = load ptr, ptr %p.kind
  %first = getelementptr i8, ptr %o, i64 8
  br label %each
each:
  %i = phi i64 [ 0, %gone ], [ %i.next, %each.one ]
  %all.done = icmp uge i64 %i, %strong
  br i1 %all.done, label %free, label %each.one
each.one:
  %p = getelementptr i64, ptr %first, i64 %i
  %child = load i64, ptr %p
  call void @Wyve$Heap_lose_(i64 %child)
  %i.next = add i64 %i, 1
  br label %each
free:
  %o.turn = getelementptr i8, ptr %o, i64 4
  %turn = load i32, ptr %o.turn
  %turn.next = add i32 %turn, 1
  store i32 %turn.next, ptr %o.turn
  %others = load ptr, ptr %k
  store ptr %others, ptr %first
  store ptr %o, ptr %k
  br label %next
out:
  ret void
}

define linkonce_odr i1 @Wyve$Heap_readBool_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %v = load i8, ptr %p, align 1
  %r = trunc i8 %v to i1
  ret i1 %r
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_writeBool_at_offset_(i1 %value, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %w = zext i1 %value to i8
  store i8 %w, ptr %p, align 1
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i8 @Wyve$Heap_readByte_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %v = load i8, ptr %p, align 1
  ret i8 %v
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_writeByte_at_offset_(i8 %value, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  store i8 %value, ptr %p, align 1
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i32 @Wyve$Heap_readInt32_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %v = load i32, ptr %p, align 4
  ret i32 %v
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_writeInt32_at_offset_(i32 %value, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  store i32 %value, ptr %p, align 4
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i32 @Wyve$Heap_readUInt32_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %v = load i32, ptr %p, align 4
  ret i32 %v
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_writeUInt32_at_offset_(i32 %value, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  store i32 %value, ptr %p, align 4
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i64 @Wyve$Heap_readInt64_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %v = load i64, ptr %p, align 8
  ret i64 %v
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_writeInt64_at_offset_(i64 %value, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  store i64 %value, ptr %p, align 8
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i64 @Wyve$Heap_readUInt64_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %v = load i64, ptr %p, align 8
  ret i64 %v
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_writeUInt64_at_offset_(i64 %value, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  store i64 %value, ptr %p, align 8
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr float @Wyve$Heap_readFloat_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %v = load float, ptr %p, align 4
  ret float %v
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_writeFloat_at_offset_(float %value, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  store float %value, ptr %p, align 4
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr double @Wyve$Heap_readDouble_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %v = load double, ptr %p, align 8
  ret double %v
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr void @Wyve$Heap_writeDouble_at_offset_(double %value, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  store double %value, ptr %p, align 8
  ret void
trap:
  call void @llvm.trap()
  unreachable
}
