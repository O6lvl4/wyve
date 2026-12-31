; `tall.ll` for those of the numbers that compare so with `k`. Both are compared once they are narrowed, four at once: with 5 instructions for four
; numbers, where C takes 6 without a check. If `k` does not fit, it says that they are not small.
define internal i64 @wyve_packed_tall_WHERE(ptr nocapture readonly %x, i64 %k, i64 %n) nounwind alwaysinline {
start:
  %k.32 = trunc i64 %k to i32
  %k.64 = sext i32 %k.32 to i64
  %k.fits = icmp eq i64 %k, %k.64
  br i1 %k.fits, label %known, label %unknown
unknown:
  ret i64 -9223372036854775808
known:
  %k.0 = insertelement <4 x i32> poison, i32 %k.32, i64 0
  %k.v = shufflevector <4 x i32> %k.0, <4 x i32> poison, <4 x i32> zeroinitializer
  %many = and i64 %n, -16
  %fours = and i64 %n, -4
  %left = and i64 %n, 3
  %left.32 = trunc i64 %left to i32
  %from = sub i32 4, %left.32
  %from.0 = insertelement <4 x i32> poison, i32 %from, i64 0
  %from.v = shufflevector <4 x i32> %from.0, <4 x i32> poison, <4 x i32> zeroinitializer
  %is.last = icmp uge <4 x i32> <i32 0, i32 1, i32 2, i32 3>, %from.v
  %any = icmp ne i64 %many, 0
  br i1 %any, label %wide, label %joined
wide:
  %i = phi i64 [ 0, %known ], [ %i.next, %wide ]
  %a0 = phi <2 x i64> [ zeroinitializer, %known ], [ %c0, %wide ]
  %a1 = phi <2 x i64> [ zeroinitializer, %known ], [ %c1, %wide ]
  %a2 = phi <2 x i64> [ zeroinitializer, %known ], [ %c2, %wide ]
  %a3 = phi <2 x i64> [ zeroinitializer, %known ], [ %c3, %wide ]
  %l0.at = add i64 %i, 0
  %h0.at = add i64 %i, 2
  %l0.p = getelementptr inbounds i64, ptr %x, i64 %l0.at
  %l0.v = load <2 x i64>, ptr %l0.p, align 8
  %l0.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %l0.v)
  %h0.p = getelementptr inbounds i64, ptr %x, i64 %h0.at
  %h0.v = load <2 x i64>, ptr %h0.p, align 8
  %h0.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %h0.v)
  %v0 = shufflevector <2 x i32> %l0.n, <2 x i32> %h0.n, <4 x i32> <i32 0, i32 1, i32 2, i32 3>
  %w0 = icmp WHERE <4 x i32> %v0, %k.v
  %t0 = select <4 x i1> %w0, <4 x i32> %v0, <4 x i32> zeroinitializer
  %s0 = call <2 x i64> @llvm.aarch64.neon.saddlp.v2i64.v4i32(<4 x i32> %t0)
  %c0 = add <2 x i64> %a0, %s0
  %l1.at = add i64 %i, 4
  %h1.at = add i64 %i, 6
  %l1.p = getelementptr inbounds i64, ptr %x, i64 %l1.at
  %l1.v = load <2 x i64>, ptr %l1.p, align 8
  %l1.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %l1.v)
  %h1.p = getelementptr inbounds i64, ptr %x, i64 %h1.at
  %h1.v = load <2 x i64>, ptr %h1.p, align 8
  %h1.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %h1.v)
  %v1 = shufflevector <2 x i32> %l1.n, <2 x i32> %h1.n, <4 x i32> <i32 0, i32 1, i32 2, i32 3>
  %w1 = icmp WHERE <4 x i32> %v1, %k.v
  %t1 = select <4 x i1> %w1, <4 x i32> %v1, <4 x i32> zeroinitializer
  %s1 = call <2 x i64> @llvm.aarch64.neon.saddlp.v2i64.v4i32(<4 x i32> %t1)
  %c1 = add <2 x i64> %a1, %s1
  %l2.at = add i64 %i, 8
  %h2.at = add i64 %i, 10
  %l2.p = getelementptr inbounds i64, ptr %x, i64 %l2.at
  %l2.v = load <2 x i64>, ptr %l2.p, align 8
  %l2.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %l2.v)
  %h2.p = getelementptr inbounds i64, ptr %x, i64 %h2.at
  %h2.v = load <2 x i64>, ptr %h2.p, align 8
  %h2.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %h2.v)
  %v2 = shufflevector <2 x i32> %l2.n, <2 x i32> %h2.n, <4 x i32> <i32 0, i32 1, i32 2, i32 3>
  %w2 = icmp WHERE <4 x i32> %v2, %k.v
  %t2 = select <4 x i1> %w2, <4 x i32> %v2, <4 x i32> zeroinitializer
  %s2 = call <2 x i64> @llvm.aarch64.neon.saddlp.v2i64.v4i32(<4 x i32> %t2)
  %c2 = add <2 x i64> %a2, %s2
  %l3.at = add i64 %i, 12
  %h3.at = add i64 %i, 14
  %l3.p = getelementptr inbounds i64, ptr %x, i64 %l3.at
  %l3.v = load <2 x i64>, ptr %l3.p, align 8
  %l3.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %l3.v)
  %h3.p = getelementptr inbounds i64, ptr %x, i64 %h3.at
  %h3.v = load <2 x i64>, ptr %h3.p, align 8
  %h3.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %h3.v)
  %v3 = shufflevector <2 x i32> %l3.n, <2 x i32> %h3.n, <4 x i32> <i32 0, i32 1, i32 2, i32 3>
  %w3 = icmp WHERE <4 x i32> %v3, %k.v
  %t3 = select <4 x i1> %w3, <4 x i32> %v3, <4 x i32> zeroinitializer
  %s3 = call <2 x i64> @llvm.aarch64.neon.saddlp.v2i64.v4i32(<4 x i32> %t3)
  %c3 = add <2 x i64> %a3, %s3
  %i.next = add i64 %i, 16
  %more = icmp ult i64 %i.next, %many
  br i1 %more, label %wide, label %all
all:
  %d0 = add <2 x i64> %c0, %c1
  %d1 = add <2 x i64> %c2, %c3
  %d = add <2 x i64> %d0, %d1
  br label %joined
joined:
  %e = phi <2 x i64> [ zeroinitializer, %known ], [ %d, %all ]
  %has.fours = icmp ne i64 %many, %fours
  br i1 %has.fours, label %four, label %rest
four:
  %j = phi i64 [ %many, %joined ], [ %j.next, %four ]
  %a4 = phi <2 x i64> [ %e, %joined ], [ %c4, %four ]
  %l4.at = add i64 %j, 0
  %h4.at = add i64 %j, 2
  %l4.p = getelementptr inbounds i64, ptr %x, i64 %l4.at
  %l4.v = load <2 x i64>, ptr %l4.p, align 8
  %l4.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %l4.v)
  %h4.p = getelementptr inbounds i64, ptr %x, i64 %h4.at
  %h4.v = load <2 x i64>, ptr %h4.p, align 8
  %h4.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %h4.v)
  %v4 = shufflevector <2 x i32> %l4.n, <2 x i32> %h4.n, <4 x i32> <i32 0, i32 1, i32 2, i32 3>
  %w4 = icmp WHERE <4 x i32> %v4, %k.v
  %t4 = select <4 x i1> %w4, <4 x i32> %v4, <4 x i32> zeroinitializer
  %s4 = call <2 x i64> @llvm.aarch64.neon.saddlp.v2i64.v4i32(<4 x i32> %t4)
  %c4 = add <2 x i64> %a4, %s4
  %j.next = add i64 %j, 4
  %j.more = icmp ult i64 %j.next, %fours
  br i1 %j.more, label %four, label %rest
rest:
  ; the last four, of which those that were there already count as 0
  %f = phi <2 x i64> [ %e, %joined ], [ %c4, %four ]
  %last = sub i64 %n, 4
  %l5.at = add i64 %last, 0
  %h5.at = add i64 %last, 2
  %l5.p = getelementptr inbounds i64, ptr %x, i64 %l5.at
  %l5.v = load <2 x i64>, ptr %l5.p, align 8
  %l5.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %l5.v)
  %h5.p = getelementptr inbounds i64, ptr %x, i64 %h5.at
  %h5.v = load <2 x i64>, ptr %h5.p, align 8
  %h5.n = call <2 x i32> @llvm.aarch64.neon.sqxtn.v2i32(<2 x i64> %h5.v)
  %v5 = shufflevector <2 x i32> %l5.n, <2 x i32> %h5.n, <4 x i32> <i32 0, i32 1, i32 2, i32 3>
  %w5 = icmp WHERE <4 x i32> %v5, %k.v
  %t5 = select <4 x i1> %w5, <4 x i32> %v5, <4 x i32> zeroinitializer
  %u5 = select <4 x i1> %is.last, <4 x i32> %t5, <4 x i32> zeroinitializer
  %s5 = call <2 x i64> @llvm.aarch64.neon.saddlp.v2i64.v4i32(<4 x i32> %u5)
  %c5 = add <2 x i64> %f, %s5
  %sum = call i64 @llvm.vector.reduce.add.v2i64(<2 x i64> %c5)
  %r = add i64 %sum, 4611686018427387904
  ; it takes the sum, so that it comes after all that may set the mark
  %mark = call i64 asm sideeffect "mrs $0, fpsr", "=r,r,~{memory}"(i64 %r)
  %set = and i64 %mark, 134217728
  %odd = icmp ne i64 %set, 0
  br i1 %odd, label %not, label %fine
not:
  %clean = and i64 %mark, -134217729
  call void asm sideeffect "msr fpsr, $0", "r,~{memory}"(i64 %clean)
  ret i64 -9223372036854775808
fine:
  ret i64 %r
}
