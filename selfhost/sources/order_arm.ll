; The order of two texts of `n` bytes each, as -1, 0 or 1, for the Arm of a server. Does what `orderBefore:` in `prelude.wyv` says. There it costs more than on
; a Mac to bring a mark from a vector to a plain register, and a wrong guess of a jump costs more than to look at some bytes more. So:
; 8 to 32 bytes are four numbers and up to 64 are eight, and which of them decides is no jump, nor does one ask how long they are within that; the first 16
; of longer ones are looked at the same way; and 64 bytes on vectors give one mark with a bit for each byte that differs, which is brought over once. Long ones that go on being the same are asked 128 at a time.

; the eight bytes at `%at` of both, side by side
define linkonce_odr hidden [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 %at) nounwind alwaysinline {
  %pa = getelementptr i8, ptr %a, i64 %at
  %pb = getelementptr i8, ptr %b, i64 %at
  %x = load i64, ptr %pa, align 1
  %y = load i64, ptr %pb, align 1
  %r.x = insertvalue [2 x i64] undef, i64 %x, 0
  %r = insertvalue [2 x i64] %r.x, i64 %y, 1
  ret [2 x i64] %r
}

; the first of two pairs that differs, and the second if neither does
define linkonce_odr hidden [2 x i64] @wyve_order_pick([2 x i64] %first, [2 x i64] %second) nounwind alwaysinline {
  %x = extractvalue [2 x i64] %first, 0
  %y = extractvalue [2 x i64] %first, 1
  %p = extractvalue [2 x i64] %second, 0
  %q = extractvalue [2 x i64] %second, 1
  %same = icmp eq i64 %x, %y
  %u = select i1 %same, i64 %p, i64 %x
  %v = select i1 %same, i64 %q, i64 %y
  %r.u = insertvalue [2 x i64] undef, i64 %u, 0
  %r = insertvalue [2 x i64] %r.u, i64 %v, 1
  ret [2 x i64] %r
}

; the first byte counts most
define linkonce_odr hidden i32 @wyve_order_of([2 x i64] %pair) nounwind alwaysinline {
  %u = extractvalue [2 x i64] %pair, 0
  %v = extractvalue [2 x i64] %pair, 1
  %u.turned = call i64 @llvm.bswap.i64(i64 %u)
  %v.turned = call i64 @llvm.bswap.i64(i64 %v)
  %r = call i32 @wyve_order_numbers(i64 %u.turned, i64 %v.turned)
  ret i32 %r
}

; which pair of the 32 bytes from `%at` on decides
define linkonce_odr hidden [2 x i64] @wyve_order_four(ptr %a, ptr %b, i64 %at) nounwind alwaysinline {
  %at.8 = add i64 %at, 8
  %at.16 = add i64 %at, 16
  %at.24 = add i64 %at, 24
  %p0 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 %at)
  %p1 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 %at.8)
  %p2 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 %at.16)
  %p3 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 %at.24)
  %h0 = call [2 x i64] @wyve_order_pick([2 x i64] %p0, [2 x i64] %p1)
  %h1 = call [2 x i64] @wyve_order_pick([2 x i64] %p2, [2 x i64] %p3)
  %r = call [2 x i64] @wyve_order_pick([2 x i64] %h0, [2 x i64] %h1)
  ret [2 x i64] %r
}

define linkonce_odr hidden i32 @wyve_order_numbers(i64 %u, i64 %v) nounwind alwaysinline {
  %above = icmp ugt i64 %u, %v
  %below = icmp ult i64 %u, %v
  %one = zext i1 %above to i32
  %other = zext i1 %below to i32
  %r = sub i32 %one, %other
  ret i32 %r
}

; the same in one 16 of them, as bytes of which one bit is set where they differ
define linkonce_odr hidden <16 x i8> @wyve_order_marks(ptr %a, ptr %b, i64 %at) nounwind alwaysinline {
  %pa = getelementptr i8, ptr %a, i64 %at
  %pb = getelementptr i8, ptr %b, i64 %at
  %x = load <16 x i8>, ptr %pa, align 1
  %y = load <16 x i8>, ptr %pb, align 1
  %differ = icmp ne <16 x i8> %x, %y
  %all = sext <16 x i1> %differ to <16 x i8>
  %r = and <16 x i8> %all, <i8 1, i8 2, i8 4, i8 8, i8 16, i8 32, i8 64, i8 -128, i8 1, i8 2, i8 4, i8 8, i8 16, i8 32, i8 64, i8 -128>
  ret <16 x i8> %r
}

; a bit for each byte that differs: of 32 from `%p` on, and then of 32 from `%q` on
define linkonce_odr hidden i64 @wyve_order_bits(ptr %a, ptr %b, i64 %p, i64 %q) nounwind alwaysinline {
.entry:
  %p.16 = add i64 %p, 16
  %q.16 = add i64 %q, 16
  %part.0 = call <16 x i8> @wyve_order_marks(ptr %a, ptr %b, i64 %p)
  %part.1 = call <16 x i8> @wyve_order_marks(ptr %a, ptr %b, i64 %p.16)
  %part.2 = call <16 x i8> @wyve_order_marks(ptr %a, ptr %b, i64 %q)
  %part.3 = call <16 x i8> @wyve_order_marks(ptr %a, ptr %b, i64 %q.16)
  %first = call <16 x i8> @llvm.aarch64.neon.addp.v16i8(<16 x i8> %part.0, <16 x i8> %part.1)
  %second = call <16 x i8> @llvm.aarch64.neon.addp.v16i8(<16 x i8> %part.2, <16 x i8> %part.3)
  %all = call <16 x i8> @llvm.aarch64.neon.addp.v16i8(<16 x i8> %first, <16 x i8> %second)
  %once = call <16 x i8> @llvm.aarch64.neon.addp.v16i8(<16 x i8> %all, <16 x i8> %all)
  %words = bitcast <16 x i8> %once to <2 x i64>
  %r = extractelement <2 x i64> %words, i64 0
  ret i64 %r
}

; the bytes at the first place that differs, which is `%from` and as many more as `%bits` has zeros at its low end
define linkonce_odr hidden i32 @wyve_order_at(ptr %a, ptr %b, i64 %from, i64 %bits) nounwind alwaysinline {
  %k = call i64 @llvm.cttz.i64(i64 %bits, i1 true)
  %at = add i64 %from, %k
  %pa = getelementptr i8, ptr %a, i64 %at
  %pb = getelementptr i8, ptr %b, i64 %at
  %x = load i8, ptr %pa
  %y = load i8, ptr %pb
  %below = icmp ult i8 %x, %y
  %r = select i1 %below, i32 -1, i32 1
  ret i32 %r
}

; is there one that differs in the 64 from here on? As bytes that are not 0
define linkonce_odr hidden <16 x i8> @wyve_order_any(ptr %a, ptr %b, i64 %at) nounwind alwaysinline {
  %pa = getelementptr i8, ptr %a, i64 %at
  %pb = getelementptr i8, ptr %b, i64 %at
  %x = load <64 x i8>, ptr %pa, align 1
  %y = load <64 x i8>, ptr %pb, align 1
  %d = xor <64 x i8> %x, %y
  %d0 = shufflevector <64 x i8> %d, <64 x i8> undef, <32 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19, i32 20, i32 21, i32 22, i32 23, i32 24, i32 25, i32 26, i32 27, i32 28, i32 29, i32 30, i32 31>
  %d1 = shufflevector <64 x i8> %d, <64 x i8> undef, <32 x i32> <i32 32, i32 33, i32 34, i32 35, i32 36, i32 37, i32 38, i32 39, i32 40, i32 41, i32 42, i32 43, i32 44, i32 45, i32 46, i32 47, i32 48, i32 49, i32 50, i32 51, i32 52, i32 53, i32 54, i32 55, i32 56, i32 57, i32 58, i32 59, i32 60, i32 61, i32 62, i32 63>
  %h = or <32 x i8> %d0, %d1
  %h0 = shufflevector <32 x i8> %h, <32 x i8> undef, <16 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15>
  %h1 = shufflevector <32 x i8> %h, <32 x i8> undef, <16 x i32> <i32 16, i32 17, i32 18, i32 19, i32 20, i32 21, i32 22, i32 23, i32 24, i32 25, i32 26, i32 27, i32 28, i32 29, i32 30, i32 31>
  %r = or <16 x i8> %h0, %h1
  ret <16 x i8> %r
}

define linkonce_odr hidden i1 @wyve_order_differ(ptr %a, ptr %b, i64 %at) nounwind alwaysinline {
.entry:
  %next = add i64 %at, 64
  %part.0 = call <16 x i8> @wyve_order_any(ptr %a, ptr %b, i64 %at)
  %part.1 = call <16 x i8> @wyve_order_any(ptr %a, ptr %b, i64 %next)
  %all = or <16 x i8> %part.0, %part.1
  %most = call <16 x i8> @llvm.aarch64.neon.umaxp.v16i8(<16 x i8> %all, <16 x i8> %all)
  %words = bitcast <16 x i8> %most to <2 x i64>
  %w = extractelement <2 x i64> %words, i64 0
  %r = icmp ne i64 %w, 0
  ret i1 %r
}

; one of the 128 from `%at` on differs: which decides?
define linkonce_odr hidden i32 @wyve_order_where(ptr %a, ptr %b, i64 %at) nounwind noinline cold {
  %at.32 = add i64 %at, 32
  %at.64 = add i64 %at, 64
  %at.96 = add i64 %at, 96
  %m = call i64 @wyve_order_bits(ptr %a, ptr %b, i64 %at, i64 %at.32)
  %none = icmp eq i64 %m, 0
  br i1 %none, label %later, label %here
here:
  %r = call i32 @wyve_order_at(ptr %a, ptr %b, i64 %at, i64 %m)
  ret i32 %r
later:
  %k = call i64 @wyve_order_bits(ptr %a, ptr %b, i64 %at.64, i64 %at.96)
  %s = call i32 @wyve_order_at(ptr %a, ptr %b, i64 %at.64, i64 %k)
  ret i32 %s
}

; more than 64, of which the first 16 are the same. Apart, so that the short ones have nothing to save
define linkonce_odr hidden i32 @wyve_order_long(ptr %a, ptr %b, i64 %n) nounwind noinline {
  %n.64 = sub i64 %n, 64
  %n.32 = sub i64 %n, 32
  %n.128 = sub i64 %n, 128
  %ends = icmp ule i64 %n, 80
  br i1 %ends, label %end, label %first
first:
  %m0 = call i64 @wyve_order_bits(ptr %a, ptr %b, i64 16, i64 48)
  %none0 = icmp eq i64 %m0, 0
  br i1 %none0, label %on, label %found0
found0:
  %r0 = call i32 @wyve_order_at(ptr %a, ptr %b, i64 16, i64 %m0)
  ret i32 %r0
on:
  %ends.too = icmp ule i64 %n, 144
  br i1 %ends.too, label %end, label %second
end:
  %m1 = call i64 @wyve_order_bits(ptr %a, ptr %b, i64 %n.64, i64 %n.32)
  %none1 = icmp eq i64 %m1, 0
  br i1 %none1, label %same, label %found1
found1:
  %r1 = call i32 @wyve_order_at(ptr %a, ptr %b, i64 %n.64, i64 %m1)
  ret i32 %r1
second:
  %m2 = call i64 @wyve_order_bits(ptr %a, ptr %b, i64 80, i64 112)
  %none2 = icmp eq i64 %m2, 0
  br i1 %none2, label %line, label %found2
found2:
  %r2 = call i32 @wyve_order_at(ptr %a, ptr %b, i64 80, i64 %m2)
  ret i32 %r2
line:
  ; back to where 32 bytes of `a` begin: up to 31 that are the same once more, but no load of `a` goes over two lines of the cache. That may take a round
  ; more, which is too much for a few hundred bytes
  %place = ptrtoint ptr %a to i64
  %place.16 = add i64 %place, 16
  %over = and i64 %place.16, 31
  %many = icmp uge i64 %n, 512
  %past = select i1 %many, i64 %over, i64 0
  %from = sub i64 144, %past
  br label %loop
loop:
  %i = phi i64 [ %from, %line ], [ %i.next, %next ]
  ; the last 128 are looked at from the end
  %more = icmp ult i64 %i, %n.128
  br i1 %more, label %round, label %last
round:
  %d = call i1 @wyve_order_differ(ptr %a, ptr %b, i64 %i)
  br i1 %d, label %found, label %next
next:
  %i.next = add i64 %i, 128
  br label %loop
last:
  %e = call i1 @wyve_order_differ(ptr %a, ptr %b, i64 %n.128)
  br i1 %e, label %found, label %same
found:
  %at = phi i64 [ %i, %round ], [ %n.128, %last ]
  %r = tail call i32 @wyve_order_where(ptr %a, ptr %b, i64 %at)
  ret i32 %r
same:
  ret i32 0
}

define linkonce_odr hidden i32 @wyve_order(ptr %a, ptr %b, i64 %n) nounwind noinline {
  ; 8 to 32
  %last = sub i64 %n, 8
  %some = icmp ule i64 %last, 24
  br i1 %some, label %four.numbers, label %others
four.numbers:
  ; at 0, at 8, 16 before the end and 8 before the end. Of less than 16 bytes the second is the last, and the third the first again
  %in.16 = icmp ult i64 %last, 8
  %second = select i1 %in.16, i64 %last, i64 8
  %third = call i64 @llvm.usub.sat.i64(i64 %n, i64 16)
  %p0 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 0)
  %p1 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 %second)
  %p2 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 %third)
  %p3 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 %last)
  %h0 = call [2 x i64] @wyve_order_pick([2 x i64] %p0, [2 x i64] %p1)
  %h1 = call [2 x i64] @wyve_order_pick([2 x i64] %p2, [2 x i64] %p3)
  %h = call [2 x i64] @wyve_order_pick([2 x i64] %h0, [2 x i64] %h1)
  %r.some = call i32 @wyve_order_of([2 x i64] %h)
  ret i32 %r.some
others:
  %few = icmp ult i64 %n, 8
  br i1 %few, label %less, label %more
less:
  %four = icmp uge i64 %n, 4
  br i1 %four, label %fours, label %three
fours:
  ; the first four and the last four as one number
  %n.4 = sub i64 %n, 4
  %a.4 = getelementptr i8, ptr %a, i64 %n.4
  %b.4 = getelementptr i8, ptr %b, i64 %n.4
  %x0 = load i32, ptr %a, align 1
  %x1 = load i32, ptr %a.4, align 1
  %y0 = load i32, ptr %b, align 1
  %y1 = load i32, ptr %b.4, align 1
  %x0.w = zext i32 %x0 to i64
  %x1.w = zext i32 %x1 to i64
  %y0.w = zext i32 %y0 to i64
  %y1.w = zext i32 %y1 to i64
  %x1.up = shl i64 %x1.w, 32
  %y1.up = shl i64 %y1.w, 32
  %x = or i64 %x1.up, %x0.w
  %y = or i64 %y1.up, %y0.w
  %x.turned = call i64 @llvm.bswap.i64(i64 %x)
  %y.turned = call i64 @llvm.bswap.i64(i64 %y)
  %r.four = call i32 @wyve_order_numbers(i64 %x.turned, i64 %y.turned)
  ret i32 %r.four
three:
  %none = icmp eq i64 %n, 0
  br i1 %none, label %same, label %bytes
bytes:
  ; the first, the one in the middle and the last, which are all of up to three
  %n.1 = sub i64 %n, 1
  %mid = lshr i64 %n, 1
  %a.m = getelementptr i8, ptr %a, i64 %mid
  %b.m = getelementptr i8, ptr %b, i64 %mid
  %a.1 = getelementptr i8, ptr %a, i64 %n.1
  %b.1 = getelementptr i8, ptr %b, i64 %n.1
  %c0 = load i8, ptr %a
  %c1 = load i8, ptr %a.m
  %c2 = load i8, ptr %a.1
  %d0 = load i8, ptr %b
  %d1 = load i8, ptr %b.m
  %d2 = load i8, ptr %b.1
  %c0.w = zext i8 %c0 to i64
  %c1.w = zext i8 %c1 to i64
  %c2.w = zext i8 %c2 to i64
  %d0.w = zext i8 %d0 to i64
  %d1.w = zext i8 %d1 to i64
  %d2.w = zext i8 %d2 to i64
  %c0.up = shl i64 %c0.w, 16
  %c1.up = shl i64 %c1.w, 8
  %d0.up = shl i64 %d0.w, 16
  %d1.up = shl i64 %d1.w, 8
  %c01 = or i64 %c0.up, %c1.up
  %c = or i64 %c01, %c2.w
  %d01 = or i64 %d0.up, %d1.up
  %d = or i64 %d01, %d2.w
  %r.bytes = call i32 @wyve_order_numbers(i64 %c, i64 %d)
  ret i32 %r.bytes
more:
  %to64 = icmp ule i64 %n, 64
  br i1 %to64, label %eight.numbers, label %long
eight.numbers:
  ; the first 32 and the last 32
  %n.32 = sub i64 %n, 32
  %f0 = call [2 x i64] @wyve_order_four(ptr %a, ptr %b, i64 0)
  %f1 = call [2 x i64] @wyve_order_four(ptr %a, ptr %b, i64 %n.32)
  %f = call [2 x i64] @wyve_order_pick([2 x i64] %f0, [2 x i64] %f1)
  %r.many = call i32 @wyve_order_of([2 x i64] %f)
  ret i32 %r.many
long:
  ; whether the first 16 differ is asked of the numbers as they are: to turn them first would be waited for
  %l0 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 0)
  %l1 = call [2 x i64] @wyve_order_pair(ptr %a, ptr %b, i64 8)
  %l0.a = extractvalue [2 x i64] %l0, 0
  %l0.b = extractvalue [2 x i64] %l0, 1
  %l1.a = extractvalue [2 x i64] %l1, 0
  %l1.b = extractvalue [2 x i64] %l1, 1
  %same0 = icmp eq i64 %l0.a, %l0.b
  %same1 = icmp eq i64 %l1.a, %l1.b
  %first.same = and i1 %same0, %same1
  br i1 %first.same, label %rest, label %decided
decided:
  %l = call [2 x i64] @wyve_order_pick([2 x i64] %l0, [2 x i64] %l1)
  %r.first = call i32 @wyve_order_of([2 x i64] %l)
  ret i32 %r.first
rest:
  %r.long = tail call i32 @wyve_order_long(ptr %a, ptr %b, i64 %n)
  ret i32 %r.long
same:
  ret i32 0
}
