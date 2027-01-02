
; Objects of the program: see `heap.rt`.
;
; Each has 8 bytes before its properties: how many strong properties have it, and how often its place was given to
; another. The highest bit of the first says that it was noted, and had somebody when a pool ended. Where there is none it is -1. They are in pieces of 64 KB, each for one size and number of strong properties, which
; stay for that as long as the thread does. So what is weak can always ask the place whether it is still the same.

; One size and number of strong properties: the places that are free in the piece that is in use, the next one that is not used yet
; and the end of those, what this is about, the piece, and the other pieces with free places.
%wyve.kind = type { ptr, ptr, ptr, i64, ptr, ptr }
; The start of a piece: the number of strong properties, and 65536 for each string, which come after those, its kind, the places that became free since it was taken, how many are
; not among those, how many there are, the next piece with free places, and the end. A piece of which all are free starts afresh, so
; that what is made one after the other is side by side again. Last, if the memory of an empty one went back to the system, the turn that
; its places begin with when it is used again: above all that were in it, or what is weak could take a new object for its own.
%wyve.piece = type { i64, ptr, ptr, i64, i64, ptr, ptr, i64 }
; For each thread: where those are noted that nobody had at some time, how many there are, and room for how many. Then the kinds,
; and where the next piece is, and how many there are from there on. Then how many megabytes were asked for, at how many to look for empty
; pieces, and an object that is gone, for what is noted and has no place any more.
; One may be noted twice, or be another by then: whatever has no owner when a pool ends is seen by no variable, or it is held.
%wyve.heap = type { ptr, i64, i64, [256 x %wyve.kind], ptr, i64, i64, i64, i64 }
@wyve_heap = linkonce_odr thread_local global %wyve.heap zeroinitializer
; The kinds that have a piece: how many, and which. Every part of a program notes them, whether there is a pool in that part or not: parts are compiled by
; themselves, and one of them knows nothing of another.
@wyve_heap_used = linkonce_odr thread_local global {i64, [256 x ptr]} zeroinitializer

; Its place among those. Libraries that were compiled apart may meet here, so it goes by what they have in common.
define linkonce_odr ptr @wyve_heap_find(i64 %start, i64 %key) nounwind noinline cold {
  %h = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap)
  br label %look
look:
  %i = phi i64 [ 0, %0 ], [ %i.next, %other ]
  %over = icmp eq i64 %i, 256
  br i1 %over, label %trap, label %one
one:
  %sum = add i64 %start, %i
  %at = and i64 %sum, 255
  %k = getelementptr %wyve.heap, ptr %h, i64 0, i32 3, i64 %at
  %p = getelementptr %wyve.kind, ptr %k, i64 0, i32 3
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

define linkonce_odr void @wyve_heap_piece(ptr %k, i64 %size, i64 %strong) nounwind noinline cold {
  %out = alloca ptr
  %h = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap)
  %k.free = getelementptr %wyve.kind, ptr %k, i64 0, i32 0
  %k.at = getelementptr %wyve.kind, ptr %k, i64 0, i32 1
  %k.end = getelementptr %wyve.kind, ptr %k, i64 0, i32 2
  %k.piece = getelementptr %wyve.kind, ptr %k, i64 0, i32 4
  %k.more = getelementptr %wyve.kind, ptr %k, i64 0, i32 5
  %now = load ptr, ptr %k.piece
  %first = icmp eq ptr %now, null
  br i1 %first, label %use, label %again
use:
  %u = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap_used)
  %u.many = load i64, ptr %u
  %u.at = getelementptr {i64, [256 x ptr]}, ptr %u, i64 0, i32 1, i64 %u.many
  store ptr %k, ptr %u.at
  %u.more = add i64 %u.many, 1
  store i64 %u.more, ptr %u
  br label %new
again:
  %now.free.at = getelementptr %wyve.piece, ptr %now, i64 0, i32 2
  %now.free = load ptr, ptr %now.free.at
  %full = icmp eq ptr %now.free, null
  br i1 %full, label %other, label %take
other:
  %more = load ptr, ptr %k.more
  %no.more = icmp eq ptr %more, null
  br i1 %no.more, label %new, label %next
next:
  %more.next.at = getelementptr %wyve.piece, ptr %more, i64 0, i32 5
  %more.next = load ptr, ptr %more.next.at
  store ptr %more.next, ptr %k.more
  ; behind it, until it has free places again, is the one that was in use before
  store ptr %now, ptr %more.next.at
  br label %take
take:
  %t = phi ptr [ %now, %again ], [ %more, %next ]
  %t.free.at = getelementptr %wyve.piece, ptr %t, i64 0, i32 2
  %t.free = load ptr, ptr %t.free.at
  %t.used.at = getelementptr %wyve.piece, ptr %t, i64 0, i32 3
  %t.used = load i64, ptr %t.used.at
  %t.all.at = getelementptr %wyve.piece, ptr %t, i64 0, i32 4
  %t.all = load i64, ptr %t.all.at
  store ptr null, ptr %t.free.at
  store i64 %t.all, ptr %t.used.at
  store ptr %t, ptr %k.piece
  %empty = icmp eq i64 %t.used, 0
  br i1 %empty, label %afresh, label %some
some:
  store ptr %t.free, ptr %k.free
  ret void
afresh:
  call void @wyve_heap_wake(ptr %t, i64 %size)
  %t.first = getelementptr i8, ptr %t, i64 64
  store ptr %t.first, ptr %k.at
  %t.end.at = getelementptr %wyve.piece, ptr %t, i64 0, i32 6
  %t.end = load ptr, ptr %t.end.at
  store ptr %t.end, ptr %k.end
  ret void
new:
  %h.next = getelementptr %wyve.heap, ptr %h, i64 0, i32 4
  %h.left = getelementptr %wyve.heap, ptr %h, i64 0, i32 5
  %left = load i64, ptr %h.left
  %none = icmp eq i64 %left, 0
  br i1 %none, label %get, label %fine
get:
  call void @wyve_heap_rest(ptr %h)
  %bad = call i32 @posix_memalign(ptr %out, i64 65536, i64 1048576)
  %no = icmp ne i32 %bad, 0
  br i1 %no, label %trap, label %got
got:
  %all.new = load ptr, ptr %out
  store ptr %all.new, ptr %h.next
  br label %fine
fine:
  %has = phi i64 [ %left, %new ], [ 16, %got ]
  %p = load ptr, ptr %h.next
  %p.after = getelementptr i8, ptr %p, i64 65536
  store ptr %p.after, ptr %h.next
  %has.now = sub i64 %has, 1
  store i64 %has.now, ptr %h.left
  call void @llvm.memset.p0.i64(ptr align 65536 %p, i8 0, i64 65536, i1 false)
  store i64 %strong, ptr %p
  %p.kind = getelementptr %wyve.piece, ptr %p, i64 0, i32 1
  store ptr %k, ptr %p.kind
  ; the first is where a line of the cache begins, so that one of 32 bytes is never in two
  %many = udiv i64 65472, %size
  %p.used = getelementptr %wyve.piece, ptr %p, i64 0, i32 3
  store i64 %many, ptr %p.used
  %p.all = getelementptr %wyve.piece, ptr %p, i64 0, i32 4
  store i64 %many, ptr %p.all
  %bytes = mul i64 %many, %size
  %o = getelementptr i8, ptr %p, i64 64
  %end = getelementptr i8, ptr %o, i64 %bytes
  %p.end = getelementptr %wyve.piece, ptr %p, i64 0, i32 6
  store ptr %end, ptr %p.end
  %p.before = getelementptr %wyve.piece, ptr %p, i64 0, i32 5
  store ptr %now, ptr %p.before
  store ptr %p, ptr %k.piece
  store ptr %o, ptr %k.at
  store ptr %end, ptr %k.end
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

; back
; Gives the memory of empty pieces back to the system, all but what is beside the head. Their addresses stay, as something weak may ask there:
; it reads 0 then, or what was there, and neither is what it saw. To look costs time, so it is done when there is a quarter more than last time.
define linkonce_odr void @wyve_heap_rest(ptr %h) nounwind noinline cold {
  %p.had = getelementptr %wyve.heap, ptr %h, i64 0, i32 6
  %had = load i64, ptr %p.had
  %has = add i64 %had, 1
  store i64 %has, ptr %p.had
  %p.next = getelementptr %wyve.heap, ptr %h, i64 0, i32 7
  %next = load i64, ptr %p.next
  %least = call i64 @llvm.umax.i64(i64 %next, i64 32)
  %early = icmp ult i64 %has, %least
  br i1 %early, label %out, label %begin
begin:
  %part = lshr i64 %has, 2
  %then = add i64 %has, %part
  store i64 %then, ptr %p.next
  %gone = getelementptr %wyve.heap, ptr %h, i64 0, i32 8
  store i64 -1, ptr %gone
  %a.gone = ptrtoint ptr %gone to i64
  %all = load ptr, ptr %h
  %p.many = getelementptr %wyve.heap, ptr %h, i64 0, i32 1
  %many = load i64, ptr %p.many
  br label %note
note:
  ; what is noted and gone would read 0 there, which is one that nobody has
  %n = phi i64 [ 0, %begin ], [ %n.next, %note.next ]
  %n.done = icmp uge i64 %n, %many
  br i1 %n.done, label %kind, label %note.one
note.one:
  %n.at = getelementptr i64, ptr %all, i64 %n
  %noted = load i64, ptr %n.at
  %noted.o = inttoptr i64 %noted to ptr
  %noted.count = load i32, ptr %noted.o
  %is.gone = icmp eq i32 %noted.count, -1
  br i1 %is.gone, label %note.gone, label %note.next
note.gone:
  store i64 %a.gone, ptr %n.at
  br label %note.next
note.next:
  %n.next = add i64 %n, 1
  br label %note
kind:
  %i = phi i64 [ 0, %note ], [ %i.next, %kind.next ]
  %i.done = icmp uge i64 %i, 256
  br i1 %i.done, label %out, label %kind.one
kind.one:
  %k.key = getelementptr %wyve.heap, ptr %h, i64 0, i32 3, i64 %i, i32 3
  %key = load i64, ptr %k.key
  %size = lshr i64 %key, 32
  %k.more = getelementptr %wyve.heap, ptr %h, i64 0, i32 3, i64 %i, i32 5
  %first = load ptr, ptr %k.more
  br label %piece
piece:
  %p = phi ptr [ %first, %kind.one ], [ %p.after, %piece.next ]
  %none = icmp eq ptr %p, null
  br i1 %none, label %kind.next, label %piece.one
piece.one:
  %p.used = getelementptr %wyve.piece, ptr %p, i64 0, i32 3
  %used = load i64, ptr %p.used
  %p.turn = getelementptr %wyve.piece, ptr %p, i64 0, i32 7
  %is.back = load i64, ptr %p.turn
  %both = or i64 %used, %is.back
  %is.empty = icmp eq i64 %both, 0
  br i1 %is.empty, label %empty, label %piece.next
empty:
  %p.end = getelementptr %wyve.piece, ptr %p, i64 0, i32 6
  %end = load ptr, ptr %p.end
  %o.first = getelementptr i8, ptr %p, i64 64
  br label %place
place:
  %o = phi ptr [ %o.first, %empty ], [ %o.next, %place ]
  %most = phi i32 [ 0, %empty ], [ %most.now, %place ]
  %o.turn = getelementptr i8, ptr %o, i64 4
  %turn = load i32, ptr %o.turn
  %most.now = call i32 @llvm.umax.i32(i32 %most, i32 %turn)
  %o.next = getelementptr i8, ptr %o, i64 %size
  %last = icmp uge ptr %o.next, %end
  br i1 %last, label %give, label %place
give:
  %most.wide = zext i32 %most.now to i64
  %above = add i64 %most.wide, 1
  store i64 %above, ptr %p.turn
  %rest = getelementptr i8, ptr %p, i64 16384
  %said = call i32 @madvise(ptr %rest, i64 49152, i32 GIVEBACK)
  br label %piece.next
piece.next:
  %p.next.at = getelementptr %wyve.piece, ptr %p, i64 0, i32 5
  %p.after = load ptr, ptr %p.next.at
  br label %piece
kind.next:
  %i.next = add i64 %i, 1
  br label %kind
out:
  ret void
}

; An empty piece is used again
define linkonce_odr void @wyve_heap_wake(ptr %p, i64 %size) nounwind noinline cold {
  %p.turn = getelementptr %wyve.piece, ptr %p, i64 0, i32 7
  %from = load i64, ptr %p.turn
  %is.there = icmp eq i64 %from, 0
  br i1 %is.there, label %out, label %begin
begin:
  store i64 0, ptr %p.turn
  %back = getelementptr i8, ptr %p, i64 16384
  %said = call i32 @madvise(ptr %back, i64 49152, i32 TAKEBACK)
  %p.end = getelementptr %wyve.piece, ptr %p, i64 0, i32 6
  %end = load ptr, ptr %p.end
  %o.first = getelementptr i8, ptr %p, i64 64
  %high = shl i64 %from, 32
  %head = or i64 %high, 4294967295
  br label %place
place:
  %o = phi ptr [ %o.first, %begin ], [ %o.next, %place ]
  store i64 %head, ptr %o
  %o.next = getelementptr i8, ptr %o, i64 %size
  %last = icmp uge ptr %o.next, %end
  br i1 %last, label %out, label %place
out:
  ret void
}
; so far

; the size is 8 or more, so a key is never 0
define linkonce_odr i64 @Wyve$Heap_make_size_strong_(i64 %start, i64 %size, i64 %strong) nounwind alwaysinline {
  %high = shl i64 %size, 32
  %key = or i64 %high, %strong
  %h = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap)
  %k0 = getelementptr %wyve.heap, ptr %h, i64 0, i32 3, i64 %start
  %k0.key = getelementptr %wyve.kind, ptr %k0, i64 0, i32 3
  %has = load i64, ptr %k0.key
  %same = icmp eq i64 %has, %key
  br i1 %same, label %known, label %find
find:
  %k1 = call ptr @wyve_heap_find(i64 %start, i64 %key)
  br label %known
known:
  %k = phi ptr [ %k0, %0 ], [ %k1, %find ]
  br label %look
look:
  %free = load ptr, ptr %k
  %none = icmp eq ptr %free, null
  br i1 %none, label %new, label %again
again:
  %f.at = getelementptr i8, ptr %free, i64 8
  %f.next = load ptr, ptr %f.at
  store ptr %f.next, ptr %k
  br label %here
new:
  %k.at = getelementptr %wyve.kind, ptr %k, i64 0, i32 1
  %at = load ptr, ptr %k.at
  %k.end = getelementptr %wyve.kind, ptr %k, i64 0, i32 2
  %end = load ptr, ptr %k.end
  %full = icmp eq ptr %at, %end
  br i1 %full, label %piece, label %next
next:
  %after = getelementptr i8, ptr %at, i64 %size
  store ptr %after, ptr %k.at
  br label %here
here:
  %o = phi ptr [ %free, %again ], [ %at, %next ]
  store i32 0, ptr %o
  %body = getelementptr i8, ptr %o, i64 8
  %rest = sub i64 %size, 8
  call void @wyve_heap_clear(ptr %body, i64 %rest)
  %a = ptrtoint ptr %o to i64
  ret i64 %a
piece:
  call void @wyve_heap_piece(ptr %k, i64 %size, i64 %strong)
  br label %look
}

define linkonce_odr void @wyve_heap_more() nounwind noinline cold {
  %h = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap)
  %p.room = getelementptr %wyve.heap, ptr %h, i64 0, i32 2
  %room = load i64, ptr %p.room
  %twice = shl i64 %room, 1
  %more = call i64 @llvm.umax.i64(i64 %twice, i64 512)
  %bytes = shl i64 %more, 3
  %old = load ptr, ptr %h
  %p = call ptr @realloc(ptr %old, i64 %bytes)
  %no = icmp eq ptr %p, null
  br i1 %no, label %trap, label %fine
fine:
  store ptr %p, ptr %h
  store i64 %more, ptr %p.room
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i64 @Wyve$Heap_note_(i64 %object) nounwind alwaysinline {
  %h = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap)
  %p.many = getelementptr %wyve.heap, ptr %h, i64 0, i32 1
  %many = load i64, ptr %p.many
  %p.room = getelementptr %wyve.heap, ptr %h, i64 0, i32 2
  %room = load i64, ptr %p.room
  %full = icmp eq i64 %many, %room
  br i1 %full, label %more, label %put
more:
  call void @wyve_heap_more()
  br label %put
put:
  %all = load ptr, ptr %h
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
  %over = icmp eq i32 %low, 2147483647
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
  %low = and i32 %now, 2147483647
  %last = icmp eq i32 %low, 0
  br i1 %last, label %note, label %done
note:
  store i32 0, ptr %o
  %x = call i64 @Wyve$Heap_note_(i64 %object)
  br label %done
done:
  ret void
}

; After `hold`: what nobody has is noted somewhere, unless that was when a pool ended meanwhile.
define linkonce_odr void @Wyve$Heap_release_(i64 %object) nounwind alwaysinline {
  %none = icmp eq i64 %object, 0
  br i1 %none, label %done, label %some
some:
  %o = inttoptr i64 %object to ptr
  %count = load i32, ptr %o
  %now = sub i32 %count, 1
  store i32 %now, ptr %o
  %last = icmp eq i32 %now, -2147483648
  br i1 %last, label %note, label %done
note:
  store i32 0, ptr %o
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
  ; never 0, as that is what memory reads that went back to the system
  %turn.was = load i32, ptr %o.turn
  %turn = call i32 @llvm.umax.i32(i32 %turn.was, i32 1)
  store i32 %turn, ptr %o.turn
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
  %h = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap)
  %p.many = getelementptr %wyve.heap, ptr %h, i64 0, i32 1
  %many = load i64, ptr %p.many
  ret i64 %many
}

; An array of objects: the address of the elements, how many there are, and room for how many. See `lists.rt`. What says that it is one
; is that it has 65535 strings. The top 8 bits of an element are the number of its type.
; With 65534 it is one of strings, or of structs with some: after the room come how many words an element has, and a bit for each of those
; where a string begins.
define linkonce_odr void @wyve_heap_list_gone(ptr %list, i64 %what) nounwind noinline {
  %all = load ptr, ptr %list
  %p.many = getelementptr i64, ptr %list, i64 1
  %many = load i64, ptr %p.many
  %has.objects = icmp eq i64 %what, 65535
  br i1 %has.objects, label %look, label %texts
texts:
  %p.words = getelementptr i64, ptr %list, i64 3
  %words = load i64, ptr %p.words
  %p.bits = getelementptr i64, ptr %list, i64 4
  %bits = load i64, ptr %p.bits
  %count = mul i64 %many, %words
  br label %word
word:
  %w = phi i64 [ 0, %texts ], [ %w.next, %word.next ]
  %w.done = icmp uge i64 %w, %count
  br i1 %w.done, label %out, label %word.one
word.one:
  %in = urem i64 %w, %words
  %bit = lshr i64 %bits, %in
  %is.text = trunc i64 %bit to i1
  br i1 %is.text, label %word.free, label %word.next
word.free:
  ; a word is 8 bytes, also where an address has 4
  %w.at = getelementptr i64, ptr %all, i64 %w
  %w.bytes = load ptr, ptr %w.at
  call void @free(ptr %w.bytes)
  br label %word.next
word.next:
  %w.next = add i64 %w, 1
  br label %word
look:
  %i = phi i64 [ 0, %0 ], [ %i.next, %one ]
  %done = icmp uge i64 %i, %many
  br i1 %done, label %out, label %one
one:
  %p = getelementptr i64, ptr %all, i64 %i
  %e = load i64, ptr %p
  %object = and i64 %e, 72057594037927935
  call void @Wyve$Heap_lose_(i64 %object)
  %i.next = add i64 %i, 1
  br label %look
out:
  call void @free(ptr %all)
  ret void
}

define linkonce_odr void @Wyve$Heap_grow_size_(i64 %object, i64 %size) nounwind noinline cold {
  %o = inttoptr i64 %object to ptr
  %p.all = getelementptr i64, ptr %o, i64 1
  %p.room = getelementptr i64, ptr %o, i64 3
  %all = load ptr, ptr %p.all
  %room = load i64, ptr %p.room
  %twice = shl i64 %room, 1
  ; 32 bytes at first, or four: short lists of small numbers would be moved again and again
  %fit = udiv i64 32, %size
  %least = call i64 @llvm.umax.i64(i64 %fit, i64 4)
  %more = call i64 @llvm.umax.i64(i64 %twice, i64 %least)
  %bytes = mul i64 %more, %size
  %new = call ptr @realloc(ptr %all, i64 %bytes)
  %no = icmp eq ptr %new, null
  br i1 %no, label %trap, label %fine
fine:
  ; on Linux there is more to say of a large one
  store ptr %new, ptr %p.all
  store i64 %more, ptr %p.room
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

; What was noted since goes, if nobody has it now, and with it what only that had.
; The same where up to four variables see an object, which stays if nobody else has it. The other way is to `hold` them meanwhile. This
; is quicker on x86, where many additions to one number wait for each other, and slower on Apple's chips.
; What a variable has is noted below the mark, where the next pool in a loop does not look. So where more than 16 such notes are left
; since the mark `turns` from before the loop, it goes on from there. One note is enough for each of them, so at most four stay.
define linkonce_odr void @Wyve$Heap_drain_since_but_and_and_and_(i64 %mark0, i64 %turns, i64 %a, i64 %b, i64 %c, i64 %d) nounwind alwaysinline {
  %h = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap)
  %p.many = getelementptr %wyve.heap, ptr %h, i64 0, i32 1
  br label %next
next:
  %mark = phi i64 [ %mark0, %0 ], [ %mark, %had ], [ %mark, %keep ], [ %mark.next, %keep.one ], [ %mark, %free ], [ %mark, %maybe ], [ %mark, %list ]
  %kept = phi i32 [ 0, %0 ], [ %kept, %had ], [ %kept, %keep ], [ %kept.next, %keep.one ], [ %kept, %free ], [ %kept, %maybe ], [ %kept, %list ]
  %many = load i64, ptr %p.many
  %done = icmp ule i64 %many, %mark
  br i1 %done, label %out, label %one
one:
  %last = sub i64 %many, 1
  store i64 %last, ptr %p.many
  %all = load ptr, ptr %h
  %at = getelementptr i64, ptr %all, i64 %last
  %object = load i64, ptr %at
  %o = inttoptr i64 %object to ptr
  %count = load i32, ptr %o
  %low = and i32 %count, 2147483647
  %has = icmp ne i32 %low, 0
  br i1 %has, label %had, label %look
look:
  %is.a = icmp eq i64 %object, %a
  %is.b = icmp eq i64 %object, %b
  %is.c = icmp eq i64 %object, %c
  %is.d = icmp eq i64 %object, %d
  %ab = or i1 %is.a, %is.b
  %cd = or i1 %is.c, %is.d
  %is.seen = or i1 %ab, %cd
  br i1 %is.seen, label %keep, label %gone
keep:
  %bit.cd = select i1 %is.c, i32 4, i32 8
  %bit.bcd = select i1 %is.b, i32 2, i32 %bit.cd
  %bit = select i1 %is.a, i32 1, i32 %bit.bcd
  %was = and i32 %kept, %bit
  %again = icmp ne i32 %was, 0
  br i1 %again, label %next, label %keep.one
keep.one:
  ; its note goes below what is still to be looked at
  %low.at = getelementptr i64, ptr %all, i64 %mark
  %other = load i64, ptr %low.at
  store i64 %other, ptr %at
  store i64 %object, ptr %low.at
  store i64 %many, ptr %p.many
  %mark.up = add i64 %mark, 1
  %left = sub i64 %mark.up, %turns
  %far = icmp ugt i64 %left, 16
  %mark.next = select i1 %far, i64 %turns, i64 %mark.up
  %kept.more = or i32 %kept, %bit
  %kept.next = select i1 %far, i32 0, i32 %kept.more
  br label %next
had:
  %said = or i32 %count, -2147483648
  store i32 %said, ptr %o
  br label %next
gone:
  %a.piece = and i64 %object, -65536
  %piece = inttoptr i64 %a.piece to ptr
  %what = load i64, ptr %piece
  %strong = and i64 %what, 65535
  %p.kind = getelementptr %wyve.piece, ptr %piece, i64 0, i32 1
  %k = load ptr, ptr %p.kind
  %first = getelementptr i8, ptr %o, i64 8
  br label %each
each:
  %i = phi i64 [ 0, %gone ], [ %i.next, %each.one ]
  %all.done = icmp uge i64 %i, %strong
  br i1 %all.done, label %texts, label %each.one
each.one:
  %p = getelementptr i64, ptr %first, i64 %i
  %child = load i64, ptr %p
  call void @Wyve$Heap_lose_(i64 %child)
  %i.next = add i64 %i, 1
  br label %each
texts:
  %many.texts = lshr i64 %what, 16
  %first.text = getelementptr i64, ptr %first, i64 %strong
  br label %text
text:
  %t = phi i64 [ 0, %texts ], [ %t.next, %text.free ]
  %texts.done = icmp uge i64 %t, %many.texts
  br i1 %texts.done, label %free, label %text.one
text.one:
  %is.list = icmp uge i64 %many.texts, 65534
  br i1 %is.list, label %list.gone, label %text.free
list.gone:
  call void @wyve_heap_list_gone(ptr %first, i64 %many.texts)
  br label %free
text.free:
  %t.two = shl i64 %t, 1
  %t.at = getelementptr i64, ptr %first.text, i64 %t.two
  %t.bytes = load ptr, ptr %t.at
  call void @free(ptr %t.bytes)
  %t.next = add i64 %t, 1
  br label %text
free:
  store i32 -1, ptr %o
  %o.turn = getelementptr i8, ptr %o, i64 4
  %turn = load i32, ptr %o.turn
  %turn.next = add i32 %turn, 1
  store i32 %turn.next, ptr %o.turn
  %p.free = getelementptr %wyve.piece, ptr %piece, i64 0, i32 2
  %others = load ptr, ptr %p.free
  store ptr %others, ptr %first
  store ptr %o, ptr %p.free
  %p.used = getelementptr %wyve.piece, ptr %piece, i64 0, i32 3
  %used = load i64, ptr %p.used
  %used.now = sub i64 %used, 1
  store i64 %used.now, ptr %p.used
  %had.some = icmp ne ptr %others, null
  br i1 %had.some, label %next, label %maybe
maybe:
  ; the first that is free in it. The piece in use is looked at anyway
  %k.piece = getelementptr %wyve.kind, ptr %k, i64 0, i32 4
  %in.use = load ptr, ptr %k.piece
  %is.it = icmp eq ptr %in.use, %piece
  br i1 %is.it, label %next, label %list
list:
  %k.more = getelementptr %wyve.kind, ptr %k, i64 0, i32 5
  %more = load ptr, ptr %k.more
  %p.next = getelementptr %wyve.piece, ptr %piece, i64 0, i32 5
  store ptr %more, ptr %p.next
  store ptr %piece, ptr %k.more
  br label %next
out:
  ret void
}

define linkonce_odr void @Wyve$Heap_drain_(i64 %mark) nounwind alwaysinline {
  %h = call ptr @llvm.threadlocal.address.p0(ptr @wyve_heap)
  %p.many = getelementptr %wyve.heap, ptr %h, i64 0, i32 1
  br label %next
next:
  %many = load i64, ptr %p.many
  %done = icmp ule i64 %many, %mark
  br i1 %done, label %out, label %one
one:
  %last = sub i64 %many, 1
  store i64 %last, ptr %p.many
  %all = load ptr, ptr %h
  %at = getelementptr i64, ptr %all, i64 %last
  %object = load i64, ptr %at
  %o = inttoptr i64 %object to ptr
  %count = load i32, ptr %o
  %low = and i32 %count, 2147483647
  %has = icmp ne i32 %low, 0
  br i1 %has, label %had, label %gone
had:
  %said = or i32 %count, -2147483648
  store i32 %said, ptr %o
  br label %next
gone:
  %a.piece = and i64 %object, -65536
  %piece = inttoptr i64 %a.piece to ptr
  %what = load i64, ptr %piece
  %strong = and i64 %what, 65535
  %p.kind = getelementptr %wyve.piece, ptr %piece, i64 0, i32 1
  %k = load ptr, ptr %p.kind
  %first = getelementptr i8, ptr %o, i64 8
  br label %each
each:
  %i = phi i64 [ 0, %gone ], [ %i.next, %each.one ]
  %all.done = icmp uge i64 %i, %strong
  br i1 %all.done, label %texts, label %each.one
each.one:
  %p = getelementptr i64, ptr %first, i64 %i
  %child = load i64, ptr %p
  call void @Wyve$Heap_lose_(i64 %child)
  %i.next = add i64 %i, 1
  br label %each
texts:
  %many.texts = lshr i64 %what, 16
  %first.text = getelementptr i64, ptr %first, i64 %strong
  br label %text
text:
  %t = phi i64 [ 0, %texts ], [ %t.next, %text.free ]
  %texts.done = icmp uge i64 %t, %many.texts
  br i1 %texts.done, label %free, label %text.one
text.one:
  %is.list = icmp uge i64 %many.texts, 65534
  br i1 %is.list, label %list.gone, label %text.free
list.gone:
  call void @wyve_heap_list_gone(ptr %first, i64 %many.texts)
  br label %free
text.free:
  %t.two = shl i64 %t, 1
  %t.at = getelementptr i64, ptr %first.text, i64 %t.two
  %t.bytes = load ptr, ptr %t.at
  call void @free(ptr %t.bytes)
  %t.next = add i64 %t, 1
  br label %text
free:
  store i32 -1, ptr %o
  %o.turn = getelementptr i8, ptr %o, i64 4
  %turn = load i32, ptr %o.turn
  %turn.next = add i32 %turn, 1
  store i32 %turn.next, ptr %o.turn
  %p.free = getelementptr %wyve.piece, ptr %piece, i64 0, i32 2
  %others = load ptr, ptr %p.free
  store ptr %others, ptr %first
  store ptr %o, ptr %p.free
  %p.used = getelementptr %wyve.piece, ptr %piece, i64 0, i32 3
  %used = load i64, ptr %p.used
  %used.now = sub i64 %used, 1
  store i64 %used.now, ptr %p.used
  %had.some = icmp ne ptr %others, null
  br i1 %had.some, label %next, label %maybe
maybe:
  ; the first that is free in it. The piece in use is looked at anyway
  %k.piece = getelementptr %wyve.kind, ptr %k, i64 0, i32 4
  %in.use = load ptr, ptr %k.piece
  %is.it = icmp eq ptr %in.use, %piece
  br i1 %is.it, label %next, label %list
list:
  %k.more = getelementptr %wyve.kind, ptr %k, i64 0, i32 5
  %more = load ptr, ptr %k.more
  %p.next = getelementptr %wyve.piece, ptr %piece, i64 0, i32 5
  store ptr %more, ptr %p.next
  store ptr %piece, ptr %k.more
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

; A string of an object is its own copy, and goes with it.
define linkonce_odr void @Wyve$Heap_giveAt_offset_string_(i64 %place, i64 %offset, ptr %text.bytes, i64 %text.length) nounwind {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %p.length = getelementptr i8, ptr %p, i64 8
  %old = load ptr, ptr %p
  %empty = icmp eq i64 %text.length, 0
  br i1 %empty, label %put, label %copy
copy:
  %new = call ptr @malloc(i64 %text.length)
  %no = icmp eq ptr %new, null
  br i1 %no, label %trap, label %fill
fill:
  call void @llvm.memcpy.p0.p0.i64(ptr %new, ptr %text.bytes, i64 %text.length, i1 false)
  br label %put
put:
  %now = phi ptr [ null, %fine ], [ %new, %fill ]
  store ptr %now, ptr %p
  store i64 %text.length, ptr %p.length
  call void @free(ptr %old)
  ret void
trap:
  call void @llvm.trap()
  unreachable
}
; The room that a string of an object has if it is a `MutableString`: the next power of two, and 16 at least
define linkonce_odr i64 @wyve_heap_room(i64 %n) nounwind alwaysinline {
  %less = sub i64 %n, 1
  %h1 = lshr i64 %less, 1
  %x1 = or i64 %less, %h1
  %h2 = lshr i64 %x1, 2
  %x2 = or i64 %x1, %h2
  %h4 = lshr i64 %x2, 4
  %x4 = or i64 %x2, %h4
  %h8 = lshr i64 %x4, 8
  %x8 = or i64 %x4, %h8
  %h16 = lshr i64 %x8, 16
  %x16 = or i64 %x8, %h16
  %h32 = lshr i64 %x16, 32
  %x32 = or i64 %x16, %h32
  %room = add i64 %x32, 1
  %small = icmp ult i64 %n, 17
  %r = select i1 %small, i64 16, i64 %room
  %none = icmp eq i64 %n, 0
  %all = select i1 %none, i64 0, i64 %r
  ret i64 %all
}
; As `giveAt:offset:string:`, with that room
define linkonce_odr void @Wyve$Heap_keepAt_offset_string_(i64 %place, i64 %offset, ptr %text.bytes, i64 %text.length) nounwind {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %p.length = getelementptr i8, ptr %p, i64 8
  %old = load ptr, ptr %p
  %empty = icmp eq i64 %text.length, 0
  br i1 %empty, label %put, label %copy
copy:
  %room = call i64 @wyve_heap_room(i64 %text.length)
  %new = call ptr @malloc(i64 %room)
  %no = icmp eq ptr %new, null
  br i1 %no, label %trap, label %fill
fill:
  call void @llvm.memcpy.p0.p0.i64(ptr %new, ptr %text.bytes, i64 %text.length, i1 false)
  br label %put
put:
  %now = phi ptr [ null, %fine ], [ %new, %fill ]
  store ptr %now, ptr %p
  store i64 %text.length, ptr %p.length
  call void @free(ptr %old)
  ret void
trap:
  call void @llvm.trap()
  unreachable
}
; `[o.text appendString:s]`. `s` may be a part of that very string: the old bytes go last, and where there is room the new ones come behind them
define linkonce_odr void @Wyve$Heap_addAt_offset_string_(i64 %place, i64 %offset, ptr %text.bytes, i64 %text.length) nounwind {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %p.length = getelementptr i8, ptr %p, i64 8
  %old = load ptr, ptr %p
  %had = load i64, ptr %p.length
  %empty = icmp eq i64 %text.length, 0
  br i1 %empty, label %done, label %ask
ask:
  %now = add i64 %had, %text.length
  %was.room = call i64 @wyve_heap_room(i64 %had)
  %room = call i64 @wyve_heap_room(i64 %now)
  %fits = icmp eq i64 %was.room, %room
  br i1 %fits, label %behind, label %more
behind:
  %end = getelementptr i8, ptr %old, i64 %had
  call void @llvm.memcpy.p0.p0.i64(ptr %end, ptr %text.bytes, i64 %text.length, i1 false)
  store i64 %now, ptr %p.length
  ret void
more:
  %new = call ptr @malloc(i64 %room)
  %no = icmp eq ptr %new, null
  br i1 %no, label %trap, label %fill
fill:
  call void @llvm.memcpy.p0.p0.i64(ptr %new, ptr %old, i64 %had, i1 false)
  %new.end = getelementptr i8, ptr %new, i64 %had
  call void @llvm.memcpy.p0.p0.i64(ptr %new.end, ptr %text.bytes, i64 %text.length, i1 false)
  store ptr %new, ptr %p
  store i64 %now, ptr %p.length
  call void @free(ptr %old)
  ret void
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i32 @Wyve$Heap_compareAt_offset_string_(i64 %place, i64 %offset, ptr %text.bytes, i64 %text.length) nounwind {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %p.length = getelementptr i8, ptr %p, i64 8
  %bytes = load ptr, ptr %p
  %length = load i64, ptr %p.length
  %both = call i64 @llvm.umin.i64(i64 %length, i64 %text.length)
  %nothing = icmp eq i64 %both, 0
  br i1 %nothing, label %lengths, label %look
look:
  %c = call i32 @memcmp(ptr %bytes, ptr %text.bytes, i64 %both)
  %same = icmp eq i32 %c, 0
  br i1 %same, label %lengths, label %differ
differ:
  %less = icmp slt i32 %c, 0
  %d = select i1 %less, i32 -1, i32 1
  ret i32 %d
lengths:
  %shorter = icmp ult i64 %length, %text.length
  %longer = icmp ugt i64 %length, %text.length
  %up = zext i1 %longer to i32
  %e = select i1 %shorter, i32 -1, i32 %up
  ret i32 %e
trap:
  call void @llvm.trap()
  unreachable
}

; a string where it is, for as long as nothing changes or releases it
define linkonce_odr {ptr, i64} @Wyve$Heap_textAt_offset_(i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %p.length = getelementptr i8, ptr %p, i64 8
  %bytes = load ptr, ptr %p
  %length = load i64, ptr %p.length
  ; an empty one may have no address
  %empty = icmp eq ptr %bytes, null
  %from = select i1 %empty, ptr %p, ptr %bytes
  %s = insertvalue {ptr, i64} undef, ptr %from, 0
  %t = insertvalue {ptr, i64} %s, i64 %length, 1
  ret {ptr, i64} %t
trap:
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i8 @Wyve$Heap_byte_at_offset_(i64 %index, i64 %place, i64 %offset) nounwind alwaysinline {
  %none = icmp eq i64 %place, 0
  br i1 %none, label %trap, label %fine
fine:
  %b = inttoptr i64 %place to ptr
  %p = getelementptr i8, ptr %b, i64 %offset
  %p.length = getelementptr i8, ptr %p, i64 8
  %length = load i64, ptr %p.length
  %in = icmp ult i64 %index, %length
  br i1 %in, label %there, label %trap
there:
  %bytes = load ptr, ptr %p
  %at = getelementptr i8, ptr %bytes, i64 %index
  %v = load i8, ptr %at
  ret i8 %v
trap:
  call void @llvm.trap()
  unreachable
}

; an array of bytes has room for just so many, and at least for one
define linkonce_odr void @Wyve$Heap_fit_bytes_(i64 %object, i64 %bytes) nounwind noinline cold {
  %list = inttoptr i64 %object to ptr
  %p.all = getelementptr i8, ptr %list, i64 8
  %p.room = getelementptr i8, ptr %list, i64 24
  %all = load ptr, ptr %p.all
  %none = icmp eq i64 %bytes, 0
  %more = select i1 %none, i64 1, i64 %bytes
  %new = call ptr @realloc(ptr %all, i64 %more)
  %no = icmp eq ptr %new, null
  br i1 %no, label %trap, label %fine
fine:
  store ptr %new, ptr %p.all
  store i64 %more, ptr %p.room
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

; the bytes of a text go to an address that has room for them
; A new object has only zeroes. `n` is a multiple of 8
define linkonce_odr void @wyve_heap_clear(ptr %p, i64 %n) nounwind alwaysinline {
  call void @llvm.memset.p0.i64(ptr align 8 %p, i8 0, i64 %n, i1 false)
  ret void
}

define linkonce_odr void @Wyve$Heap_copy_to_count_(i64 %from, i64 %to, i64 %n) nounwind alwaysinline {
  %a = inttoptr i64 %from to ptr
  %b = inttoptr i64 %to to ptr
  call void @llvm.memcpy.p0.p0.i64(ptr %b, ptr %a, i64 %n, i1 false)
  ret void
}

define linkonce_odr void @Wyve$Heap_put_at_(ptr %text.bytes, i64 %text.length, i64 %address) nounwind alwaysinline {
  %to = inttoptr i64 %address to ptr
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %text.bytes, i64 %text.length, i1 false)
  ret void
}

define linkonce_odr void @Wyve$Heap_bytesAt_into_count_(i64 %address, ptr %into, i64 %count) nounwind alwaysinline {
  %from = inttoptr i64 %address to ptr
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %count, i1 false)
  ret void
}

; an element that is not there, or an object of another type
define linkonce_odr i64 @Wyve$Heap_stop_(i64 %object) nounwind alwaysinline {
  call void @llvm.trap()
  unreachable
}

define linkonce_odr i64 @Wyve$Heap_there_(i64 %object) nounwind alwaysinline {
  %none = icmp eq i64 %object, 0
  br i1 %none, label %trap, label %fine
fine:
  ret i64 %object
trap:
  call void @llvm.trap()
  unreachable
}
