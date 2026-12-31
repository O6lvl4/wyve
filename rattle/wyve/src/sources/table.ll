; The sums of `n` rows of `w` numbers, each row `step` after the one before: 0, and they are stored, if each number fits in 16 bits. 1: not all
; do, and what is stored says nothing. 2: what is stored and what is read overlap. `w` is from 8 to 2^15.
; `sqxtn` puts two vectors into one, and sets a mark in the processor if a number does not fit. To read the mark takes as long as 100 numbers,
; so it is read once for all rows. The first numbers are asked before, as it is likely that others are like them.
; Something else may have left the mark before: then this was for nothing once, and the mark is taken away.
define internal i64 @wyve_packed_table(ptr %o, ptr %x, i32 %w32, i32 %step32, i64 %n) nounwind noinline {
start:
  %w = zext i32 %w32 to i64
  %step = zext i32 %step32 to i64
  %some = icmp ne i64 %n, 0
  br i1 %some, label %where, label %none
none:
  ret i64 0
where:
  %rows.less = sub i64 %n, 1
  %last.row = mul i64 %rows.less, %step
  %all = add i64 %last.row, %w
  %x.end = getelementptr inbounds i32, ptr %x, i64 %all
  %o.end = getelementptr inbounds i32, ptr %o, i64 %n
  %before = icmp ule ptr %o.end, %x
  %after = icmp ule ptr %x.end, %o
  %apart = or i1 %before, %after
  br i1 %apart, label %look, label %beside
beside:
  ret i64 2
look:
  %f = load <8 x i32>, ptr %x, align 4
  %f.up = add <8 x i32> %f, <i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768>
  %f.most = call i32 @llvm.vector.reduce.umax.v8i32(<8 x i32> %f.up)
  %f.small = icmp ult i32 %f.most, 65536
  br i1 %f.small, label %ready, label %large
large:
  ret i64 1
ready:
  %blocks = and i64 %w, -32
  %eights = and i64 %w, -8
  %left = and i64 %w, 7
  %left.32 = trunc i64 %left to i32
  %from = sub i32 8, %left.32
  %from.0 = insertelement <4 x i32> poison, i32 %from, i64 0
  %from.v = shufflevector <4 x i32> %from.0, <4 x i32> poison, <4 x i32> zeroinitializer
  %is.l = icmp uge <4 x i32> <i32 0, i32 1, i32 2, i32 3>, %from.v
  %is.h = icmp uge <4 x i32> <i32 4, i32 5, i32 6, i32 7>, %from.v
  %mask.l = sext <4 x i1> %is.l to <4 x i32>
  %mask.h = sext <4 x i1> %is.h to <4 x i32>
  %rest.at = sub i64 %w, 8
  %has.blocks = icmp ne i64 %blocks, 0
  %has.eights = icmp ne i64 %blocks, %eights
  br label %row
row:
  %r = phi i64 [ 0, %ready ], [ %r.next, %done ]
  %q = phi ptr [ %x, %ready ], [ %q.next, %done ]
  br i1 %has.blocks, label %block, label %joined
block:
  %i = phi i64 [ 0, %row ], [ %i.next, %block ]
  %a0 = phi <4 x i32> [ zeroinitializer, %row ], [ %a0.next, %block ]
  %a1 = phi <4 x i32> [ zeroinitializer, %row ], [ %a1.next, %block ]
  %a2 = phi <4 x i32> [ zeroinitializer, %row ], [ %a2.next, %block ]
  %a3 = phi <4 x i32> [ zeroinitializer, %row ], [ %a3.next, %block ]
  %l0.at = add nuw i64 %i, 0
  %h0.at = add nuw i64 %i, 4
  %l0.p = getelementptr inbounds i32, ptr %q, i64 %l0.at
  %l0.v = load <4 x i32>, ptr %l0.p, align 4
  %l0.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %l0.v)
  %h0.p = getelementptr inbounds i32, ptr %q, i64 %h0.at
  %h0.v = load <4 x i32>, ptr %h0.p, align 4
  %h0.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %h0.v)
  %s0 = shufflevector <4 x i16> %l0.n, <4 x i16> %h0.n, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %p0 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s0)
  %a0.next = add <4 x i32> %a0, %p0
  %l1.at = add nuw i64 %i, 8
  %h1.at = add nuw i64 %i, 12
  %l1.p = getelementptr inbounds i32, ptr %q, i64 %l1.at
  %l1.v = load <4 x i32>, ptr %l1.p, align 4
  %l1.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %l1.v)
  %h1.p = getelementptr inbounds i32, ptr %q, i64 %h1.at
  %h1.v = load <4 x i32>, ptr %h1.p, align 4
  %h1.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %h1.v)
  %s1 = shufflevector <4 x i16> %l1.n, <4 x i16> %h1.n, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %p1 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s1)
  %a1.next = add <4 x i32> %a1, %p1
  %l2.at = add nuw i64 %i, 16
  %h2.at = add nuw i64 %i, 20
  %l2.p = getelementptr inbounds i32, ptr %q, i64 %l2.at
  %l2.v = load <4 x i32>, ptr %l2.p, align 4
  %l2.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %l2.v)
  %h2.p = getelementptr inbounds i32, ptr %q, i64 %h2.at
  %h2.v = load <4 x i32>, ptr %h2.p, align 4
  %h2.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %h2.v)
  %s2 = shufflevector <4 x i16> %l2.n, <4 x i16> %h2.n, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %p2 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s2)
  %a2.next = add <4 x i32> %a2, %p2
  %l3.at = add nuw i64 %i, 24
  %h3.at = add nuw i64 %i, 28
  %l3.p = getelementptr inbounds i32, ptr %q, i64 %l3.at
  %l3.v = load <4 x i32>, ptr %l3.p, align 4
  %l3.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %l3.v)
  %h3.p = getelementptr inbounds i32, ptr %q, i64 %h3.at
  %h3.v = load <4 x i32>, ptr %h3.p, align 4
  %h3.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %h3.v)
  %s3 = shufflevector <4 x i16> %l3.n, <4 x i16> %h3.n, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %p3 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s3)
  %a3.next = add <4 x i32> %a3, %p3
  %i.next = add nuw i64 %i, 32
  %more = icmp ult i64 %i.next, %blocks
  br i1 %more, label %block, label %blocked
blocked:
  %b0 = add <4 x i32> %a0.next, %a1.next
  %b1 = add <4 x i32> %a2.next, %a3.next
  %b = add <4 x i32> %b0, %b1
  br label %joined
joined:
  %c = phi <4 x i32> [ zeroinitializer, %row ], [ %b, %blocked ]
  br i1 %has.eights, label %eight, label %rest
eight:
  %j = phi i64 [ %blocks, %joined ], [ %j.next, %eight ]
  %e = phi <4 x i32> [ %c, %joined ], [ %a4.next, %eight ]
  %l4.at = add nuw i64 %j, 0
  %h4.at = add nuw i64 %j, 4
  %l4.p = getelementptr inbounds i32, ptr %q, i64 %l4.at
  %l4.v = load <4 x i32>, ptr %l4.p, align 4
  %l4.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %l4.v)
  %h4.p = getelementptr inbounds i32, ptr %q, i64 %h4.at
  %h4.v = load <4 x i32>, ptr %h4.p, align 4
  %h4.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %h4.v)
  %s4 = shufflevector <4 x i16> %l4.n, <4 x i16> %h4.n, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %p4 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s4)
  %a4.next = add <4 x i32> %e, %p4
  %j.next = add nuw i64 %j, 8
  %j.more = icmp ult i64 %j.next, %eights
  br i1 %j.more, label %eight, label %rest
rest:
  ; the last eight, of which those that were there already count as 0
  %d = phi <4 x i32> [ %c, %joined ], [ %a4.next, %eight ]
  %l5.at = add nuw i64 %rest.at, 0
  %l5.p = getelementptr inbounds i32, ptr %q, i64 %l5.at
  %l5.v = load <4 x i32>, ptr %l5.p, align 4
  %l5.m = and <4 x i32> %l5.v, %mask.l
  %l5.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %l5.m)
  %h5.at = add nuw i64 %rest.at, 4
  %h5.p = getelementptr inbounds i32, ptr %q, i64 %h5.at
  %h5.v = load <4 x i32>, ptr %h5.p, align 4
  %h5.m = and <4 x i32> %h5.v, %mask.h
  %h5.n = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %h5.m)
  %s5 = shufflevector <4 x i16> %l5.n, <4 x i16> %h5.n, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %p5 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s5)
  %a5.next = add <4 x i32> %d, %p5
  br label %done
done:
  %sum = call i32 @llvm.vector.reduce.add.v4i32(<4 x i32> %a5.next)
  %o.at = getelementptr inbounds i32, ptr %o, i64 %r
  store i32 %sum, ptr %o.at, align 4
  %r.next = add nuw i64 %r, 1
  %q.next = getelementptr i32, ptr %q, i64 %step
  %again = icmp ult i64 %r.next, %n
  br i1 %again, label %row, label %asked
asked:
  ; it takes the last sum, and all others are stored, so that it comes after all that may set the mark
  %mark = call i64 asm sideeffect "mrs $0, fpsr", "=r,r,~{memory}"(i32 %sum)
  %set = and i64 %mark, 134217728
  %odd = icmp ne i64 %set, 0
  br i1 %odd, label %not, label %fine
not:
  %clean = and i64 %mark, -134217729
  call void asm sideeffect "msr fpsr, $0", "r,~{memory}"(i64 %clean)
  ret i64 1
fine:
  ret i64 0
}
