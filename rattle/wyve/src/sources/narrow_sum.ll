; `wyve_few_sum` for Arm, where `few_sum.ll` is `wyve_few_plain`. With 2^20 for `b`, which is for numbers that may be below 0, and if each
; fits in 16 bits, 32 of them take four instructions less than that. `sqxtn` puts two vectors into one, and sets a mark in the processor
; if a number does not fit. To read the mark takes as long as 100 numbers, so this is
; for long runs. The first 16 are asked at first, as it is likely that others are like them.
; Something else may have left the mark before: then this was for nothing once, and the mark is taken away.
define internal i64 @wyve_few_sum(ptr nocapture readonly %x, i64 %m, i32 %b) nounwind alwaysinline {
start:
  %signs = icmp eq i32 %b, 1048576
  %many = icmp uge i64 %m, 384
  %long = and i1 %signs, %many
  br i1 %long, label %first, label %plain
first:
  %f = load <16 x i32>, ptr %x, align 4
  %f.up = add <16 x i32> %f, <i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768, i32 32768>
  %f.most = call i32 @llvm.vector.reduce.umax.v16i32(<16 x i32> %f.up)
  %f.small = icmp ult i32 %f.most, 65536
  br i1 %f.small, label %try, label %plain
try:
  %t = call i64 @wyve_narrow_rows(ptr %x, i64 %m, i32 %b)
  %fits = icmp ne i64 %t, -1
  br i1 %fits, label %done, label %plain
plain:
  %p = call i64 @wyve_few_plain(ptr %x, i64 %m, i32 %b)
  br label %done
done:
  %r = phi i64 [ %t, %try ], [ %p, %plain ]
  ret i64 %r
}

; -1 if one does not fit. The sum of 1024 such numbers fits 32 bits.
define internal i64 @wyve_narrow_rows(ptr nocapture readonly %x, i64 %m, i32 %b) nounwind noinline {
start:
  %end = and i64 %m, -64
  br label %loop
loop:
  %i = phi i64 [ 0, %start ], [ %next, %loop ]
  %a0 = phi <4 x i32> [ zeroinitializer, %start ], [ %c0, %loop ]
  %a1 = phi <4 x i32> [ zeroinitializer, %start ], [ %c1, %loop ]
  %a2 = phi <4 x i32> [ zeroinitializer, %start ], [ %c2, %loop ]
  %a3 = phi <4 x i32> [ zeroinitializer, %start ], [ %c3, %loop ]
  %a4 = phi <4 x i32> [ zeroinitializer, %start ], [ %c4, %loop ]
  %a5 = phi <4 x i32> [ zeroinitializer, %start ], [ %c5, %loop ]
  %a6 = phi <4 x i32> [ zeroinitializer, %start ], [ %c6, %loop ]
  %a7 = phi <4 x i32> [ zeroinitializer, %start ], [ %c7, %loop ]
  %il0 = add nuw i64 %i, 0
  %pl0 = getelementptr inbounds i32, ptr %x, i64 %il0
  %vl0 = load <4 x i32>, ptr %pl0, align 4
  %nl0 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vl0)
  %ih0 = add nuw i64 %i, 4
  %ph0 = getelementptr inbounds i32, ptr %x, i64 %ih0
  %vh0 = load <4 x i32>, ptr %ph0, align 4
  %nh0 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vh0)
  %s0 = shufflevector <4 x i16> %nl0, <4 x i16> %nh0, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %q0 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s0)
  %c0 = add <4 x i32> %a0, %q0
  %il1 = add nuw i64 %i, 8
  %pl1 = getelementptr inbounds i32, ptr %x, i64 %il1
  %vl1 = load <4 x i32>, ptr %pl1, align 4
  %nl1 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vl1)
  %ih1 = add nuw i64 %i, 12
  %ph1 = getelementptr inbounds i32, ptr %x, i64 %ih1
  %vh1 = load <4 x i32>, ptr %ph1, align 4
  %nh1 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vh1)
  %s1 = shufflevector <4 x i16> %nl1, <4 x i16> %nh1, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %q1 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s1)
  %c1 = add <4 x i32> %a1, %q1
  %il2 = add nuw i64 %i, 16
  %pl2 = getelementptr inbounds i32, ptr %x, i64 %il2
  %vl2 = load <4 x i32>, ptr %pl2, align 4
  %nl2 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vl2)
  %ih2 = add nuw i64 %i, 20
  %ph2 = getelementptr inbounds i32, ptr %x, i64 %ih2
  %vh2 = load <4 x i32>, ptr %ph2, align 4
  %nh2 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vh2)
  %s2 = shufflevector <4 x i16> %nl2, <4 x i16> %nh2, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %q2 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s2)
  %c2 = add <4 x i32> %a2, %q2
  %il3 = add nuw i64 %i, 24
  %pl3 = getelementptr inbounds i32, ptr %x, i64 %il3
  %vl3 = load <4 x i32>, ptr %pl3, align 4
  %nl3 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vl3)
  %ih3 = add nuw i64 %i, 28
  %ph3 = getelementptr inbounds i32, ptr %x, i64 %ih3
  %vh3 = load <4 x i32>, ptr %ph3, align 4
  %nh3 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vh3)
  %s3 = shufflevector <4 x i16> %nl3, <4 x i16> %nh3, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %q3 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s3)
  %c3 = add <4 x i32> %a3, %q3
  %il4 = add nuw i64 %i, 32
  %pl4 = getelementptr inbounds i32, ptr %x, i64 %il4
  %vl4 = load <4 x i32>, ptr %pl4, align 4
  %nl4 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vl4)
  %ih4 = add nuw i64 %i, 36
  %ph4 = getelementptr inbounds i32, ptr %x, i64 %ih4
  %vh4 = load <4 x i32>, ptr %ph4, align 4
  %nh4 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vh4)
  %s4 = shufflevector <4 x i16> %nl4, <4 x i16> %nh4, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %q4 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s4)
  %c4 = add <4 x i32> %a4, %q4
  %il5 = add nuw i64 %i, 40
  %pl5 = getelementptr inbounds i32, ptr %x, i64 %il5
  %vl5 = load <4 x i32>, ptr %pl5, align 4
  %nl5 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vl5)
  %ih5 = add nuw i64 %i, 44
  %ph5 = getelementptr inbounds i32, ptr %x, i64 %ih5
  %vh5 = load <4 x i32>, ptr %ph5, align 4
  %nh5 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vh5)
  %s5 = shufflevector <4 x i16> %nl5, <4 x i16> %nh5, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %q5 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s5)
  %c5 = add <4 x i32> %a5, %q5
  %il6 = add nuw i64 %i, 48
  %pl6 = getelementptr inbounds i32, ptr %x, i64 %il6
  %vl6 = load <4 x i32>, ptr %pl6, align 4
  %nl6 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vl6)
  %ih6 = add nuw i64 %i, 52
  %ph6 = getelementptr inbounds i32, ptr %x, i64 %ih6
  %vh6 = load <4 x i32>, ptr %ph6, align 4
  %nh6 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vh6)
  %s6 = shufflevector <4 x i16> %nl6, <4 x i16> %nh6, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %q6 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s6)
  %c6 = add <4 x i32> %a6, %q6
  %il7 = add nuw i64 %i, 56
  %pl7 = getelementptr inbounds i32, ptr %x, i64 %il7
  %vl7 = load <4 x i32>, ptr %pl7, align 4
  %nl7 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vl7)
  %ih7 = add nuw i64 %i, 60
  %ph7 = getelementptr inbounds i32, ptr %x, i64 %ih7
  %vh7 = load <4 x i32>, ptr %ph7, align 4
  %nh7 = call <4 x i16> @llvm.aarch64.neon.sqxtn.v4i16(<4 x i32> %vh7)
  %s7 = shufflevector <4 x i16> %nl7, <4 x i16> %nh7, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %q7 = call <4 x i32> @llvm.aarch64.neon.saddlp.v4i32.v8i16(<8 x i16> %s7)
  %c7 = add <4 x i32> %a7, %q7
  %next = add nuw i64 %i, 64
  %more = icmp ult i64 %next, %end
  br i1 %more, label %loop, label %all
all:
  %d0 = add <4 x i32> %c0, %c1
  %d1 = add <4 x i32> %c2, %c3
  %d2 = add <4 x i32> %c4, %c5
  %d3 = add <4 x i32> %c6, %c7
  %e0 = add <4 x i32> %d0, %d1
  %e1 = add <4 x i32> %d2, %d3
  %e = add <4 x i32> %e0, %e1
  %sum = call i32 @llvm.vector.reduce.add.v4i32(<4 x i32> %e)
  %wide = sext i32 %sum to i64
  ; it takes the sum, so that it comes after all that may set the mark
  %mark = call i64 asm sideeffect "mrs $0, fpsr", "=r,r,~{memory}"(i64 %wide)
  %set = and i64 %mark, 134217728
  %odd = icmp ne i64 %set, 0
  br i1 %odd, label %large, label %small
large:
  %not = and i64 %mark, -134217729
  call void asm sideeffect "msr fpsr, $0", "r,~{memory}"(i64 %not)
  ret i64 -1
small:
  %b.wide = zext i32 %b to i64
  %added = mul i64 %end, %b.wide
  %to = add i64 %wide, %added
  %at = getelementptr inbounds i32, ptr %x, i64 %end
  %left = sub i64 %m, %end
  %rest = call i64 @wyve_few_plain(ptr %at, i64 %left, i32 %b)
  %r = add i64 %to, %rest
  ret i64 %r
}
