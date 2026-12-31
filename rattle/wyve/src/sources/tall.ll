
; The sum of n numbers with 64 bits and 2^62 more, if all are from -2^32 to 2^32, and else 2^63. For the processor there is one step more than in C
; for each two numbers: `sqshl` by 31 sets a mark if one of them is not, and what it gives is not used. The mark is read once, at the end. It may be
; there from before: then this says that they are not small, and takes it away.
define internal i64 @wyve_packed_tall(ptr nocapture readonly %x, i64 %n) nounwind alwaysinline {
start:
  %many = and i64 %n, -16
  %even = and i64 %n, -2
  %any = icmp ne i64 %many, 0
  br i1 %any, label %wide, label %joined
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
  %p0 = getelementptr inbounds i64, ptr %x, i64 %i.0
  %v0 = load <2 x i64>, ptr %p0, align 8
  %m0 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #31", "=w,w"(<2 x i64> %v0)
  %c0 = add <2 x i64> %a0, %v0
  %i.1 = add i64 %i, 2
  %p1 = getelementptr inbounds i64, ptr %x, i64 %i.1
  %v1 = load <2 x i64>, ptr %p1, align 8
  %m1 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #31", "=w,w"(<2 x i64> %v1)
  %c1 = add <2 x i64> %a1, %v1
  %i.2 = add i64 %i, 4
  %p2 = getelementptr inbounds i64, ptr %x, i64 %i.2
  %v2 = load <2 x i64>, ptr %p2, align 8
  %m2 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #31", "=w,w"(<2 x i64> %v2)
  %c2 = add <2 x i64> %a2, %v2
  %i.3 = add i64 %i, 6
  %p3 = getelementptr inbounds i64, ptr %x, i64 %i.3
  %v3 = load <2 x i64>, ptr %p3, align 8
  %m3 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #31", "=w,w"(<2 x i64> %v3)
  %c3 = add <2 x i64> %a3, %v3
  %i.4 = add i64 %i, 8
  %p4 = getelementptr inbounds i64, ptr %x, i64 %i.4
  %v4 = load <2 x i64>, ptr %p4, align 8
  %m4 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #31", "=w,w"(<2 x i64> %v4)
  %c4 = add <2 x i64> %a4, %v4
  %i.5 = add i64 %i, 10
  %p5 = getelementptr inbounds i64, ptr %x, i64 %i.5
  %v5 = load <2 x i64>, ptr %p5, align 8
  %m5 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #31", "=w,w"(<2 x i64> %v5)
  %c5 = add <2 x i64> %a5, %v5
  %i.6 = add i64 %i, 12
  %p6 = getelementptr inbounds i64, ptr %x, i64 %i.6
  %v6 = load <2 x i64>, ptr %p6, align 8
  %m6 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #31", "=w,w"(<2 x i64> %v6)
  %c6 = add <2 x i64> %a6, %v6
  %i.7 = add i64 %i, 14
  %p7 = getelementptr inbounds i64, ptr %x, i64 %i.7
  %v7 = load <2 x i64>, ptr %p7, align 8
  %m7 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #31", "=w,w"(<2 x i64> %v7)
  %c7 = add <2 x i64> %a7, %v7
  %i2 = add i64 %i, 16
  %more = icmp ult i64 %i2, %many
  br i1 %more, label %wide, label %added
added:
  %d0 = add <2 x i64> %c0, %c1
  %d1 = add <2 x i64> %c2, %c3
  %d2 = add <2 x i64> %c4, %c5
  %d3 = add <2 x i64> %c6, %c7
  %d4 = add <2 x i64> %d0, %d1
  %d5 = add <2 x i64> %d2, %d3
  %d6 = add <2 x i64> %d4, %d5
  br label %joined
joined:
  %e = phi <2 x i64> [ zeroinitializer, %start ], [ %d6, %added ]
  br label %two
two:
  %j = phi i64 [ %many, %joined ], [ %j2, %next ]
  %f = phi <2 x i64> [ %e, %joined ], [ %g, %next ]
  %on = icmp ult i64 %j, %even
  br i1 %on, label %next, label %one
next:
  %q = getelementptr inbounds i64, ptr %x, i64 %j
  %w = load <2 x i64>, ptr %q, align 8
  %mw = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #31", "=w,w"(<2 x i64> %w)
  %g = add <2 x i64> %f, %w
  %j2 = add i64 %j, 2
  br label %two
one:
  %h0 = extractelement <2 x i64> %f, i64 0
  %h1 = extractelement <2 x i64> %f, i64 1
  %h = add i64 %h0, %h1
  %odd = icmp ult i64 %even, %n
  br i1 %odd, label %last, label %asked
last:
  %r = getelementptr inbounds i64, ptr %x, i64 %even
  %y = load i64, ptr %r, align 8
  %y1 = add i64 %y, 4294967296
  %large = icmp uge i64 %y1, 8589934592
  %hy = add i64 %h, %y
  br label %asked
asked:
  %s = phi i64 [ %h, %one ], [ %hy, %last ]
  %bad = phi i1 [ false, %one ], [ %large, %last ]
  %fpsr = call i64 asm sideeffect "mrs $0, fpsr", "=r,~{memory}"()
  %bit = and i64 %fpsr, 134217728
  %set = icmp ne i64 %bit, 0
  br i1 %set, label %clear, label %said, !prof !{!"branch_weights", i32 1, i32 1000}
clear:
  %without = and i64 %fpsr, -134217729
  call void asm sideeffect "msr fpsr, $0", "r,~{memory}"(i64 %without)
  ret i64 -9223372036854775808
said:
  %with = add i64 %s, 4611686018427387904
  %z = select i1 %bad, i64 -9223372036854775808, i64 %with
  ret i64 %z
}
