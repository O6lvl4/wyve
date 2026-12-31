
; the sum of m numbers, m at most 1024, each with b added and then taken without a sign. PAIRS adds two neighbours in 64 bits, for
; which Arm has one instruction with the addition after it. LLVM does not make it of a loop that adds one number after the other.
define internal i64 @wyve_few_sum(ptr nocapture readonly %x, i64 %m, i32 %b) nounwind alwaysinline {
start:
  %b1 = insertelement <4 x i32> poison, i32 %b, i64 0
  %bs = shufflevector <4 x i32> %b1, <4 x i32> poison, <4 x i32> zeroinitializer
  %many = icmp uge i64 %m, 32
  br i1 %many, label %wide, label %middle
wide:
  %i = phi i64 [ 0, %start ], [ %i2, %wide ]
  %a0 = phi <2 x i64> [ zeroinitializer, %start ], [ %c0, %wide ]
  %a1 = phi <2 x i64> [ zeroinitializer, %start ], [ %c1, %wide ]
  %a2 = phi <2 x i64> [ zeroinitializer, %start ], [ %c2, %wide ]
  %a3 = phi <2 x i64> [ zeroinitializer, %start ], [ %c3, %wide ]
  %a4 = phi <2 x i64> [ zeroinitializer, %start ], [ %c4, %wide ]
  %a5 = phi <2 x i64> [ zeroinitializer, %start ], [ %c5, %wide ]
  %a6 = phi <2 x i64> [ zeroinitializer, %start ], [ %c6, %wide ]
  %a7 = phi <2 x i64> [ zeroinitializer, %start ], [ %c7, %wide ]
  %i.0 = add i64 %i, 0
  %pw0 = getelementptr inbounds i32, ptr %x, i64 %i.0
  %vw0 = load <4 x i32>, ptr %pw0, align 4
  %ww0 = add <4 x i32> %vw0, %bs
  PAIRS(%qw0, %ww0)
  %c0 = add <2 x i64> %a0, %qw0
  %i.1 = add i64 %i, 4
  %pw1 = getelementptr inbounds i32, ptr %x, i64 %i.1
  %vw1 = load <4 x i32>, ptr %pw1, align 4
  %ww1 = add <4 x i32> %vw1, %bs
  PAIRS(%qw1, %ww1)
  %c1 = add <2 x i64> %a1, %qw1
  %i.2 = add i64 %i, 8
  %pw2 = getelementptr inbounds i32, ptr %x, i64 %i.2
  %vw2 = load <4 x i32>, ptr %pw2, align 4
  %ww2 = add <4 x i32> %vw2, %bs
  PAIRS(%qw2, %ww2)
  %c2 = add <2 x i64> %a2, %qw2
  %i.3 = add i64 %i, 12
  %pw3 = getelementptr inbounds i32, ptr %x, i64 %i.3
  %vw3 = load <4 x i32>, ptr %pw3, align 4
  %ww3 = add <4 x i32> %vw3, %bs
  PAIRS(%qw3, %ww3)
  %c3 = add <2 x i64> %a3, %qw3
  %i.4 = add i64 %i, 16
  %pw4 = getelementptr inbounds i32, ptr %x, i64 %i.4
  %vw4 = load <4 x i32>, ptr %pw4, align 4
  %ww4 = add <4 x i32> %vw4, %bs
  PAIRS(%qw4, %ww4)
  %c4 = add <2 x i64> %a4, %qw4
  %i.5 = add i64 %i, 20
  %pw5 = getelementptr inbounds i32, ptr %x, i64 %i.5
  %vw5 = load <4 x i32>, ptr %pw5, align 4
  %ww5 = add <4 x i32> %vw5, %bs
  PAIRS(%qw5, %ww5)
  %c5 = add <2 x i64> %a5, %qw5
  %i.6 = add i64 %i, 24
  %pw6 = getelementptr inbounds i32, ptr %x, i64 %i.6
  %vw6 = load <4 x i32>, ptr %pw6, align 4
  %ww6 = add <4 x i32> %vw6, %bs
  PAIRS(%qw6, %ww6)
  %c6 = add <2 x i64> %a6, %qw6
  %i.7 = add i64 %i, 28
  %pw7 = getelementptr inbounds i32, ptr %x, i64 %i.7
  %vw7 = load <4 x i32>, ptr %pw7, align 4
  %ww7 = add <4 x i32> %vw7, %bs
  PAIRS(%qw7, %ww7)
  %c7 = add <2 x i64> %a7, %qw7
  %i2 = add i64 %i, 32
  %left = sub i64 %m, %i2
  %more = icmp uge i64 %left, 32
  br i1 %more, label %wide, label %join
join:
  %d0 = add <2 x i64> %c0, %c1
  %d1 = add <2 x i64> %c2, %c3
  %d2 = add <2 x i64> %c4, %c5
  %d3 = add <2 x i64> %c6, %c7
  %e0 = add <2 x i64> %d0, %d1
  %e1 = add <2 x i64> %d2, %d3
  %f0 = add <2 x i64> %e0, %e1
  br label %middle
middle:
  %j00 = phi i64 [ 0, %start ], [ %i2, %join ]
  %g00 = phi <2 x i64> [ zeroinitializer, %start ], [ %f0, %join ]
  %half.left = sub i64 %m, %j00
  %half.more = icmp uge i64 %half.left, 16
  br i1 %half.more, label %half, label %before
half:
  %j.1 = add i64 %j00, 4
  %j.2 = add i64 %j00, 8
  %j.3 = add i64 %j00, 12
  %pm0 = getelementptr inbounds i32, ptr %x, i64 %j00
  %vm0 = load <4 x i32>, ptr %pm0, align 4
  %wm0 = add <4 x i32> %vm0, %bs
  PAIRS(%qm0, %wm0)
  %m0 = add <2 x i64> %g00, %qm0
  %pm1 = getelementptr inbounds i32, ptr %x, i64 %j.1
  %vm1 = load <4 x i32>, ptr %pm1, align 4
  %wm1 = add <4 x i32> %vm1, %bs
  PAIRS(%qm1, %wm1)
  %pm2 = getelementptr inbounds i32, ptr %x, i64 %j.2
  %vm2 = load <4 x i32>, ptr %pm2, align 4
  %wm2 = add <4 x i32> %vm2, %bs
  PAIRS(%qm2, %wm2)
  %m2 = add <2 x i64> %m0, %qm2
  %pm3 = getelementptr inbounds i32, ptr %x, i64 %j.3
  %vm3 = load <4 x i32>, ptr %pm3, align 4
  %wm3 = add <4 x i32> %vm3, %bs
  PAIRS(%qm3, %wm3)
  %m3 = add <2 x i64> %qm1, %qm3
  %g01 = add <2 x i64> %m2, %m3
  %j01 = add i64 %j00, 16
  br label %before
before:
  %j0 = phi i64 [ %j00, %middle ], [ %j01, %half ]
  %g0 = phi <2 x i64> [ %g00, %middle ], [ %g01, %half ]
  br label %fours
fours:
  %j = phi i64 [ %j0, %before ], [ %j2, %four ]
  %g = phi <2 x i64> [ %g0, %before ], [ %g2, %four ]
  %gone = sub i64 %m, %j
  %four.more = icmp uge i64 %gone, 4
  br i1 %four.more, label %four, label %end
four:
  %pf = getelementptr inbounds i32, ptr %x, i64 %j
  %vf = load <4 x i32>, ptr %pf, align 4
  %wf = add <4 x i32> %vf, %bs
  PAIRS(%qf, %wf)
  %g2 = add <2 x i64> %g, %qf
  %j2 = add i64 %j, 4
  br label %fours
end:
  %h0 = extractelement <2 x i64> %g, i64 0
  %h1 = extractelement <2 x i64> %g, i64 1
  %h = add i64 %h0, %h1
  %t2 = and i64 %m, 2
  %has2 = icmp ne i64 %t2, 0
  br i1 %has2, label %two, label %after
two:
  %pa = getelementptr inbounds i32, ptr %x, i64 %j
  %va = load i32, ptr %pa, align 4
  %wa = add i32 %va, %b
  %qa = zext i32 %wa to i64
  %pb = getelementptr inbounds i32, ptr %pa, i64 1
  %vb = load i32, ptr %pb, align 4
  %wb = add i32 %vb, %b
  %qb = zext i32 %wb to i64
  %ha = add i64 %h, %qa
  %hb = add i64 %ha, %qb
  %jb = add i64 %j, 2
  br label %after
after:
  %n = phi i64 [ %j, %end ], [ %jb, %two ]
  %t = phi i64 [ %h, %end ], [ %hb, %two ]
  %t1 = and i64 %m, 1
  %has1 = icmp ne i64 %t1, 0
  br i1 %has1, label %one, label %done
one:
  %po = getelementptr inbounds i32, ptr %x, i64 %n
  %vo = load i32, ptr %po, align 4
  %wo = add i32 %vo, %b
  %qo = zext i32 %wo to i64
  %to = add i64 %t, %qo
  br label %done
done:
  %r = phi i64 [ %t, %after ], [ %to, %one ]
  ret i64 %r
}
