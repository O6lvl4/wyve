
; The sum of n products of numbers with 64 bits and 2^62 more, if it is sure that no sum on the way is too large, and else 2^63. For the processor
; the numbers are made half as long, four at a time, and what multiplies these also adds. Each of its steps sets a mark if something does not fit:
; `sqshl` by 37 if a number is not from -2^26 to 2^26, `sqxtn` if one is not from -2^31 to 2^31, and `sqdmlal`, which adds 64 times the product, if one
; of the 16 sums is ever not from -2^57 to 2^57. So all together stay below 2^61 at any time. The mark is read once, at the end: see `tall.ll`.
define internal i64 @wyve_packed_tall_dot(ptr nocapture readonly %x, ptr nocapture readonly %y, i64 %n) nounwind alwaysinline {
start:
  %many = and i64 %n, -16
  %any = icmp ne i64 %many, 0
  br i1 %any, label %wide, label %one
wide:
  %i = phi i64 [ 0, %start ], [ %i2, %wide ]
  %s0 = phi <2 x i64> [ zeroinitializer, %start ], [ %t0, %wide ]
  %s1 = phi <2 x i64> [ zeroinitializer, %start ], [ %t1, %wide ]
  %s2 = phi <2 x i64> [ zeroinitializer, %start ], [ %t2, %wide ]
  %s3 = phi <2 x i64> [ zeroinitializer, %start ], [ %t3, %wide ]
  %s4 = phi <2 x i64> [ zeroinitializer, %start ], [ %t4, %wide ]
  %s5 = phi <2 x i64> [ zeroinitializer, %start ], [ %t5, %wide ]
  %s6 = phi <2 x i64> [ zeroinitializer, %start ], [ %t6, %wide ]
  %s7 = phi <2 x i64> [ zeroinitializer, %start ], [ %t7, %wide ]
  %xi0.0 = add i64 %i, 0
  %xp0.0 = getelementptr inbounds i64, ptr %x, i64 %xi0.0
  %x0.0 = load <2 x i64>, ptr %xp0.0, align 8
  %xi0.1 = add i64 %i, 2
  %xp0.1 = getelementptr inbounds i64, ptr %x, i64 %xi0.1
  %x0.1 = load <2 x i64>, ptr %xp0.1, align 8
  %yi0.0 = add i64 %i, 0
  %yp0.0 = getelementptr inbounds i64, ptr %y, i64 %yi0.0
  %y0.0 = load <2 x i64>, ptr %yp0.0, align 8
  %yi0.1 = add i64 %i, 2
  %yp0.1 = getelementptr inbounds i64, ptr %y, i64 %yi0.1
  %y0.1 = load <2 x i64>, ptr %yp0.1, align 8
  %a0.0 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #37", "=w,w"(<2 x i64> %x0.0)
  %h0.0 = bitcast <2 x i64> %a0.0 to <4 x i32>
  %a0.1 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #37", "=w,w"(<2 x i64> %x0.1)
  %h0.1 = bitcast <2 x i64> %a0.1 to <4 x i32>
  %a0 = shufflevector <4 x i32> %h0.0, <4 x i32> %h0.1, <4 x i32> <i32 1, i32 3, i32 5, i32 7>
  %b0 = call <4 x i32> asm sideeffect "sqxtn $0.2s, $1.2d\0Asqxtn2 $0.4s, $2.2d", "=&w,w,w"(<2 x i64> %y0.0, <2 x i64> %y0.1)
  %t0 = call <2 x i64> asm sideeffect "sqdmlal $0.2d, $2.2s, $3.2s", "=w,0,w,w"(<2 x i64> %s0, <4 x i32> %a0, <4 x i32> %b0)
  %t1 = call <2 x i64> asm sideeffect "sqdmlal2 $0.2d, $2.4s, $3.4s", "=w,0,w,w"(<2 x i64> %s1, <4 x i32> %a0, <4 x i32> %b0)
  %xi1.0 = add i64 %i, 4
  %xp1.0 = getelementptr inbounds i64, ptr %x, i64 %xi1.0
  %x1.0 = load <2 x i64>, ptr %xp1.0, align 8
  %xi1.1 = add i64 %i, 6
  %xp1.1 = getelementptr inbounds i64, ptr %x, i64 %xi1.1
  %x1.1 = load <2 x i64>, ptr %xp1.1, align 8
  %yi1.0 = add i64 %i, 4
  %yp1.0 = getelementptr inbounds i64, ptr %y, i64 %yi1.0
  %y1.0 = load <2 x i64>, ptr %yp1.0, align 8
  %yi1.1 = add i64 %i, 6
  %yp1.1 = getelementptr inbounds i64, ptr %y, i64 %yi1.1
  %y1.1 = load <2 x i64>, ptr %yp1.1, align 8
  %a1.0 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #37", "=w,w"(<2 x i64> %x1.0)
  %h1.0 = bitcast <2 x i64> %a1.0 to <4 x i32>
  %a1.1 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #37", "=w,w"(<2 x i64> %x1.1)
  %h1.1 = bitcast <2 x i64> %a1.1 to <4 x i32>
  %a1 = shufflevector <4 x i32> %h1.0, <4 x i32> %h1.1, <4 x i32> <i32 1, i32 3, i32 5, i32 7>
  %b1 = call <4 x i32> asm sideeffect "sqxtn $0.2s, $1.2d\0Asqxtn2 $0.4s, $2.2d", "=&w,w,w"(<2 x i64> %y1.0, <2 x i64> %y1.1)
  %t2 = call <2 x i64> asm sideeffect "sqdmlal $0.2d, $2.2s, $3.2s", "=w,0,w,w"(<2 x i64> %s2, <4 x i32> %a1, <4 x i32> %b1)
  %t3 = call <2 x i64> asm sideeffect "sqdmlal2 $0.2d, $2.4s, $3.4s", "=w,0,w,w"(<2 x i64> %s3, <4 x i32> %a1, <4 x i32> %b1)
  %xi2.0 = add i64 %i, 8
  %xp2.0 = getelementptr inbounds i64, ptr %x, i64 %xi2.0
  %x2.0 = load <2 x i64>, ptr %xp2.0, align 8
  %xi2.1 = add i64 %i, 10
  %xp2.1 = getelementptr inbounds i64, ptr %x, i64 %xi2.1
  %x2.1 = load <2 x i64>, ptr %xp2.1, align 8
  %yi2.0 = add i64 %i, 8
  %yp2.0 = getelementptr inbounds i64, ptr %y, i64 %yi2.0
  %y2.0 = load <2 x i64>, ptr %yp2.0, align 8
  %yi2.1 = add i64 %i, 10
  %yp2.1 = getelementptr inbounds i64, ptr %y, i64 %yi2.1
  %y2.1 = load <2 x i64>, ptr %yp2.1, align 8
  %a2.0 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #37", "=w,w"(<2 x i64> %x2.0)
  %h2.0 = bitcast <2 x i64> %a2.0 to <4 x i32>
  %a2.1 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #37", "=w,w"(<2 x i64> %x2.1)
  %h2.1 = bitcast <2 x i64> %a2.1 to <4 x i32>
  %a2 = shufflevector <4 x i32> %h2.0, <4 x i32> %h2.1, <4 x i32> <i32 1, i32 3, i32 5, i32 7>
  %b2 = call <4 x i32> asm sideeffect "sqxtn $0.2s, $1.2d\0Asqxtn2 $0.4s, $2.2d", "=&w,w,w"(<2 x i64> %y2.0, <2 x i64> %y2.1)
  %t4 = call <2 x i64> asm sideeffect "sqdmlal $0.2d, $2.2s, $3.2s", "=w,0,w,w"(<2 x i64> %s4, <4 x i32> %a2, <4 x i32> %b2)
  %t5 = call <2 x i64> asm sideeffect "sqdmlal2 $0.2d, $2.4s, $3.4s", "=w,0,w,w"(<2 x i64> %s5, <4 x i32> %a2, <4 x i32> %b2)
  %xi3.0 = add i64 %i, 12
  %xp3.0 = getelementptr inbounds i64, ptr %x, i64 %xi3.0
  %x3.0 = load <2 x i64>, ptr %xp3.0, align 8
  %xi3.1 = add i64 %i, 14
  %xp3.1 = getelementptr inbounds i64, ptr %x, i64 %xi3.1
  %x3.1 = load <2 x i64>, ptr %xp3.1, align 8
  %yi3.0 = add i64 %i, 12
  %yp3.0 = getelementptr inbounds i64, ptr %y, i64 %yi3.0
  %y3.0 = load <2 x i64>, ptr %yp3.0, align 8
  %yi3.1 = add i64 %i, 14
  %yp3.1 = getelementptr inbounds i64, ptr %y, i64 %yi3.1
  %y3.1 = load <2 x i64>, ptr %yp3.1, align 8
  %a3.0 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #37", "=w,w"(<2 x i64> %x3.0)
  %h3.0 = bitcast <2 x i64> %a3.0 to <4 x i32>
  %a3.1 = call <2 x i64> asm sideeffect "sqshl $0.2d, $1.2d, #37", "=w,w"(<2 x i64> %x3.1)
  %h3.1 = bitcast <2 x i64> %a3.1 to <4 x i32>
  %a3 = shufflevector <4 x i32> %h3.0, <4 x i32> %h3.1, <4 x i32> <i32 1, i32 3, i32 5, i32 7>
  %b3 = call <4 x i32> asm sideeffect "sqxtn $0.2s, $1.2d\0Asqxtn2 $0.4s, $2.2d", "=&w,w,w"(<2 x i64> %y3.0, <2 x i64> %y3.1)
  %t6 = call <2 x i64> asm sideeffect "sqdmlal $0.2d, $2.2s, $3.2s", "=w,0,w,w"(<2 x i64> %s6, <4 x i32> %a3, <4 x i32> %b3)
  %t7 = call <2 x i64> asm sideeffect "sqdmlal2 $0.2d, $2.4s, $3.4s", "=w,0,w,w"(<2 x i64> %s7, <4 x i32> %a3, <4 x i32> %b3)
  %i2 = add i64 %i, 16
  %more = icmp ult i64 %i2, %many
  br i1 %more, label %wide, label %added
added:
  %u0 = ashr <2 x i64> %t0, <i64 6, i64 6>
  %u1 = ashr <2 x i64> %t1, <i64 6, i64 6>
  %u2 = ashr <2 x i64> %t2, <i64 6, i64 6>
  %u3 = ashr <2 x i64> %t3, <i64 6, i64 6>
  %u4 = ashr <2 x i64> %t4, <i64 6, i64 6>
  %u5 = ashr <2 x i64> %t5, <i64 6, i64 6>
  %u6 = ashr <2 x i64> %t6, <i64 6, i64 6>
  %u7 = ashr <2 x i64> %t7, <i64 6, i64 6>
  %d0 = add <2 x i64> %u0, %u1
  %d1 = add <2 x i64> %u2, %u3
  %d2 = add <2 x i64> %u4, %u5
  %d3 = add <2 x i64> %u6, %u7
  %d4 = add <2 x i64> %d0, %d1
  %d5 = add <2 x i64> %d2, %d3
  %d6 = add <2 x i64> %d4, %d5
  %e0 = extractelement <2 x i64> %d6, i64 0
  %e1 = extractelement <2 x i64> %d6, i64 1
  %e = add i64 %e0, %e1
  br label %one
one:
  %j = phi i64 [ 0, %start ], [ %many, %added ], [ %j2, %next ]
  %s = phi i64 [ 0, %start ], [ %e, %added ], [ %g, %next ]
  %o = phi i64 [ 0, %start ], [ 0, %added ], [ %o2, %next ]
  %on = icmp ult i64 %j, %n
  br i1 %on, label %next, label %asked
next:
  %p = getelementptr inbounds i64, ptr %x, i64 %j
  %q = getelementptr inbounds i64, ptr %y, i64 %j
  %v = load i64, ptr %p, align 8
  %w = load i64, ptr %q, align 8
  %vw = mul i64 %v, %w
  %g = add i64 %s, %vw
  %v1 = add i64 %v, 67108864
  %w1 = add i64 %w, 67108864
  %o1 = or i64 %v1, %w1
  %o2 = or i64 %o, %o1
  %j2 = add i64 %j, 1
  br label %one
asked:
  %bad = icmp uge i64 %o, 134217728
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
