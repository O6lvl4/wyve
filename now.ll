

; function S [hash:from:by:]
define i64 @S_hash_from_by_(i64 %n, i64 %a, i64 %k) nounwind align 64 {
.entry:
  %.s.long.n = alloca i64
  %.s.long.a = alloca i64
  %.s.long.k = alloca i64
  %.s.i64.v.length = alloca i64
  %.s.i64.v.count = alloca i64
  %.s.long.i = alloca i64
  %.s.long..new.Wyve$Int64 = alloca i64
  %.s.i1..c0.if = alloca i1
  %.s.long..c0 = alloca i64
  %.s.long..value = alloca i64
  store i64 %n, ptr %.s.long.n
  store i64 %a, ptr %.s.long.a
  store i64 %k, ptr %.s.long.k
  store i64 0, ptr %.s.i64.v.length
  store i64 0, ptr %.s.i64.v.count
  store i64 0, ptr %.s.long.i
  store i64 0, ptr %.s.long..new.Wyve$Int64
  store i1 false, ptr %.s.i1..c0.if
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..value
  %.ptr.v = alloca ptr
  store ptr null, ptr %.ptr.v
  %.len.v = alloca i64
  store i64 0, ptr %.len.v
  %.mark.0 = alloca {ptr, ptr}
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.d0.0 = call {ptr, ptr} @wyve_pool_open()
  store {ptr, ptr} %.d0.0, ptr %.mark.0
  br label %.L2
.L2:
  store i64 8, ptr %.s.i64.v.length
  br label %.L3
.L3:
  %.r3.0 = load i64, ptr %.s.i64.v.length
  %.o3.1 = icmp uge i64 %.r3.0, 4611686018427387904
  br i1 %.o3.1, label %.trap, label %.go3.1
.go3.1:
  %.w3.1y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r3.0, i64 8)
  %.o3.1y = extractvalue {i64, i1} %.w3.1y, 1
  br i1 %.o3.1y, label %.trap, label %.go3.1y
.go3.1y:
  %.y3.1 = extractvalue {i64, i1} %.w3.1y, 0
  %.d3.1 = call ptr @wyve_pool_alloc_raw(i64 %.y3.1)
  store ptr %.d3.1, ptr %.ptr.v
  store i64 %.r3.0, ptr %.len.v
  br label %.L4
.L4:
  store i64 0, ptr %.s.i64.v.count
  br label %.L5
.L5:
  %.r5.0 = load i64, ptr %.s.long.a
  store i64 %.r5.0, ptr %.s.long.i
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.long.i
  %.r6.1 = load i64, ptr %.s.long.a
  %.r6.2 = load i64, ptr %.s.long.n
  %.w6.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r6.1, i64 %.r6.2)
  %.o6.3 = extractvalue {i64, i1} %.w6.3, 1
  br i1 %.o6.3, label %.trap, label %.go6.3
.go6.3:
  %.r6.3 = extractvalue {i64, i1} %.w6.3, 0
  %.r6.4 = icmp slt i64 %.r6.0, %.r6.3
  br i1 %.r6.4, label %.L8, label %.L7
.L8:
  %.r8.0 = load i64, ptr %.s.long.i
  %.w8.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r8.0, i64 31)
  %.o8.1 = extractvalue {i64, i1} %.w8.1, 1
  br i1 %.o8.1, label %.trap, label %.go8.1
.go8.1:
  %.r8.1 = extractvalue {i64, i1} %.w8.1, 0
  %.r8.2 = load i64, ptr %.s.long.k
  %.w8.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r8.1, i64 %.r8.2)
  %.o8.3 = extractvalue {i64, i1} %.w8.3, 1
  br i1 %.o8.3, label %.trap, label %.go8.3
.go8.3:
  %.r8.3 = extractvalue {i64, i1} %.w8.3, 0
  %.z8.4 = icmp eq i64 1009, 0
  br i1 %.z8.4, label %.trap, label %.go8.4
.go8.4:
  %.m8.4 = icmp eq i64 %.r8.3, -9223372036854775808
  %.n8.4 = icmp eq i64 1009, -1
  %.o8.4 = and i1 %.m8.4, %.n8.4
  br i1 %.o8.4, label %.trap, label %.go8.4b
.go8.4b:
  %.r8.4 = srem i64 %.r8.3, 1009
  store i64 %.r8.4, ptr %.s.long..new.Wyve$Int64
  br label %.L9
.L9:
  %.r9.0 = load i64, ptr %.s.i64.v.count
  %.d9.1 = load ptr, ptr %.ptr.v
  %.z9.1 = load i64, ptr %.len.v
  %.r9.1 = add i64 %.z9.1, 0
  %.r9.2 = icmp uge i64 %.r9.0, %.r9.1
  br i1 %.r9.2, label %.L11, label %.L12
.L11:
  %.d11.0 = load ptr, ptr %.ptr.v
  %.z11.0 = load i64, ptr %.len.v
  %.r11.0 = add i64 %.z11.0, 0
  %.w11.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r11.0, i64 2)
  %.o11.1 = extractvalue {i64, i1} %.w11.1, 1
  br i1 %.o11.1, label %.trap, label %.go11.1
.go11.1:
  %.r11.1 = extractvalue {i64, i1} %.w11.1, 0
  %.w11.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r11.1, i64 8)
  %.o11.2 = extractvalue {i64, i1} %.w11.2, 1
  br i1 %.o11.2, label %.trap, label %.go11.2
.go11.2:
  %.r11.2 = extractvalue {i64, i1} %.w11.2, 0
  store i64 %.r11.2, ptr %.s.i64.v.length
  br label %.L13
.L13:
  %.n13.0 = load i64, ptr %.s.i64.v.length
  %.o13.0 = icmp uge i64 %.n13.0, 4611686018427387904
  br i1 %.o13.0, label %.trap, label %.go13.0
.go13.0:
  %.h13.0 = load i64, ptr %.len.v
  %.u13.0 = icmp ugt i64 %.h13.0, %.n13.0
  br i1 %.u13.0, label %.trap, label %.go13.0u
.go13.0u:
  %.f13.0 = load ptr, ptr %.ptr.v
  %.w13.0 = icmp eq ptr %.f13.0, null
  br i1 %.w13.0, label %.trap, label %.go13.0w
.go13.0w:
  %.w13.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n13.0, i64 8)
  %.o13.0y = extractvalue {i64, i1} %.w13.0y, 1
  br i1 %.o13.0y, label %.trap, label %.go13.0y
.go13.0y:
  %.y13.0 = extractvalue {i64, i1} %.w13.0y, 0
  %.g13.0 = mul i64 %.h13.0, 8
  %.d13.0 = call ptr @wyve_pool_stretch(ptr %.f13.0, i64 %.g13.0, i64 %.y13.0, i1 true)
  store ptr %.d13.0, ptr %.ptr.v
  store i64 %.n13.0, ptr %.len.v
  br label %.L14
.L14:
  %.r14.0 = load i64, ptr %.s.i64.v.count
  %.r14.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d14.2 = load ptr, ptr %.ptr.v
  %.z14.2 = load i64, ptr %.len.v
  %.o14.2 = icmp uge i64 %.r14.0, %.z14.2
  br i1 %.o14.2, label %.trap, label %.go14.2
.go14.2:
  %.p14.2 = getelementptr inbounds i64, ptr %.d14.2, i64 %.r14.0
  store i64 %.r14.1, ptr %.p14.2, align 8
  br label %.L10
.L12:
  %.r12.0 = load i64, ptr %.s.i64.v.count
  %.r12.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d12.2 = load ptr, ptr %.ptr.v
  %.z12.2 = load i64, ptr %.len.v
  %.o12.2 = icmp uge i64 %.r12.0, %.z12.2
  br i1 %.o12.2, label %.trap, label %.go12.2
.go12.2:
  %.p12.2 = getelementptr inbounds i64, ptr %.d12.2, i64 %.r12.0
  store i64 %.r12.1, ptr %.p12.2, align 8
  br label %.L10
.L10:
  %.r10.0 = load i64, ptr %.s.i64.v.count
  %.w10.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r10.0, i64 1)
  %.o10.1 = extractvalue {i64, i1} %.w10.1, 1
  br i1 %.o10.1, label %.trap, label %.go10.1
.go10.1:
  %.r10.1 = extractvalue {i64, i1} %.w10.1, 0
  store i64 %.r10.1, ptr %.s.i64.v.count
  br label %.L15
.L15:
  %.r15.0 = load i64, ptr %.s.long.i
  %.w15.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r15.0, i64 1)
  %.o15.1 = extractvalue {i64, i1} %.w15.1, 1
  br i1 %.o15.1, label %.trap, label %.go15.1
.go15.1:
  %.r15.1 = extractvalue {i64, i1} %.w15.1, 0
  store i64 %.r15.1, ptr %.s.long.i
  br label %.L6, !llvm.loop !0
.L7:
  %.r7.0 = load i64, ptr %.s.i64.v.count
  %.r7.1 = icmp ugt i64 %.r7.0, 0
  store i1 %.r7.1, ptr %.s.i1..c0.if
  br label %.L16
.L16:
  %.r16.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r16.0, label %.L18, label %.L19
.L18:
  %.r18.0 = load i64, ptr %.s.i64.v.count
  %.r18.1 = sub i64 %.r18.0, 1
  %.r18.2 = load i64, ptr %.s.i64.v.count
  %.r18.3 = sub i64 %.r18.2, 1
  %.r18.4 = load i64, ptr %.s.i64.v.count
  %.o18.5 = icmp ult i64 %.r18.4, 1
  br i1 %.o18.5, label %.trap, label %.go18.5
.go18.5:
  %.r18.5 = sub nuw i64 %.r18.4, 1
  %.o18.6 = icmp uge i64 %.r18.5, %.r18.2
  br i1 %.o18.6, label %.trap, label %.go18.6
.go18.6:
  %.r18.6 = sub nuw i64 %.r18.3, %.r18.5
  %.o18.7 = icmp uge i64 %.r18.6, %.r18.0
  br i1 %.o18.7, label %.trap, label %.go18.7
.go18.7:
  %.r18.7 = sub nuw i64 %.r18.1, %.r18.6
  %.d18.8 = load ptr, ptr %.ptr.v
  %.z18.8 = load i64, ptr %.len.v
  %.o18.8 = icmp uge i64 %.r18.7, %.z18.8
  br i1 %.o18.8, label %.trap, label %.go18.8
.go18.8:
  %.p18.8 = getelementptr inbounds i64, ptr %.d18.8, i64 %.r18.7
  %.r18.8 = load i64, ptr %.p18.8, align 8
  store i64 %.r18.8, ptr %.s.long..c0
  br label %.L17
.L19:
  store i64 0, ptr %.s.long..c0
  br label %.L17
.L17:
  %.r17.0 = load i64, ptr %.s.long..c0
  store i64 %.r17.0, ptr %.s.long..value
  br label %.L20
.L20:
  %.d20.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d20.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.long..value
  ret i64 %.r21.0
.L22:
  %.d22.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d22.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !1
.trap:
  call void @llvm.trap()
  unreachable
}

; function S [days:from:]
define i64 @S_days_from_(i32 %n, i32 %a) nounwind align 64 {
.entry:
  %.s.i32.n = alloca i32
  %.s.i32.a = alloca i32
  %.s.i64.v.length = alloca i64
  %.s.i64.v.count = alloca i64
  %.s.i64..to.i = alloca i64
  %.s.i64..at.i = alloca i64
  %.s.i64..fill.turns = alloca i64
  %.s.i64..fill.turn = alloca i64
  %.s.i32..new.int = alloca i32
  %.s.i1..c0.if = alloca i1
  %.s.long..c0 = alloca i64
  %.s.long..value = alloca i64
  store i32 %n, ptr %.s.i32.n
  store i32 %a, ptr %.s.i32.a
  store i64 0, ptr %.s.i64.v.length
  store i64 0, ptr %.s.i64.v.count
  store i64 0, ptr %.s.i64..to.i
  store i64 0, ptr %.s.i64..at.i
  store i64 0, ptr %.s.i64..fill.turns
  store i64 0, ptr %.s.i64..fill.turn
  store i32 0, ptr %.s.i32..new.int
  store i1 false, ptr %.s.i1..c0.if
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..value
  %.ptr.v = alloca ptr
  store ptr null, ptr %.ptr.v
  %.len.v = alloca i64
  store i64 0, ptr %.len.v
  %.mark.0 = alloca {ptr, ptr}
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.d0.0 = call {ptr, ptr} @wyve_pool_open()
  store {ptr, ptr} %.d0.0, ptr %.mark.0
  br label %.L2
.L2:
  store i64 8, ptr %.s.i64.v.length
  br label %.L3
.L3:
  %.r3.0 = load i64, ptr %.s.i64.v.length
  %.o3.1 = icmp uge i64 %.r3.0, 4611686018427387904
  br i1 %.o3.1, label %.trap, label %.go3.1
.go3.1:
  %.w3.1y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r3.0, i64 4)
  %.o3.1y = extractvalue {i64, i1} %.w3.1y, 1
  br i1 %.o3.1y, label %.trap, label %.go3.1y
.go3.1y:
  %.y3.1 = extractvalue {i64, i1} %.w3.1y, 0
  %.d3.1 = call ptr @wyve_pool_alloc_raw(i64 %.y3.1)
  store ptr %.d3.1, ptr %.ptr.v
  store i64 %.r3.0, ptr %.len.v
  br label %.L4
.L4:
  store i64 0, ptr %.s.i64.v.count
  br label %.L5
.L5:
  store i64 0, ptr %.s.i64..to.i
  br label %.L6
.L6:
  %.r6.0 = load i32, ptr %.s.i32.n
  %.r6.1 = icmp sgt i32 %.r6.0, 0
  br i1 %.r6.1, label %.L8, label %.L9
.L8:
  %.r8.0 = load i32, ptr %.s.i32.n
  %.o8.1 = icmp slt i32 %.r8.0, 0
  br i1 %.o8.1, label %.trap, label %.go8.1
.go8.1:
  %.r8.1 = zext i32 %.r8.0 to i64
  store i64 %.r8.1, ptr %.s.i64..to.i
  br label %.L7
.L9:
  br label %.L7
.L7:
  store i64 0, ptr %.s.i64..at.i
  br label %.L10
.L10:
  %.r10.0 = load i64, ptr %.s.i64..at.i
  %.r10.1 = load i64, ptr %.s.i64..to.i
  %.r10.2 = icmp ult i64 %.r10.0, %.r10.1
  br i1 %.r10.2, label %.L12, label %.L13
.L12:
  %.r12.0 = load i64, ptr %.s.i64..to.i
  %.r12.1 = icmp ule i64 %.r12.0, 67108864
  br i1 %.r12.1, label %.L14, label %.L15
.L14:
  %.r14.0 = load i32, ptr %.s.i32.a
  %.r14.1 = icmp sge i32 %.r14.0, -67108864
  br i1 %.r14.1, label %.L16, label %.L17
.L16:
  %.r16.0 = load i32, ptr %.s.i32.a
  %.r16.1 = icmp sle i32 %.r16.0, 67108864
  br i1 %.r16.1, label %.L18, label %.L19
.L18:
  %.r18.0 = load i64, ptr %.s.i64..at.i
  %.r18.1 = load i64, ptr %.s.i64..to.i
  %.r18.2 = icmp ult i64 %.r18.0, %.r18.1
  br i1 %.r18.2, label %.L20, label %.L11
.L20:
  %.r20.0 = load i64, ptr %.s.i64.v.count
  %.d20.1 = load ptr, ptr %.ptr.v
  %.z20.1 = load i64, ptr %.len.v
  %.r20.1 = add i64 %.z20.1, 0
  %.r20.2 = icmp ult i64 %.r20.0, %.r20.1
  br i1 %.r20.2, label %.L22, label %.L23
.L22:
  %.r22.0 = load i64, ptr %.s.i64..to.i
  %.r22.1 = load i64, ptr %.s.i64..at.i
  %.r22.2 = sub i64 %.r22.0, %.r22.1
  %.d22.3 = load ptr, ptr %.ptr.v
  %.z22.3 = load i64, ptr %.len.v
  %.r22.3 = add i64 %.z22.3, 0
  %.r22.4 = load i64, ptr %.s.i64.v.count
  %.r22.5 = sub i64 %.r22.3, %.r22.4
  %.r22.6 = call i64 @llvm.umin.i64(i64 %.r22.2, i64 %.r22.5)
  store i64 %.r22.6, ptr %.s.i64..fill.turns
  br label %.L24
.L24:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L25
.L25:
  %.r25.0 = load i64, ptr %.s.i64..fill.turn
  %.r25.1 = load i64, ptr %.s.i64..fill.turns
  %.r25.2 = icmp ult i64 %.r25.0, %.r25.1
  br i1 %.r25.2, label %.L26, label %.L21
.L26:
  %.r26.0 = load i32, ptr %.s.i32.a
  %.r26.1 = load i64, ptr %.s.i64..at.i
  %.o26.2 = icmp ugt i64 %.r26.1, 2147483647
  br i1 %.o26.2, label %.trap, label %.go26.2
.go26.2:
  %.r26.2 = trunc i64 %.r26.1 to i32
  %.r26.3 = add i32 %.r26.0, %.r26.2
  %.z26.4 = icmp eq i32 7, 0
  br i1 %.z26.4, label %.trap, label %.go26.4
.go26.4:
  %.m26.4 = icmp eq i32 %.r26.3, -2147483648
  %.n26.4 = icmp eq i32 7, -1
  %.o26.4 = and i1 %.m26.4, %.n26.4
  br i1 %.o26.4, label %.trap, label %.go26.4b
.go26.4b:
  %.r26.4 = srem i32 %.r26.3, 7
  store i32 %.r26.4, ptr %.s.i32..new.int
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64.v.count
  %.r27.1 = load i32, ptr %.s.i32..new.int
  %.d27.2 = load ptr, ptr %.ptr.v
  %.z27.2 = load i64, ptr %.len.v
  %.p27.2 = getelementptr inbounds i32, ptr %.d27.2, i64 %.r27.0
  store i32 %.r27.1, ptr %.p27.2, align 4
  br label %.L28
.L28:
  %.r28.0 = load i64, ptr %.s.i64.v.count
  %.r28.1 = add i64 %.r28.0, 1
  store i64 %.r28.1, ptr %.s.i64.v.count
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.i64..at.i
  %.r29.1 = add i64 %.r29.0, 1
  store i64 %.r29.1, ptr %.s.i64..at.i
  br label %.L30
.L30:
  %.r30.0 = load i64, ptr %.s.i64..fill.turn
  %.r30.1 = add i64 %.r30.0, 1
  store i64 %.r30.1, ptr %.s.i64..fill.turn
  br label %.L25, !llvm.loop !9
.L23:
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.i64..at.i
  %.r21.1 = load i64, ptr %.s.i64..to.i
  %.r21.2 = icmp ult i64 %.r21.0, %.r21.1
  br i1 %.r21.2, label %.L31, label %.L32
.L31:
  %.r31.0 = load i32, ptr %.s.i32.a
  %.r31.1 = load i64, ptr %.s.i64..at.i
  %.o31.2 = icmp ugt i64 %.r31.1, 2147483647
  br i1 %.o31.2, label %.trap, label %.go31.2
.go31.2:
  %.r31.2 = trunc i64 %.r31.1 to i32
  %.w31.3 = call {i32, i1} @llvm.sadd.with.overflow.i32(i32 %.r31.0, i32 %.r31.2)
  %.o31.3 = extractvalue {i32, i1} %.w31.3, 1
  br i1 %.o31.3, label %.trap, label %.go31.3
.go31.3:
  %.r31.3 = extractvalue {i32, i1} %.w31.3, 0
  %.z31.4 = icmp eq i32 7, 0
  br i1 %.z31.4, label %.trap, label %.go31.4
.go31.4:
  %.m31.4 = icmp eq i32 %.r31.3, -2147483648
  %.n31.4 = icmp eq i32 7, -1
  %.o31.4 = and i1 %.m31.4, %.n31.4
  br i1 %.o31.4, label %.trap, label %.go31.4b
.go31.4b:
  %.r31.4 = srem i32 %.r31.3, 7
  store i32 %.r31.4, ptr %.s.i32..new.int
  br label %.L33
.L33:
  %.a33.0 = load i64, ptr %.s.i64.v.count
  %.b33.0 = load i64, ptr %.s.i64..at.i
  %.c33.0 = icmp ule i64 %.a33.0, %.b33.0
  call void @llvm.assume(i1 %.c33.0)
  br label %.L34
.L34:
  %.r34.0 = load i64, ptr %.s.i64.v.count
  %.d34.1 = load ptr, ptr %.ptr.v
  %.z34.1 = load i64, ptr %.len.v
  %.r34.1 = add i64 %.z34.1, 0
  %.r34.2 = icmp uge i64 %.r34.0, %.r34.1
  br i1 %.r34.2, label %.L36, label %.L37
.L36:
  %.d36.0 = load ptr, ptr %.ptr.v
  %.z36.0 = load i64, ptr %.len.v
  %.r36.0 = add i64 %.z36.0, 0
  %.w36.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r36.0, i64 2)
  %.o36.1 = extractvalue {i64, i1} %.w36.1, 1
  br i1 %.o36.1, label %.trap, label %.go36.1
.go36.1:
  %.r36.1 = extractvalue {i64, i1} %.w36.1, 0
  %.w36.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r36.1, i64 8)
  %.o36.2 = extractvalue {i64, i1} %.w36.2, 1
  br i1 %.o36.2, label %.trap, label %.go36.2
.go36.2:
  %.r36.2 = extractvalue {i64, i1} %.w36.2, 0
  store i64 %.r36.2, ptr %.s.i64.v.length
  br label %.L38
.L38:
  %.n38.0 = load i64, ptr %.s.i64.v.length
  %.o38.0 = icmp uge i64 %.n38.0, 4611686018427387904
  br i1 %.o38.0, label %.trap, label %.go38.0
.go38.0:
  %.h38.0 = load i64, ptr %.len.v
  %.u38.0 = icmp ugt i64 %.h38.0, %.n38.0
  br i1 %.u38.0, label %.trap, label %.go38.0u
.go38.0u:
  %.f38.0 = load ptr, ptr %.ptr.v
  %.w38.0 = icmp eq ptr %.f38.0, null
  br i1 %.w38.0, label %.trap, label %.go38.0w
.go38.0w:
  %.w38.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n38.0, i64 4)
  %.o38.0y = extractvalue {i64, i1} %.w38.0y, 1
  br i1 %.o38.0y, label %.trap, label %.go38.0y
.go38.0y:
  %.y38.0 = extractvalue {i64, i1} %.w38.0y, 0
  %.g38.0 = mul i64 %.h38.0, 4
  %.d38.0 = call ptr @wyve_pool_stretch(ptr %.f38.0, i64 %.g38.0, i64 %.y38.0, i1 true)
  store ptr %.d38.0, ptr %.ptr.v
  store i64 %.n38.0, ptr %.len.v
  br label %.L39
.L39:
  %.r39.0 = load i64, ptr %.s.i64.v.count
  %.r39.1 = load i32, ptr %.s.i32..new.int
  %.d39.2 = load ptr, ptr %.ptr.v
  %.z39.2 = load i64, ptr %.len.v
  %.o39.2 = icmp uge i64 %.r39.0, %.z39.2
  br i1 %.o39.2, label %.trap, label %.go39.2
.go39.2:
  %.p39.2 = getelementptr inbounds i32, ptr %.d39.2, i64 %.r39.0
  store i32 %.r39.1, ptr %.p39.2, align 4
  br label %.L35
.L37:
  %.r37.0 = load i64, ptr %.s.i64.v.count
  %.r37.1 = load i32, ptr %.s.i32..new.int
  %.d37.2 = load ptr, ptr %.ptr.v
  %.z37.2 = load i64, ptr %.len.v
  %.o37.2 = icmp uge i64 %.r37.0, %.z37.2
  br i1 %.o37.2, label %.trap, label %.go37.2
.go37.2:
  %.p37.2 = getelementptr inbounds i32, ptr %.d37.2, i64 %.r37.0
  store i32 %.r37.1, ptr %.p37.2, align 4
  br label %.L35
.L35:
  %.r35.0 = load i64, ptr %.s.i64.v.count
  %.r35.1 = add i64 %.r35.0, 1
  store i64 %.r35.1, ptr %.s.i64.v.count
  br label %.L40
.L40:
  %.r40.0 = load i64, ptr %.s.i64..at.i
  %.r40.1 = add i64 %.r40.0, 1
  store i64 %.r40.1, ptr %.s.i64..at.i
  br label %.L18, !llvm.loop !10
.L32:
  br label %.L18, !llvm.loop !11
.L19:
  br label %.L11
.L17:
  br label %.L11
.L15:
  br label %.L11
.L13:
  br label %.L11
.L11:
  %.r11.0 = load i64, ptr %.s.i64..at.i
  %.r11.1 = load i64, ptr %.s.i64..to.i
  %.r11.2 = icmp ult i64 %.r11.0, %.r11.1
  br i1 %.r11.2, label %.L42, label %.L41
.L42:
  %.r42.0 = load i32, ptr %.s.i32.a
  %.r42.1 = load i64, ptr %.s.i64..at.i
  %.o42.2 = icmp ugt i64 %.r42.1, 2147483647
  br i1 %.o42.2, label %.trap, label %.go42.2
.go42.2:
  %.r42.2 = trunc i64 %.r42.1 to i32
  %.w42.3 = call {i32, i1} @llvm.sadd.with.overflow.i32(i32 %.r42.0, i32 %.r42.2)
  %.o42.3 = extractvalue {i32, i1} %.w42.3, 1
  br i1 %.o42.3, label %.trap, label %.go42.3
.go42.3:
  %.r42.3 = extractvalue {i32, i1} %.w42.3, 0
  %.z42.4 = icmp eq i32 7, 0
  br i1 %.z42.4, label %.trap, label %.go42.4
.go42.4:
  %.m42.4 = icmp eq i32 %.r42.3, -2147483648
  %.n42.4 = icmp eq i32 7, -1
  %.o42.4 = and i1 %.m42.4, %.n42.4
  br i1 %.o42.4, label %.trap, label %.go42.4b
.go42.4b:
  %.r42.4 = srem i32 %.r42.3, 7
  store i32 %.r42.4, ptr %.s.i32..new.int
  br label %.L43
.L43:
  %.a43.0 = load i64, ptr %.s.i64.v.count
  %.b43.0 = load i64, ptr %.s.i64..at.i
  %.c43.0 = icmp ule i64 %.a43.0, %.b43.0
  call void @llvm.assume(i1 %.c43.0)
  br label %.L44
.L44:
  %.r44.0 = load i64, ptr %.s.i64.v.count
  %.d44.1 = load ptr, ptr %.ptr.v
  %.z44.1 = load i64, ptr %.len.v
  %.r44.1 = add i64 %.z44.1, 0
  %.r44.2 = icmp uge i64 %.r44.0, %.r44.1
  br i1 %.r44.2, label %.L46, label %.L47
.L46:
  %.d46.0 = load ptr, ptr %.ptr.v
  %.z46.0 = load i64, ptr %.len.v
  %.r46.0 = add i64 %.z46.0, 0
  %.w46.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r46.0, i64 2)
  %.o46.1 = extractvalue {i64, i1} %.w46.1, 1
  br i1 %.o46.1, label %.trap, label %.go46.1
.go46.1:
  %.r46.1 = extractvalue {i64, i1} %.w46.1, 0
  %.w46.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r46.1, i64 8)
  %.o46.2 = extractvalue {i64, i1} %.w46.2, 1
  br i1 %.o46.2, label %.trap, label %.go46.2
.go46.2:
  %.r46.2 = extractvalue {i64, i1} %.w46.2, 0
  store i64 %.r46.2, ptr %.s.i64.v.length
  br label %.L48
.L48:
  %.n48.0 = load i64, ptr %.s.i64.v.length
  %.o48.0 = icmp uge i64 %.n48.0, 4611686018427387904
  br i1 %.o48.0, label %.trap, label %.go48.0
.go48.0:
  %.h48.0 = load i64, ptr %.len.v
  %.u48.0 = icmp ugt i64 %.h48.0, %.n48.0
  br i1 %.u48.0, label %.trap, label %.go48.0u
.go48.0u:
  %.f48.0 = load ptr, ptr %.ptr.v
  %.w48.0 = icmp eq ptr %.f48.0, null
  br i1 %.w48.0, label %.trap, label %.go48.0w
.go48.0w:
  %.w48.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n48.0, i64 4)
  %.o48.0y = extractvalue {i64, i1} %.w48.0y, 1
  br i1 %.o48.0y, label %.trap, label %.go48.0y
.go48.0y:
  %.y48.0 = extractvalue {i64, i1} %.w48.0y, 0
  %.g48.0 = mul i64 %.h48.0, 4
  %.d48.0 = call ptr @wyve_pool_stretch(ptr %.f48.0, i64 %.g48.0, i64 %.y48.0, i1 true)
  store ptr %.d48.0, ptr %.ptr.v
  store i64 %.n48.0, ptr %.len.v
  br label %.L49
.L49:
  %.r49.0 = load i64, ptr %.s.i64.v.count
  %.r49.1 = load i32, ptr %.s.i32..new.int
  %.d49.2 = load ptr, ptr %.ptr.v
  %.z49.2 = load i64, ptr %.len.v
  %.o49.2 = icmp uge i64 %.r49.0, %.z49.2
  br i1 %.o49.2, label %.trap, label %.go49.2
.go49.2:
  %.p49.2 = getelementptr inbounds i32, ptr %.d49.2, i64 %.r49.0
  store i32 %.r49.1, ptr %.p49.2, align 4
  br label %.L45
.L47:
  %.r47.0 = load i64, ptr %.s.i64.v.count
  %.r47.1 = load i32, ptr %.s.i32..new.int
  %.d47.2 = load ptr, ptr %.ptr.v
  %.z47.2 = load i64, ptr %.len.v
  %.o47.2 = icmp uge i64 %.r47.0, %.z47.2
  br i1 %.o47.2, label %.trap, label %.go47.2
.go47.2:
  %.p47.2 = getelementptr inbounds i32, ptr %.d47.2, i64 %.r47.0
  store i32 %.r47.1, ptr %.p47.2, align 4
  br label %.L45
.L45:
  %.r45.0 = load i64, ptr %.s.i64.v.count
  %.r45.1 = add i64 %.r45.0, 1
  store i64 %.r45.1, ptr %.s.i64.v.count
  br label %.L50
.L50:
  %.r50.0 = load i64, ptr %.s.i64..at.i
  %.r50.1 = add i64 %.r50.0, 1
  store i64 %.r50.1, ptr %.s.i64..at.i
  br label %.L11, !llvm.loop !12
.L41:
  %.r41.0 = load i64, ptr %.s.i64.v.count
  %.r41.1 = icmp ugt i64 %.r41.0, 0
  store i1 %.r41.1, ptr %.s.i1..c0.if
  br label %.L51
.L51:
  %.r51.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r51.0, label %.L53, label %.L54
.L53:
  %.r53.0 = load i64, ptr %.s.i64.v.count
  %.r53.1 = sub i64 %.r53.0, 1
  %.r53.2 = load i64, ptr %.s.i64.v.count
  %.r53.3 = sub i64 %.r53.2, 1
  %.r53.4 = load i64, ptr %.s.i64.v.count
  %.o53.5 = icmp ult i64 %.r53.4, 1
  br i1 %.o53.5, label %.trap, label %.go53.5
.go53.5:
  %.r53.5 = sub nuw i64 %.r53.4, 1
  %.o53.6 = icmp uge i64 %.r53.5, %.r53.2
  br i1 %.o53.6, label %.trap, label %.go53.6
.go53.6:
  %.r53.6 = sub nuw i64 %.r53.3, %.r53.5
  %.o53.7 = icmp uge i64 %.r53.6, %.r53.0
  br i1 %.o53.7, label %.trap, label %.go53.7
.go53.7:
  %.r53.7 = sub nuw i64 %.r53.1, %.r53.6
  %.d53.8 = load ptr, ptr %.ptr.v
  %.z53.8 = load i64, ptr %.len.v
  %.o53.8 = icmp uge i64 %.r53.7, %.z53.8
  br i1 %.o53.8, label %.trap, label %.go53.8
.go53.8:
  %.p53.8 = getelementptr inbounds i32, ptr %.d53.8, i64 %.r53.7
  %.r53.8 = load i32, ptr %.p53.8, align 4
  %.r53.9 = sext i32 %.r53.8 to i64
  store i64 %.r53.9, ptr %.s.long..c0
  br label %.L52
.L54:
  store i64 0, ptr %.s.long..c0
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.long..c0
  store i64 %.r52.0, ptr %.s.long..value
  br label %.L55
.L55:
  %.d55.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d55.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L56
.L56:
  %.r56.0 = load i64, ptr %.s.long..value
  ret i64 %.r56.0
.L57:
  %.d57.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d57.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !13
.trap:
  call void @llvm.trap()
  unreachable
}

; function S [buckets:]
define i64 @S_buckets_(i64 %n) nounwind {
.entry:
  %.cpu = load i32, ptr getelementptr inbounds (i8, ptr @__cpu_model, i64 12), align 4
  %.both = and i32 %.cpu, 197632
  %.has = icmp eq i32 %.both, 197632
  br i1 %.has, label %.wide, label %.plain
.wide:
  %.w = tail call i64 @S_buckets_.wide(i64 %n)
  ret i64 %.w
.plain:
  %.p = tail call i64 @S_buckets_.plain(i64 %n)
  ret i64 %.p
}

define internal i64 @S_buckets_.wide(i64 %n) nounwind noinline "target-features"="+avx2,+bmi,+bmi2" align 64 {
.entry:
  %.s.i64.n = alloca i64
  %.s.i64.v.length = alloca i64
  %.s.i64.v.count = alloca i64
  %.s.i64.i = alloca i64
  %.s.i64..fill.turns = alloca i64
  %.s.i64..fill.turn = alloca i64
  %.s.i64..new.Wyve$UInteger = alloca i64
  %.s.i1..c0.if = alloca i1
  %.s.long..c0 = alloca i64
  %.s.long..value = alloca i64
  store i64 %n, ptr %.s.i64.n
  store i64 0, ptr %.s.i64.v.length
  store i64 0, ptr %.s.i64.v.count
  store i64 0, ptr %.s.i64.i
  store i64 0, ptr %.s.i64..fill.turns
  store i64 0, ptr %.s.i64..fill.turn
  store i64 0, ptr %.s.i64..new.Wyve$UInteger
  store i1 false, ptr %.s.i1..c0.if
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..value
  %.ptr.v = alloca ptr
  store ptr null, ptr %.ptr.v
  %.len.v = alloca i64
  store i64 0, ptr %.len.v
  %.mark.0 = alloca {ptr, ptr}
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.d0.0 = call {ptr, ptr} @wyve_pool_open()
  store {ptr, ptr} %.d0.0, ptr %.mark.0
  br label %.L2
.L2:
  store i64 8, ptr %.s.i64.v.length
  br label %.L3
.L3:
  %.r3.0 = load i64, ptr %.s.i64.v.length
  %.o3.1 = icmp uge i64 %.r3.0, 4611686018427387904
  br i1 %.o3.1, label %.trap, label %.go3.1
.go3.1:
  %.w3.1y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r3.0, i64 8)
  %.o3.1y = extractvalue {i64, i1} %.w3.1y, 1
  br i1 %.o3.1y, label %.trap, label %.go3.1y
.go3.1y:
  %.y3.1 = extractvalue {i64, i1} %.w3.1y, 0
  %.d3.1 = call ptr @wyve_pool_alloc_raw(i64 %.y3.1)
  store ptr %.d3.1, ptr %.ptr.v
  store i64 %.r3.0, ptr %.len.v
  br label %.L4
.L4:
  store i64 0, ptr %.s.i64.v.count
  br label %.L5
.L5:
  store i64 0, ptr %.s.i64.i
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.i64.i
  %.r6.1 = load i64, ptr %.s.i64.n
  %.r6.2 = icmp ult i64 %.r6.0, %.r6.1
  br i1 %.r6.2, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.n
  %.r8.1 = icmp ule i64 %.r8.0, 67108864
  br i1 %.r8.1, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.i64.i
  %.r10.1 = load i64, ptr %.s.i64.n
  %.r10.2 = icmp ult i64 %.r10.0, %.r10.1
  br i1 %.r10.2, label %.L12, label %.L7
.L12:
  %.r12.0 = load i64, ptr %.s.i64.v.count
  %.d12.1 = load ptr, ptr %.ptr.v
  %.z12.1 = load i64, ptr %.len.v
  %.r12.1 = add i64 %.z12.1, 0
  %.r12.2 = icmp ult i64 %.r12.0, %.r12.1
  br i1 %.r12.2, label %.L14, label %.L15
.L14:
  %.r14.0 = load i64, ptr %.s.i64.n
  %.r14.1 = load i64, ptr %.s.i64.i
  %.r14.2 = sub i64 %.r14.0, %.r14.1
  %.d14.3 = load ptr, ptr %.ptr.v
  %.z14.3 = load i64, ptr %.len.v
  %.r14.3 = add i64 %.z14.3, 0
  %.r14.4 = load i64, ptr %.s.i64.v.count
  %.r14.5 = sub i64 %.r14.3, %.r14.4
  %.r14.6 = call i64 @llvm.umin.i64(i64 %.r14.2, i64 %.r14.5)
  store i64 %.r14.6, ptr %.s.i64..fill.turns
  br label %.L16
.L16:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L17
.L17:
  %.r17.0 = load i64, ptr %.s.i64..fill.turn
  %.r17.1 = load i64, ptr %.s.i64..fill.turns
  %.r17.2 = icmp ult i64 %.r17.0, %.r17.1
  br i1 %.r17.2, label %.L18, label %.L13
.L18:
  %.r18.0 = load i64, ptr %.s.i64.i
  %.r18.1 = select i1 true, i64 %.r18.0, i64 %.r18.0
  %.z18.2 = icmp eq i64 60, 0
  br i1 %.z18.2, label %.trap, label %.go18.2
.go18.2:
  %.r18.2 = call i64 @wyve_near_urem_short(i64 %.r18.1, i64 60)
  store i64 %.r18.2, ptr %.s.i64..new.Wyve$UInteger
  br label %.L19
.L19:
  %.r19.0 = load i64, ptr %.s.i64.v.count
  %.r19.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d19.2 = load ptr, ptr %.ptr.v
  %.z19.2 = load i64, ptr %.len.v
  %.p19.2 = getelementptr inbounds i64, ptr %.d19.2, i64 %.r19.0
  store i64 %.r19.1, ptr %.p19.2, align 8
  br label %.L20
.L20:
  %.r20.0 = load i64, ptr %.s.i64.v.count
  %.r20.1 = add i64 %.r20.0, 1
  store i64 %.r20.1, ptr %.s.i64.v.count
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.i64.i
  %.r21.1 = add i64 %.r21.0, 1
  store i64 %.r21.1, ptr %.s.i64.i
  br label %.L22
.L22:
  %.r22.0 = load i64, ptr %.s.i64..fill.turn
  %.r22.1 = add i64 %.r22.0, 1
  store i64 %.r22.1, ptr %.s.i64..fill.turn
  br label %.L17, !llvm.loop !21
.L15:
  br label %.L13
.L13:
  %.r13.0 = load i64, ptr %.s.i64.i
  %.r13.1 = load i64, ptr %.s.i64.n
  %.r13.2 = icmp ult i64 %.r13.0, %.r13.1
  br i1 %.r13.2, label %.L23, label %.L24
.L23:
  %.r23.0 = load i64, ptr %.s.i64.i
  %.z23.1 = icmp eq i64 60, 0
  br i1 %.z23.1, label %.trap, label %.go23.1
.go23.1:
  %.r23.1 = urem i64 %.r23.0, 60
  store i64 %.r23.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L25
.L25:
  %.a25.0 = load i64, ptr %.s.i64.v.count
  %.b25.0 = load i64, ptr %.s.i64.i
  %.c25.0 = icmp ule i64 %.a25.0, %.b25.0
  call void @llvm.assume(i1 %.c25.0)
  br label %.L26
.L26:
  %.r26.0 = load i64, ptr %.s.i64.v.count
  %.d26.1 = load ptr, ptr %.ptr.v
  %.z26.1 = load i64, ptr %.len.v
  %.r26.1 = add i64 %.z26.1, 0
  %.r26.2 = icmp uge i64 %.r26.0, %.r26.1
  br i1 %.r26.2, label %.L28, label %.L29
.L28:
  %.d28.0 = load ptr, ptr %.ptr.v
  %.z28.0 = load i64, ptr %.len.v
  %.r28.0 = add i64 %.z28.0, 0
  %.w28.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r28.0, i64 2)
  %.o28.1 = extractvalue {i64, i1} %.w28.1, 1
  br i1 %.o28.1, label %.trap, label %.go28.1
.go28.1:
  %.r28.1 = extractvalue {i64, i1} %.w28.1, 0
  %.w28.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r28.1, i64 8)
  %.o28.2 = extractvalue {i64, i1} %.w28.2, 1
  br i1 %.o28.2, label %.trap, label %.go28.2
.go28.2:
  %.r28.2 = extractvalue {i64, i1} %.w28.2, 0
  store i64 %.r28.2, ptr %.s.i64.v.length
  br label %.L30
.L30:
  %.n30.0 = load i64, ptr %.s.i64.v.length
  %.o30.0 = icmp uge i64 %.n30.0, 4611686018427387904
  br i1 %.o30.0, label %.trap, label %.go30.0
.go30.0:
  %.h30.0 = load i64, ptr %.len.v
  %.u30.0 = icmp ugt i64 %.h30.0, %.n30.0
  br i1 %.u30.0, label %.trap, label %.go30.0u
.go30.0u:
  %.f30.0 = load ptr, ptr %.ptr.v
  %.w30.0 = icmp eq ptr %.f30.0, null
  br i1 %.w30.0, label %.trap, label %.go30.0w
.go30.0w:
  %.w30.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n30.0, i64 8)
  %.o30.0y = extractvalue {i64, i1} %.w30.0y, 1
  br i1 %.o30.0y, label %.trap, label %.go30.0y
.go30.0y:
  %.y30.0 = extractvalue {i64, i1} %.w30.0y, 0
  %.g30.0 = mul i64 %.h30.0, 8
  %.d30.0 = call ptr @wyve_pool_stretch(ptr %.f30.0, i64 %.g30.0, i64 %.y30.0, i1 true)
  store ptr %.d30.0, ptr %.ptr.v
  store i64 %.n30.0, ptr %.len.v
  br label %.L31
.L31:
  %.r31.0 = load i64, ptr %.s.i64.v.count
  %.r31.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d31.2 = load ptr, ptr %.ptr.v
  %.z31.2 = load i64, ptr %.len.v
  %.o31.2 = icmp uge i64 %.r31.0, %.z31.2
  br i1 %.o31.2, label %.trap, label %.go31.2
.go31.2:
  %.p31.2 = getelementptr inbounds i64, ptr %.d31.2, i64 %.r31.0
  store i64 %.r31.1, ptr %.p31.2, align 8
  br label %.L27
.L29:
  %.r29.0 = load i64, ptr %.s.i64.v.count
  %.r29.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d29.2 = load ptr, ptr %.ptr.v
  %.z29.2 = load i64, ptr %.len.v
  %.o29.2 = icmp uge i64 %.r29.0, %.z29.2
  br i1 %.o29.2, label %.trap, label %.go29.2
.go29.2:
  %.p29.2 = getelementptr inbounds i64, ptr %.d29.2, i64 %.r29.0
  store i64 %.r29.1, ptr %.p29.2, align 8
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64.v.count
  %.r27.1 = add i64 %.r27.0, 1
  store i64 %.r27.1, ptr %.s.i64.v.count
  br label %.L32
.L32:
  %.r32.0 = load i64, ptr %.s.i64.i
  %.r32.1 = add i64 %.r32.0, 1
  store i64 %.r32.1, ptr %.s.i64.i
  br label %.L10, !llvm.loop !22
.L24:
  br label %.L10, !llvm.loop !23
.L11:
  br label %.L7
.L9:
  br label %.L7
.L7:
  %.r7.0 = load i64, ptr %.s.i64.i
  %.r7.1 = load i64, ptr %.s.i64.n
  %.r7.2 = icmp ult i64 %.r7.0, %.r7.1
  br i1 %.r7.2, label %.L34, label %.L35
.L34:
  %.r34.0 = load i64, ptr %.s.i64.n
  %.r34.1 = icmp ule i64 %.r34.0, 72057594037927936
  br i1 %.r34.1, label %.L36, label %.L37
.L36:
  %.r36.0 = load i64, ptr %.s.i64.i
  %.r36.1 = load i64, ptr %.s.i64.n
  %.r36.2 = icmp ult i64 %.r36.0, %.r36.1
  br i1 %.r36.2, label %.L38, label %.L33
.L38:
  %.r38.0 = load i64, ptr %.s.i64.v.count
  %.d38.1 = load ptr, ptr %.ptr.v
  %.z38.1 = load i64, ptr %.len.v
  %.r38.1 = add i64 %.z38.1, 0
  %.r38.2 = icmp ult i64 %.r38.0, %.r38.1
  br i1 %.r38.2, label %.L40, label %.L41
.L40:
  %.r40.0 = load i64, ptr %.s.i64.n
  %.r40.1 = load i64, ptr %.s.i64.i
  %.r40.2 = sub i64 %.r40.0, %.r40.1
  %.d40.3 = load ptr, ptr %.ptr.v
  %.z40.3 = load i64, ptr %.len.v
  %.r40.3 = add i64 %.z40.3, 0
  %.r40.4 = load i64, ptr %.s.i64.v.count
  %.r40.5 = sub i64 %.r40.3, %.r40.4
  %.r40.6 = call i64 @llvm.umin.i64(i64 %.r40.2, i64 %.r40.5)
  store i64 %.r40.6, ptr %.s.i64..fill.turns
  br label %.L42
.L42:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L43
.L43:
  %.r43.0 = load i64, ptr %.s.i64..fill.turn
  %.r43.1 = load i64, ptr %.s.i64..fill.turns
  %.r43.2 = icmp ult i64 %.r43.0, %.r43.1
  br i1 %.r43.2, label %.L44, label %.L39
.L44:
  %.r44.0 = load i64, ptr %.s.i64.i
  %.z44.1 = icmp eq i64 60, 0
  br i1 %.z44.1, label %.trap, label %.go44.1
.go44.1:
  %.r44.1 = urem i64 %.r44.0, 60
  store i64 %.r44.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L45
.L45:
  %.r45.0 = load i64, ptr %.s.i64.v.count
  %.r45.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d45.2 = load ptr, ptr %.ptr.v
  %.z45.2 = load i64, ptr %.len.v
  %.p45.2 = getelementptr inbounds i64, ptr %.d45.2, i64 %.r45.0
  store i64 %.r45.1, ptr %.p45.2, align 8
  br label %.L46
.L46:
  %.r46.0 = load i64, ptr %.s.i64.v.count
  %.r46.1 = add i64 %.r46.0, 1
  store i64 %.r46.1, ptr %.s.i64.v.count
  br label %.L47
.L47:
  %.r47.0 = load i64, ptr %.s.i64.i
  %.r47.1 = add i64 %.r47.0, 1
  store i64 %.r47.1, ptr %.s.i64.i
  br label %.L48
.L48:
  %.r48.0 = load i64, ptr %.s.i64..fill.turn
  %.r48.1 = add i64 %.r48.0, 1
  store i64 %.r48.1, ptr %.s.i64..fill.turn
  br label %.L43, !llvm.loop !24
.L41:
  br label %.L39
.L39:
  %.r39.0 = load i64, ptr %.s.i64.i
  %.r39.1 = load i64, ptr %.s.i64.n
  %.r39.2 = icmp ult i64 %.r39.0, %.r39.1
  br i1 %.r39.2, label %.L49, label %.L50
.L49:
  %.r49.0 = load i64, ptr %.s.i64.i
  %.z49.1 = icmp eq i64 60, 0
  br i1 %.z49.1, label %.trap, label %.go49.1
.go49.1:
  %.r49.1 = urem i64 %.r49.0, 60
  store i64 %.r49.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L51
.L51:
  %.a51.0 = load i64, ptr %.s.i64.v.count
  %.b51.0 = load i64, ptr %.s.i64.i
  %.c51.0 = icmp ule i64 %.a51.0, %.b51.0
  call void @llvm.assume(i1 %.c51.0)
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.i64.v.count
  %.d52.1 = load ptr, ptr %.ptr.v
  %.z52.1 = load i64, ptr %.len.v
  %.r52.1 = add i64 %.z52.1, 0
  %.r52.2 = icmp uge i64 %.r52.0, %.r52.1
  br i1 %.r52.2, label %.L54, label %.L55
.L54:
  %.d54.0 = load ptr, ptr %.ptr.v
  %.z54.0 = load i64, ptr %.len.v
  %.r54.0 = add i64 %.z54.0, 0
  %.w54.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r54.0, i64 2)
  %.o54.1 = extractvalue {i64, i1} %.w54.1, 1
  br i1 %.o54.1, label %.trap, label %.go54.1
.go54.1:
  %.r54.1 = extractvalue {i64, i1} %.w54.1, 0
  %.w54.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r54.1, i64 8)
  %.o54.2 = extractvalue {i64, i1} %.w54.2, 1
  br i1 %.o54.2, label %.trap, label %.go54.2
.go54.2:
  %.r54.2 = extractvalue {i64, i1} %.w54.2, 0
  store i64 %.r54.2, ptr %.s.i64.v.length
  br label %.L56
.L56:
  %.n56.0 = load i64, ptr %.s.i64.v.length
  %.o56.0 = icmp uge i64 %.n56.0, 4611686018427387904
  br i1 %.o56.0, label %.trap, label %.go56.0
.go56.0:
  %.h56.0 = load i64, ptr %.len.v
  %.u56.0 = icmp ugt i64 %.h56.0, %.n56.0
  br i1 %.u56.0, label %.trap, label %.go56.0u
.go56.0u:
  %.f56.0 = load ptr, ptr %.ptr.v
  %.w56.0 = icmp eq ptr %.f56.0, null
  br i1 %.w56.0, label %.trap, label %.go56.0w
.go56.0w:
  %.w56.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n56.0, i64 8)
  %.o56.0y = extractvalue {i64, i1} %.w56.0y, 1
  br i1 %.o56.0y, label %.trap, label %.go56.0y
.go56.0y:
  %.y56.0 = extractvalue {i64, i1} %.w56.0y, 0
  %.g56.0 = mul i64 %.h56.0, 8
  %.d56.0 = call ptr @wyve_pool_stretch(ptr %.f56.0, i64 %.g56.0, i64 %.y56.0, i1 true)
  store ptr %.d56.0, ptr %.ptr.v
  store i64 %.n56.0, ptr %.len.v
  br label %.L57
.L57:
  %.r57.0 = load i64, ptr %.s.i64.v.count
  %.r57.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d57.2 = load ptr, ptr %.ptr.v
  %.z57.2 = load i64, ptr %.len.v
  %.o57.2 = icmp uge i64 %.r57.0, %.z57.2
  br i1 %.o57.2, label %.trap, label %.go57.2
.go57.2:
  %.p57.2 = getelementptr inbounds i64, ptr %.d57.2, i64 %.r57.0
  store i64 %.r57.1, ptr %.p57.2, align 8
  br label %.L53
.L55:
  %.r55.0 = load i64, ptr %.s.i64.v.count
  %.r55.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d55.2 = load ptr, ptr %.ptr.v
  %.z55.2 = load i64, ptr %.len.v
  %.o55.2 = icmp uge i64 %.r55.0, %.z55.2
  br i1 %.o55.2, label %.trap, label %.go55.2
.go55.2:
  %.p55.2 = getelementptr inbounds i64, ptr %.d55.2, i64 %.r55.0
  store i64 %.r55.1, ptr %.p55.2, align 8
  br label %.L53
.L53:
  %.r53.0 = load i64, ptr %.s.i64.v.count
  %.r53.1 = add i64 %.r53.0, 1
  store i64 %.r53.1, ptr %.s.i64.v.count
  br label %.L58
.L58:
  %.r58.0 = load i64, ptr %.s.i64.i
  %.r58.1 = add i64 %.r58.0, 1
  store i64 %.r58.1, ptr %.s.i64.i
  br label %.L36, !llvm.loop !25
.L50:
  br label %.L36, !llvm.loop !26
.L37:
  br label %.L33
.L35:
  br label %.L33
.L33:
  %.r33.0 = load i64, ptr %.s.i64.i
  %.r33.1 = load i64, ptr %.s.i64.n
  %.r33.2 = icmp ult i64 %.r33.0, %.r33.1
  br i1 %.r33.2, label %.L60, label %.L59
.L60:
  %.r60.0 = load i64, ptr %.s.i64.i
  %.z60.1 = icmp eq i64 60, 0
  br i1 %.z60.1, label %.trap, label %.go60.1
.go60.1:
  %.r60.1 = urem i64 %.r60.0, 60
  store i64 %.r60.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L61
.L61:
  %.a61.0 = load i64, ptr %.s.i64.v.count
  %.b61.0 = load i64, ptr %.s.i64.i
  %.c61.0 = icmp ule i64 %.a61.0, %.b61.0
  call void @llvm.assume(i1 %.c61.0)
  br label %.L62
.L62:
  %.r62.0 = load i64, ptr %.s.i64.v.count
  %.d62.1 = load ptr, ptr %.ptr.v
  %.z62.1 = load i64, ptr %.len.v
  %.r62.1 = add i64 %.z62.1, 0
  %.r62.2 = icmp uge i64 %.r62.0, %.r62.1
  br i1 %.r62.2, label %.L64, label %.L65
.L64:
  %.d64.0 = load ptr, ptr %.ptr.v
  %.z64.0 = load i64, ptr %.len.v
  %.r64.0 = add i64 %.z64.0, 0
  %.w64.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r64.0, i64 2)
  %.o64.1 = extractvalue {i64, i1} %.w64.1, 1
  br i1 %.o64.1, label %.trap, label %.go64.1
.go64.1:
  %.r64.1 = extractvalue {i64, i1} %.w64.1, 0
  %.w64.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r64.1, i64 8)
  %.o64.2 = extractvalue {i64, i1} %.w64.2, 1
  br i1 %.o64.2, label %.trap, label %.go64.2
.go64.2:
  %.r64.2 = extractvalue {i64, i1} %.w64.2, 0
  store i64 %.r64.2, ptr %.s.i64.v.length
  br label %.L66
.L66:
  %.n66.0 = load i64, ptr %.s.i64.v.length
  %.o66.0 = icmp uge i64 %.n66.0, 4611686018427387904
  br i1 %.o66.0, label %.trap, label %.go66.0
.go66.0:
  %.h66.0 = load i64, ptr %.len.v
  %.u66.0 = icmp ugt i64 %.h66.0, %.n66.0
  br i1 %.u66.0, label %.trap, label %.go66.0u
.go66.0u:
  %.f66.0 = load ptr, ptr %.ptr.v
  %.w66.0 = icmp eq ptr %.f66.0, null
  br i1 %.w66.0, label %.trap, label %.go66.0w
.go66.0w:
  %.w66.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n66.0, i64 8)
  %.o66.0y = extractvalue {i64, i1} %.w66.0y, 1
  br i1 %.o66.0y, label %.trap, label %.go66.0y
.go66.0y:
  %.y66.0 = extractvalue {i64, i1} %.w66.0y, 0
  %.g66.0 = mul i64 %.h66.0, 8
  %.d66.0 = call ptr @wyve_pool_stretch(ptr %.f66.0, i64 %.g66.0, i64 %.y66.0, i1 true)
  store ptr %.d66.0, ptr %.ptr.v
  store i64 %.n66.0, ptr %.len.v
  br label %.L67
.L67:
  %.r67.0 = load i64, ptr %.s.i64.v.count
  %.r67.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d67.2 = load ptr, ptr %.ptr.v
  %.z67.2 = load i64, ptr %.len.v
  %.o67.2 = icmp uge i64 %.r67.0, %.z67.2
  br i1 %.o67.2, label %.trap, label %.go67.2
.go67.2:
  %.p67.2 = getelementptr inbounds i64, ptr %.d67.2, i64 %.r67.0
  store i64 %.r67.1, ptr %.p67.2, align 8
  br label %.L63
.L65:
  %.r65.0 = load i64, ptr %.s.i64.v.count
  %.r65.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d65.2 = load ptr, ptr %.ptr.v
  %.z65.2 = load i64, ptr %.len.v
  %.o65.2 = icmp uge i64 %.r65.0, %.z65.2
  br i1 %.o65.2, label %.trap, label %.go65.2
.go65.2:
  %.p65.2 = getelementptr inbounds i64, ptr %.d65.2, i64 %.r65.0
  store i64 %.r65.1, ptr %.p65.2, align 8
  br label %.L63
.L63:
  %.r63.0 = load i64, ptr %.s.i64.v.count
  %.r63.1 = add i64 %.r63.0, 1
  store i64 %.r63.1, ptr %.s.i64.v.count
  br label %.L68
.L68:
  %.r68.0 = load i64, ptr %.s.i64.i
  %.r68.1 = add i64 %.r68.0, 1
  store i64 %.r68.1, ptr %.s.i64.i
  br label %.L33, !llvm.loop !27
.L59:
  %.r59.0 = load i64, ptr %.s.i64.v.count
  %.r59.1 = icmp ugt i64 %.r59.0, 0
  store i1 %.r59.1, ptr %.s.i1..c0.if
  br label %.L69
.L69:
  %.r69.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r69.0, label %.L71, label %.L72
.L71:
  %.r71.0 = load i64, ptr %.s.i64.v.count
  %.r71.1 = sub i64 %.r71.0, 1
  %.r71.2 = load i64, ptr %.s.i64.v.count
  %.r71.3 = sub i64 %.r71.2, 1
  %.r71.4 = load i64, ptr %.s.i64.v.count
  %.o71.5 = icmp ult i64 %.r71.4, 1
  br i1 %.o71.5, label %.trap, label %.go71.5
.go71.5:
  %.r71.5 = sub nuw i64 %.r71.4, 1
  %.o71.6 = icmp uge i64 %.r71.5, %.r71.2
  br i1 %.o71.6, label %.trap, label %.go71.6
.go71.6:
  %.r71.6 = sub nuw i64 %.r71.3, %.r71.5
  %.o71.7 = icmp uge i64 %.r71.6, %.r71.0
  br i1 %.o71.7, label %.trap, label %.go71.7
.go71.7:
  %.r71.7 = sub nuw i64 %.r71.1, %.r71.6
  %.d71.8 = load ptr, ptr %.ptr.v
  %.z71.8 = load i64, ptr %.len.v
  %.o71.8 = icmp uge i64 %.r71.7, %.z71.8
  br i1 %.o71.8, label %.trap, label %.go71.8
.go71.8:
  %.p71.8 = getelementptr inbounds i64, ptr %.d71.8, i64 %.r71.7
  %.r71.8 = load i64, ptr %.p71.8, align 8
  %.o71.9 = icmp slt i64 %.r71.8, 0
  br i1 %.o71.9, label %.trap, label %.go71.9
.go71.9:
  %.r71.9 = add i64 %.r71.8, 0
  store i64 %.r71.9, ptr %.s.long..c0
  br label %.L70
.L72:
  store i64 0, ptr %.s.long..c0
  br label %.L70
.L70:
  %.r70.0 = load i64, ptr %.s.long..c0
  store i64 %.r70.0, ptr %.s.long..value
  br label %.L73
.L73:
  %.d73.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d73.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L74
.L74:
  %.r74.0 = load i64, ptr %.s.long..value
  ret i64 %.r74.0
.L75:
  %.d75.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d75.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !28
.trap:
  call void @llvm.trap()
  unreachable
}

define internal i64 @S_buckets_.plain(i64 %n) nounwind align 64 {
.entry:
  %.s.i64.n = alloca i64
  %.s.i64.v.length = alloca i64
  %.s.i64.v.count = alloca i64
  %.s.i64.i = alloca i64
  %.s.i64..fill.turns = alloca i64
  %.s.i64..fill.turn = alloca i64
  %.s.i64..new.Wyve$UInteger = alloca i64
  %.s.i1..c0.if = alloca i1
  %.s.long..c0 = alloca i64
  %.s.long..value = alloca i64
  store i64 %n, ptr %.s.i64.n
  store i64 0, ptr %.s.i64.v.length
  store i64 0, ptr %.s.i64.v.count
  store i64 0, ptr %.s.i64.i
  store i64 0, ptr %.s.i64..fill.turns
  store i64 0, ptr %.s.i64..fill.turn
  store i64 0, ptr %.s.i64..new.Wyve$UInteger
  store i1 false, ptr %.s.i1..c0.if
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..value
  %.ptr.v = alloca ptr
  store ptr null, ptr %.ptr.v
  %.len.v = alloca i64
  store i64 0, ptr %.len.v
  %.mark.0 = alloca {ptr, ptr}
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.d0.0 = call {ptr, ptr} @wyve_pool_open()
  store {ptr, ptr} %.d0.0, ptr %.mark.0
  br label %.L2
.L2:
  store i64 8, ptr %.s.i64.v.length
  br label %.L3
.L3:
  %.r3.0 = load i64, ptr %.s.i64.v.length
  %.o3.1 = icmp uge i64 %.r3.0, 4611686018427387904
  br i1 %.o3.1, label %.trap, label %.go3.1
.go3.1:
  %.w3.1y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r3.0, i64 8)
  %.o3.1y = extractvalue {i64, i1} %.w3.1y, 1
  br i1 %.o3.1y, label %.trap, label %.go3.1y
.go3.1y:
  %.y3.1 = extractvalue {i64, i1} %.w3.1y, 0
  %.d3.1 = call ptr @wyve_pool_alloc_raw(i64 %.y3.1)
  store ptr %.d3.1, ptr %.ptr.v
  store i64 %.r3.0, ptr %.len.v
  br label %.L4
.L4:
  store i64 0, ptr %.s.i64.v.count
  br label %.L5
.L5:
  store i64 0, ptr %.s.i64.i
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.i64.i
  %.r6.1 = load i64, ptr %.s.i64.n
  %.r6.2 = icmp ult i64 %.r6.0, %.r6.1
  br i1 %.r6.2, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.n
  %.r8.1 = icmp ule i64 %.r8.0, 67108864
  br i1 %.r8.1, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.i64.i
  %.r10.1 = load i64, ptr %.s.i64.n
  %.r10.2 = icmp ult i64 %.r10.0, %.r10.1
  br i1 %.r10.2, label %.L12, label %.L7
.L12:
  %.r12.0 = load i64, ptr %.s.i64.v.count
  %.d12.1 = load ptr, ptr %.ptr.v
  %.z12.1 = load i64, ptr %.len.v
  %.r12.1 = add i64 %.z12.1, 0
  %.r12.2 = icmp ult i64 %.r12.0, %.r12.1
  br i1 %.r12.2, label %.L14, label %.L15
.L14:
  %.r14.0 = load i64, ptr %.s.i64.n
  %.r14.1 = load i64, ptr %.s.i64.i
  %.r14.2 = sub i64 %.r14.0, %.r14.1
  %.d14.3 = load ptr, ptr %.ptr.v
  %.z14.3 = load i64, ptr %.len.v
  %.r14.3 = add i64 %.z14.3, 0
  %.r14.4 = load i64, ptr %.s.i64.v.count
  %.r14.5 = sub i64 %.r14.3, %.r14.4
  %.r14.6 = call i64 @llvm.umin.i64(i64 %.r14.2, i64 %.r14.5)
  store i64 %.r14.6, ptr %.s.i64..fill.turns
  br label %.L16
.L16:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L17
.L17:
  %.r17.0 = load i64, ptr %.s.i64..fill.turn
  %.r17.1 = load i64, ptr %.s.i64..fill.turns
  %.r17.2 = icmp ult i64 %.r17.0, %.r17.1
  br i1 %.r17.2, label %.L18, label %.L13
.L18:
  %.r18.0 = load i64, ptr %.s.i64.i
  %.r18.1 = select i1 true, i64 %.r18.0, i64 %.r18.0
  %.z18.2 = icmp eq i64 60, 0
  br i1 %.z18.2, label %.trap, label %.go18.2
.go18.2:
  %.r18.2 = call i64 @wyve_near_urem(i64 %.r18.1, i64 60)
  store i64 %.r18.2, ptr %.s.i64..new.Wyve$UInteger
  br label %.L19
.L19:
  %.r19.0 = load i64, ptr %.s.i64.v.count
  %.r19.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d19.2 = load ptr, ptr %.ptr.v
  %.z19.2 = load i64, ptr %.len.v
  %.p19.2 = getelementptr inbounds i64, ptr %.d19.2, i64 %.r19.0
  store i64 %.r19.1, ptr %.p19.2, align 8
  br label %.L20
.L20:
  %.r20.0 = load i64, ptr %.s.i64.v.count
  %.r20.1 = add i64 %.r20.0, 1
  store i64 %.r20.1, ptr %.s.i64.v.count
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.i64.i
  %.r21.1 = add i64 %.r21.0, 1
  store i64 %.r21.1, ptr %.s.i64.i
  br label %.L22
.L22:
  %.r22.0 = load i64, ptr %.s.i64..fill.turn
  %.r22.1 = add i64 %.r22.0, 1
  store i64 %.r22.1, ptr %.s.i64..fill.turn
  br label %.L17, !llvm.loop !21
.L15:
  br label %.L13
.L13:
  %.r13.0 = load i64, ptr %.s.i64.i
  %.r13.1 = load i64, ptr %.s.i64.n
  %.r13.2 = icmp ult i64 %.r13.0, %.r13.1
  br i1 %.r13.2, label %.L23, label %.L24
.L23:
  %.r23.0 = load i64, ptr %.s.i64.i
  %.z23.1 = icmp eq i64 60, 0
  br i1 %.z23.1, label %.trap, label %.go23.1
.go23.1:
  %.r23.1 = urem i64 %.r23.0, 60
  store i64 %.r23.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L25
.L25:
  %.a25.0 = load i64, ptr %.s.i64.v.count
  %.b25.0 = load i64, ptr %.s.i64.i
  %.c25.0 = icmp ule i64 %.a25.0, %.b25.0
  call void @llvm.assume(i1 %.c25.0)
  br label %.L26
.L26:
  %.r26.0 = load i64, ptr %.s.i64.v.count
  %.d26.1 = load ptr, ptr %.ptr.v
  %.z26.1 = load i64, ptr %.len.v
  %.r26.1 = add i64 %.z26.1, 0
  %.r26.2 = icmp uge i64 %.r26.0, %.r26.1
  br i1 %.r26.2, label %.L28, label %.L29
.L28:
  %.d28.0 = load ptr, ptr %.ptr.v
  %.z28.0 = load i64, ptr %.len.v
  %.r28.0 = add i64 %.z28.0, 0
  %.w28.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r28.0, i64 2)
  %.o28.1 = extractvalue {i64, i1} %.w28.1, 1
  br i1 %.o28.1, label %.trap, label %.go28.1
.go28.1:
  %.r28.1 = extractvalue {i64, i1} %.w28.1, 0
  %.w28.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r28.1, i64 8)
  %.o28.2 = extractvalue {i64, i1} %.w28.2, 1
  br i1 %.o28.2, label %.trap, label %.go28.2
.go28.2:
  %.r28.2 = extractvalue {i64, i1} %.w28.2, 0
  store i64 %.r28.2, ptr %.s.i64.v.length
  br label %.L30
.L30:
  %.n30.0 = load i64, ptr %.s.i64.v.length
  %.o30.0 = icmp uge i64 %.n30.0, 4611686018427387904
  br i1 %.o30.0, label %.trap, label %.go30.0
.go30.0:
  %.h30.0 = load i64, ptr %.len.v
  %.u30.0 = icmp ugt i64 %.h30.0, %.n30.0
  br i1 %.u30.0, label %.trap, label %.go30.0u
.go30.0u:
  %.f30.0 = load ptr, ptr %.ptr.v
  %.w30.0 = icmp eq ptr %.f30.0, null
  br i1 %.w30.0, label %.trap, label %.go30.0w
.go30.0w:
  %.w30.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n30.0, i64 8)
  %.o30.0y = extractvalue {i64, i1} %.w30.0y, 1
  br i1 %.o30.0y, label %.trap, label %.go30.0y
.go30.0y:
  %.y30.0 = extractvalue {i64, i1} %.w30.0y, 0
  %.g30.0 = mul i64 %.h30.0, 8
  %.d30.0 = call ptr @wyve_pool_stretch(ptr %.f30.0, i64 %.g30.0, i64 %.y30.0, i1 true)
  store ptr %.d30.0, ptr %.ptr.v
  store i64 %.n30.0, ptr %.len.v
  br label %.L31
.L31:
  %.r31.0 = load i64, ptr %.s.i64.v.count
  %.r31.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d31.2 = load ptr, ptr %.ptr.v
  %.z31.2 = load i64, ptr %.len.v
  %.o31.2 = icmp uge i64 %.r31.0, %.z31.2
  br i1 %.o31.2, label %.trap, label %.go31.2
.go31.2:
  %.p31.2 = getelementptr inbounds i64, ptr %.d31.2, i64 %.r31.0
  store i64 %.r31.1, ptr %.p31.2, align 8
  br label %.L27
.L29:
  %.r29.0 = load i64, ptr %.s.i64.v.count
  %.r29.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d29.2 = load ptr, ptr %.ptr.v
  %.z29.2 = load i64, ptr %.len.v
  %.o29.2 = icmp uge i64 %.r29.0, %.z29.2
  br i1 %.o29.2, label %.trap, label %.go29.2
.go29.2:
  %.p29.2 = getelementptr inbounds i64, ptr %.d29.2, i64 %.r29.0
  store i64 %.r29.1, ptr %.p29.2, align 8
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64.v.count
  %.r27.1 = add i64 %.r27.0, 1
  store i64 %.r27.1, ptr %.s.i64.v.count
  br label %.L32
.L32:
  %.r32.0 = load i64, ptr %.s.i64.i
  %.r32.1 = add i64 %.r32.0, 1
  store i64 %.r32.1, ptr %.s.i64.i
  br label %.L10, !llvm.loop !22
.L24:
  br label %.L10, !llvm.loop !23
.L11:
  br label %.L7
.L9:
  br label %.L7
.L7:
  %.r7.0 = load i64, ptr %.s.i64.i
  %.r7.1 = load i64, ptr %.s.i64.n
  %.r7.2 = icmp ult i64 %.r7.0, %.r7.1
  br i1 %.r7.2, label %.L34, label %.L35
.L34:
  %.r34.0 = load i64, ptr %.s.i64.n
  %.r34.1 = icmp ule i64 %.r34.0, 72057594037927936
  br i1 %.r34.1, label %.L36, label %.L37
.L36:
  %.r36.0 = load i64, ptr %.s.i64.i
  %.r36.1 = load i64, ptr %.s.i64.n
  %.r36.2 = icmp ult i64 %.r36.0, %.r36.1
  br i1 %.r36.2, label %.L38, label %.L33
.L38:
  %.r38.0 = load i64, ptr %.s.i64.v.count
  %.d38.1 = load ptr, ptr %.ptr.v
  %.z38.1 = load i64, ptr %.len.v
  %.r38.1 = add i64 %.z38.1, 0
  %.r38.2 = icmp ult i64 %.r38.0, %.r38.1
  br i1 %.r38.2, label %.L40, label %.L41
.L40:
  %.r40.0 = load i64, ptr %.s.i64.n
  %.r40.1 = load i64, ptr %.s.i64.i
  %.r40.2 = sub i64 %.r40.0, %.r40.1
  %.d40.3 = load ptr, ptr %.ptr.v
  %.z40.3 = load i64, ptr %.len.v
  %.r40.3 = add i64 %.z40.3, 0
  %.r40.4 = load i64, ptr %.s.i64.v.count
  %.r40.5 = sub i64 %.r40.3, %.r40.4
  %.r40.6 = call i64 @llvm.umin.i64(i64 %.r40.2, i64 %.r40.5)
  store i64 %.r40.6, ptr %.s.i64..fill.turns
  br label %.L42
.L42:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L43
.L43:
  %.r43.0 = load i64, ptr %.s.i64..fill.turn
  %.r43.1 = load i64, ptr %.s.i64..fill.turns
  %.r43.2 = icmp ult i64 %.r43.0, %.r43.1
  br i1 %.r43.2, label %.L44, label %.L39
.L44:
  %.r44.0 = load i64, ptr %.s.i64.i
  %.z44.1 = icmp eq i64 60, 0
  br i1 %.z44.1, label %.trap, label %.go44.1
.go44.1:
  %.r44.1 = urem i64 %.r44.0, 60
  store i64 %.r44.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L45
.L45:
  %.r45.0 = load i64, ptr %.s.i64.v.count
  %.r45.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d45.2 = load ptr, ptr %.ptr.v
  %.z45.2 = load i64, ptr %.len.v
  %.p45.2 = getelementptr inbounds i64, ptr %.d45.2, i64 %.r45.0
  store i64 %.r45.1, ptr %.p45.2, align 8
  br label %.L46
.L46:
  %.r46.0 = load i64, ptr %.s.i64.v.count
  %.r46.1 = add i64 %.r46.0, 1
  store i64 %.r46.1, ptr %.s.i64.v.count
  br label %.L47
.L47:
  %.r47.0 = load i64, ptr %.s.i64.i
  %.r47.1 = add i64 %.r47.0, 1
  store i64 %.r47.1, ptr %.s.i64.i
  br label %.L48
.L48:
  %.r48.0 = load i64, ptr %.s.i64..fill.turn
  %.r48.1 = add i64 %.r48.0, 1
  store i64 %.r48.1, ptr %.s.i64..fill.turn
  br label %.L43, !llvm.loop !24
.L41:
  br label %.L39
.L39:
  %.r39.0 = load i64, ptr %.s.i64.i
  %.r39.1 = load i64, ptr %.s.i64.n
  %.r39.2 = icmp ult i64 %.r39.0, %.r39.1
  br i1 %.r39.2, label %.L49, label %.L50
.L49:
  %.r49.0 = load i64, ptr %.s.i64.i
  %.z49.1 = icmp eq i64 60, 0
  br i1 %.z49.1, label %.trap, label %.go49.1
.go49.1:
  %.r49.1 = urem i64 %.r49.0, 60
  store i64 %.r49.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L51
.L51:
  %.a51.0 = load i64, ptr %.s.i64.v.count
  %.b51.0 = load i64, ptr %.s.i64.i
  %.c51.0 = icmp ule i64 %.a51.0, %.b51.0
  call void @llvm.assume(i1 %.c51.0)
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.i64.v.count
  %.d52.1 = load ptr, ptr %.ptr.v
  %.z52.1 = load i64, ptr %.len.v
  %.r52.1 = add i64 %.z52.1, 0
  %.r52.2 = icmp uge i64 %.r52.0, %.r52.1
  br i1 %.r52.2, label %.L54, label %.L55
.L54:
  %.d54.0 = load ptr, ptr %.ptr.v
  %.z54.0 = load i64, ptr %.len.v
  %.r54.0 = add i64 %.z54.0, 0
  %.w54.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r54.0, i64 2)
  %.o54.1 = extractvalue {i64, i1} %.w54.1, 1
  br i1 %.o54.1, label %.trap, label %.go54.1
.go54.1:
  %.r54.1 = extractvalue {i64, i1} %.w54.1, 0
  %.w54.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r54.1, i64 8)
  %.o54.2 = extractvalue {i64, i1} %.w54.2, 1
  br i1 %.o54.2, label %.trap, label %.go54.2
.go54.2:
  %.r54.2 = extractvalue {i64, i1} %.w54.2, 0
  store i64 %.r54.2, ptr %.s.i64.v.length
  br label %.L56
.L56:
  %.n56.0 = load i64, ptr %.s.i64.v.length
  %.o56.0 = icmp uge i64 %.n56.0, 4611686018427387904
  br i1 %.o56.0, label %.trap, label %.go56.0
.go56.0:
  %.h56.0 = load i64, ptr %.len.v
  %.u56.0 = icmp ugt i64 %.h56.0, %.n56.0
  br i1 %.u56.0, label %.trap, label %.go56.0u
.go56.0u:
  %.f56.0 = load ptr, ptr %.ptr.v
  %.w56.0 = icmp eq ptr %.f56.0, null
  br i1 %.w56.0, label %.trap, label %.go56.0w
.go56.0w:
  %.w56.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n56.0, i64 8)
  %.o56.0y = extractvalue {i64, i1} %.w56.0y, 1
  br i1 %.o56.0y, label %.trap, label %.go56.0y
.go56.0y:
  %.y56.0 = extractvalue {i64, i1} %.w56.0y, 0
  %.g56.0 = mul i64 %.h56.0, 8
  %.d56.0 = call ptr @wyve_pool_stretch(ptr %.f56.0, i64 %.g56.0, i64 %.y56.0, i1 true)
  store ptr %.d56.0, ptr %.ptr.v
  store i64 %.n56.0, ptr %.len.v
  br label %.L57
.L57:
  %.r57.0 = load i64, ptr %.s.i64.v.count
  %.r57.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d57.2 = load ptr, ptr %.ptr.v
  %.z57.2 = load i64, ptr %.len.v
  %.o57.2 = icmp uge i64 %.r57.0, %.z57.2
  br i1 %.o57.2, label %.trap, label %.go57.2
.go57.2:
  %.p57.2 = getelementptr inbounds i64, ptr %.d57.2, i64 %.r57.0
  store i64 %.r57.1, ptr %.p57.2, align 8
  br label %.L53
.L55:
  %.r55.0 = load i64, ptr %.s.i64.v.count
  %.r55.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d55.2 = load ptr, ptr %.ptr.v
  %.z55.2 = load i64, ptr %.len.v
  %.o55.2 = icmp uge i64 %.r55.0, %.z55.2
  br i1 %.o55.2, label %.trap, label %.go55.2
.go55.2:
  %.p55.2 = getelementptr inbounds i64, ptr %.d55.2, i64 %.r55.0
  store i64 %.r55.1, ptr %.p55.2, align 8
  br label %.L53
.L53:
  %.r53.0 = load i64, ptr %.s.i64.v.count
  %.r53.1 = add i64 %.r53.0, 1
  store i64 %.r53.1, ptr %.s.i64.v.count
  br label %.L58
.L58:
  %.r58.0 = load i64, ptr %.s.i64.i
  %.r58.1 = add i64 %.r58.0, 1
  store i64 %.r58.1, ptr %.s.i64.i
  br label %.L36, !llvm.loop !25
.L50:
  br label %.L36, !llvm.loop !26
.L37:
  br label %.L33
.L35:
  br label %.L33
.L33:
  %.r33.0 = load i64, ptr %.s.i64.i
  %.r33.1 = load i64, ptr %.s.i64.n
  %.r33.2 = icmp ult i64 %.r33.0, %.r33.1
  br i1 %.r33.2, label %.L60, label %.L59
.L60:
  %.r60.0 = load i64, ptr %.s.i64.i
  %.z60.1 = icmp eq i64 60, 0
  br i1 %.z60.1, label %.trap, label %.go60.1
.go60.1:
  %.r60.1 = urem i64 %.r60.0, 60
  store i64 %.r60.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L61
.L61:
  %.a61.0 = load i64, ptr %.s.i64.v.count
  %.b61.0 = load i64, ptr %.s.i64.i
  %.c61.0 = icmp ule i64 %.a61.0, %.b61.0
  call void @llvm.assume(i1 %.c61.0)
  br label %.L62
.L62:
  %.r62.0 = load i64, ptr %.s.i64.v.count
  %.d62.1 = load ptr, ptr %.ptr.v
  %.z62.1 = load i64, ptr %.len.v
  %.r62.1 = add i64 %.z62.1, 0
  %.r62.2 = icmp uge i64 %.r62.0, %.r62.1
  br i1 %.r62.2, label %.L64, label %.L65
.L64:
  %.d64.0 = load ptr, ptr %.ptr.v
  %.z64.0 = load i64, ptr %.len.v
  %.r64.0 = add i64 %.z64.0, 0
  %.w64.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r64.0, i64 2)
  %.o64.1 = extractvalue {i64, i1} %.w64.1, 1
  br i1 %.o64.1, label %.trap, label %.go64.1
.go64.1:
  %.r64.1 = extractvalue {i64, i1} %.w64.1, 0
  %.w64.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r64.1, i64 8)
  %.o64.2 = extractvalue {i64, i1} %.w64.2, 1
  br i1 %.o64.2, label %.trap, label %.go64.2
.go64.2:
  %.r64.2 = extractvalue {i64, i1} %.w64.2, 0
  store i64 %.r64.2, ptr %.s.i64.v.length
  br label %.L66
.L66:
  %.n66.0 = load i64, ptr %.s.i64.v.length
  %.o66.0 = icmp uge i64 %.n66.0, 4611686018427387904
  br i1 %.o66.0, label %.trap, label %.go66.0
.go66.0:
  %.h66.0 = load i64, ptr %.len.v
  %.u66.0 = icmp ugt i64 %.h66.0, %.n66.0
  br i1 %.u66.0, label %.trap, label %.go66.0u
.go66.0u:
  %.f66.0 = load ptr, ptr %.ptr.v
  %.w66.0 = icmp eq ptr %.f66.0, null
  br i1 %.w66.0, label %.trap, label %.go66.0w
.go66.0w:
  %.w66.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n66.0, i64 8)
  %.o66.0y = extractvalue {i64, i1} %.w66.0y, 1
  br i1 %.o66.0y, label %.trap, label %.go66.0y
.go66.0y:
  %.y66.0 = extractvalue {i64, i1} %.w66.0y, 0
  %.g66.0 = mul i64 %.h66.0, 8
  %.d66.0 = call ptr @wyve_pool_stretch(ptr %.f66.0, i64 %.g66.0, i64 %.y66.0, i1 true)
  store ptr %.d66.0, ptr %.ptr.v
  store i64 %.n66.0, ptr %.len.v
  br label %.L67
.L67:
  %.r67.0 = load i64, ptr %.s.i64.v.count
  %.r67.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d67.2 = load ptr, ptr %.ptr.v
  %.z67.2 = load i64, ptr %.len.v
  %.o67.2 = icmp uge i64 %.r67.0, %.z67.2
  br i1 %.o67.2, label %.trap, label %.go67.2
.go67.2:
  %.p67.2 = getelementptr inbounds i64, ptr %.d67.2, i64 %.r67.0
  store i64 %.r67.1, ptr %.p67.2, align 8
  br label %.L63
.L65:
  %.r65.0 = load i64, ptr %.s.i64.v.count
  %.r65.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d65.2 = load ptr, ptr %.ptr.v
  %.z65.2 = load i64, ptr %.len.v
  %.o65.2 = icmp uge i64 %.r65.0, %.z65.2
  br i1 %.o65.2, label %.trap, label %.go65.2
.go65.2:
  %.p65.2 = getelementptr inbounds i64, ptr %.d65.2, i64 %.r65.0
  store i64 %.r65.1, ptr %.p65.2, align 8
  br label %.L63
.L63:
  %.r63.0 = load i64, ptr %.s.i64.v.count
  %.r63.1 = add i64 %.r63.0, 1
  store i64 %.r63.1, ptr %.s.i64.v.count
  br label %.L68
.L68:
  %.r68.0 = load i64, ptr %.s.i64.i
  %.r68.1 = add i64 %.r68.0, 1
  store i64 %.r68.1, ptr %.s.i64.i
  br label %.L33, !llvm.loop !27
.L59:
  %.r59.0 = load i64, ptr %.s.i64.v.count
  %.r59.1 = icmp ugt i64 %.r59.0, 0
  store i1 %.r59.1, ptr %.s.i1..c0.if
  br label %.L69
.L69:
  %.r69.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r69.0, label %.L71, label %.L72
.L71:
  %.r71.0 = load i64, ptr %.s.i64.v.count
  %.r71.1 = sub i64 %.r71.0, 1
  %.r71.2 = load i64, ptr %.s.i64.v.count
  %.r71.3 = sub i64 %.r71.2, 1
  %.r71.4 = load i64, ptr %.s.i64.v.count
  %.o71.5 = icmp ult i64 %.r71.4, 1
  br i1 %.o71.5, label %.trap, label %.go71.5
.go71.5:
  %.r71.5 = sub nuw i64 %.r71.4, 1
  %.o71.6 = icmp uge i64 %.r71.5, %.r71.2
  br i1 %.o71.6, label %.trap, label %.go71.6
.go71.6:
  %.r71.6 = sub nuw i64 %.r71.3, %.r71.5
  %.o71.7 = icmp uge i64 %.r71.6, %.r71.0
  br i1 %.o71.7, label %.trap, label %.go71.7
.go71.7:
  %.r71.7 = sub nuw i64 %.r71.1, %.r71.6
  %.d71.8 = load ptr, ptr %.ptr.v
  %.z71.8 = load i64, ptr %.len.v
  %.o71.8 = icmp uge i64 %.r71.7, %.z71.8
  br i1 %.o71.8, label %.trap, label %.go71.8
.go71.8:
  %.p71.8 = getelementptr inbounds i64, ptr %.d71.8, i64 %.r71.7
  %.r71.8 = load i64, ptr %.p71.8, align 8
  %.o71.9 = icmp slt i64 %.r71.8, 0
  br i1 %.o71.9, label %.trap, label %.go71.9
.go71.9:
  %.r71.9 = add i64 %.r71.8, 0
  store i64 %.r71.9, ptr %.s.long..c0
  br label %.L70
.L72:
  store i64 0, ptr %.s.long..c0
  br label %.L70
.L70:
  %.r70.0 = load i64, ptr %.s.long..c0
  store i64 %.r70.0, ptr %.s.long..value
  br label %.L73
.L73:
  %.d73.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d73.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L74
.L74:
  %.r74.0 = load i64, ptr %.s.long..value
  ret i64 %.r74.0
.L75:
  %.d75.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d75.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !28
.trap:
  call void @llvm.trap()
  unreachable
}

; function S [read:count:]
define i64 @S_read_count_(ptr %xs, i64 %n) nounwind align 64 {
.entry:
  %.s.i64.n = alloca i64
  %.s.i64.v.length = alloca i64
  %.s.i64.v.count = alloca i64
  %.s.i64.i = alloca i64
  %.s.i64..fill.turns = alloca i64
  %.s.i64..fill.turn = alloca i64
  %.s.long..new.Wyve$Int64 = alloca i64
  %.s.i1..c0.if = alloca i1
  %.s.long..c0 = alloca i64
  %.s.long..value = alloca i64
  store i64 %n, ptr %.s.i64.n
  store i64 0, ptr %.s.i64.v.length
  store i64 0, ptr %.s.i64.v.count
  store i64 0, ptr %.s.i64.i
  store i64 0, ptr %.s.i64..fill.turns
  store i64 0, ptr %.s.i64..fill.turn
  store i64 0, ptr %.s.long..new.Wyve$Int64
  store i1 false, ptr %.s.i1..c0.if
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..value
  %.ptr.v = alloca ptr
  store ptr null, ptr %.ptr.v
  %.len.v = alloca i64
  store i64 0, ptr %.len.v
  %.mark.0 = alloca {ptr, ptr}
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.d0.0 = call {ptr, ptr} @wyve_pool_open()
  store {ptr, ptr} %.d0.0, ptr %.mark.0
  br label %.L2
.L2:
  store i64 8, ptr %.s.i64.v.length
  br label %.L3
.L3:
  %.r3.0 = load i64, ptr %.s.i64.v.length
  %.o3.1 = icmp uge i64 %.r3.0, 4611686018427387904
  br i1 %.o3.1, label %.trap, label %.go3.1
.go3.1:
  %.w3.1y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r3.0, i64 8)
  %.o3.1y = extractvalue {i64, i1} %.w3.1y, 1
  br i1 %.o3.1y, label %.trap, label %.go3.1y
.go3.1y:
  %.y3.1 = extractvalue {i64, i1} %.w3.1y, 0
  %.d3.1 = call ptr @wyve_pool_alloc_raw(i64 %.y3.1)
  store ptr %.d3.1, ptr %.ptr.v
  store i64 %.r3.0, ptr %.len.v
  br label %.L4
.L4:
  store i64 0, ptr %.s.i64.v.count
  br label %.L5
.L5:
  store i64 0, ptr %.s.i64.i
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.i64.i
  %.r6.1 = load i64, ptr %.s.i64.n
  %.r6.2 = icmp ult i64 %.r6.0, %.r6.1
  br i1 %.r6.2, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.n
  %.r8.1 = add i64 %n, 0
  %.r8.2 = icmp ule i64 %.r8.0, %.r8.1
  br i1 %.r8.2, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.i64.n
  %.r10.1 = icmp ule i64 %.r10.0, 72057594037927936
  br i1 %.r10.1, label %.L12, label %.L13
.L12:
  %.r12.0 = load i64, ptr %.s.i64.i
  %.r12.1 = load i64, ptr %.s.i64.n
  %.r12.2 = icmp ult i64 %.r12.0, %.r12.1
  br i1 %.r12.2, label %.L14, label %.L7
.L14:
  %.r14.0 = load i64, ptr %.s.i64.v.count
  %.d14.1 = load ptr, ptr %.ptr.v
  %.z14.1 = load i64, ptr %.len.v
  %.r14.1 = add i64 %.z14.1, 0
  %.r14.2 = icmp ult i64 %.r14.0, %.r14.1
  br i1 %.r14.2, label %.L16, label %.L17
.L16:
  %.r16.0 = load i64, ptr %.s.i64.n
  %.r16.1 = load i64, ptr %.s.i64.i
  %.r16.2 = sub i64 %.r16.0, %.r16.1
  %.d16.3 = load ptr, ptr %.ptr.v
  %.z16.3 = load i64, ptr %.len.v
  %.r16.3 = add i64 %.z16.3, 0
  %.r16.4 = load i64, ptr %.s.i64.v.count
  %.r16.5 = sub i64 %.r16.3, %.r16.4
  %.r16.6 = call i64 @llvm.umin.i64(i64 %.r16.2, i64 %.r16.5)
  store i64 %.r16.6, ptr %.s.i64..fill.turns
  br label %.L18
.L18:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L19
.L19:
  %.r19.0 = load i64, ptr %.s.i64..fill.turn
  %.r19.1 = load i64, ptr %.s.i64..fill.turns
  %.r19.2 = icmp ult i64 %.r19.0, %.r19.1
  br i1 %.r19.2, label %.L20, label %.L15
.L20:
  %.r20.0 = load i64, ptr %.s.i64.i
  %.p20.1 = getelementptr inbounds i64, ptr %xs, i64 %.r20.0
  %.r20.1 = load i64, ptr %.p20.1, align 8, !noundef !{}
  %.z20.2 = icmp eq i64 1009, 0
  br i1 %.z20.2, label %.trap, label %.go20.2
.go20.2:
  %.m20.2 = icmp eq i64 %.r20.1, -9223372036854775808
  %.n20.2 = icmp eq i64 1009, -1
  %.o20.2 = and i1 %.m20.2, %.n20.2
  br i1 %.o20.2, label %.trap, label %.go20.2b
.go20.2b:
  %.r20.2 = srem i64 %.r20.1, 1009
  store i64 %.r20.2, ptr %.s.long..new.Wyve$Int64
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.i64.v.count
  %.r21.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d21.2 = load ptr, ptr %.ptr.v
  %.z21.2 = load i64, ptr %.len.v
  %.p21.2 = getelementptr inbounds i64, ptr %.d21.2, i64 %.r21.0
  store i64 %.r21.1, ptr %.p21.2, align 8
  br label %.L22
.L22:
  %.r22.0 = load i64, ptr %.s.i64.v.count
  %.r22.1 = add i64 %.r22.0, 1
  store i64 %.r22.1, ptr %.s.i64.v.count
  br label %.L23
.L23:
  %.r23.0 = load i64, ptr %.s.i64.i
  %.r23.1 = add i64 %.r23.0, 1
  store i64 %.r23.1, ptr %.s.i64.i
  br label %.L24
.L24:
  %.r24.0 = load i64, ptr %.s.i64..fill.turn
  %.r24.1 = add i64 %.r24.0, 1
  store i64 %.r24.1, ptr %.s.i64..fill.turn
  br label %.L19, !llvm.loop !36
.L17:
  br label %.L15
.L15:
  %.r15.0 = load i64, ptr %.s.i64.i
  %.r15.1 = load i64, ptr %.s.i64.n
  %.r15.2 = icmp ult i64 %.r15.0, %.r15.1
  br i1 %.r15.2, label %.L25, label %.L26
.L25:
  %.a25.0 = load i64, ptr %.s.i64.i
  %.b25.0 = load i64, ptr %.s.i64.v.count
  %.c25.0 = icmp ule i64 %.a25.0, %.b25.0
  call void @llvm.assume(i1 %.c25.0)
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64.i
  %.o27.1 = icmp uge i64 %.r27.0, %n
  br i1 %.o27.1, label %.trap, label %.go27.1
.go27.1:
  %.p27.1 = getelementptr inbounds i64, ptr %xs, i64 %.r27.0
  %.r27.1 = load i64, ptr %.p27.1, align 8
  %.z27.2 = icmp eq i64 1009, 0
  br i1 %.z27.2, label %.trap, label %.go27.2
.go27.2:
  %.m27.2 = icmp eq i64 %.r27.1, -9223372036854775808
  %.n27.2 = icmp eq i64 1009, -1
  %.o27.2 = and i1 %.m27.2, %.n27.2
  br i1 %.o27.2, label %.trap, label %.go27.2b
.go27.2b:
  %.r27.2 = srem i64 %.r27.1, 1009
  store i64 %.r27.2, ptr %.s.long..new.Wyve$Int64
  br label %.L28
.L28:
  %.a28.0 = load i64, ptr %.s.i64.v.count
  %.b28.0 = load i64, ptr %.s.i64.i
  %.c28.0 = icmp ule i64 %.a28.0, %.b28.0
  call void @llvm.assume(i1 %.c28.0)
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.i64.v.count
  %.d29.1 = load ptr, ptr %.ptr.v
  %.z29.1 = load i64, ptr %.len.v
  %.r29.1 = add i64 %.z29.1, 0
  %.r29.2 = icmp uge i64 %.r29.0, %.r29.1
  br i1 %.r29.2, label %.L31, label %.L32
.L31:
  %.d31.0 = load ptr, ptr %.ptr.v
  %.z31.0 = load i64, ptr %.len.v
  %.r31.0 = add i64 %.z31.0, 0
  %.w31.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r31.0, i64 2)
  %.o31.1 = extractvalue {i64, i1} %.w31.1, 1
  br i1 %.o31.1, label %.trap, label %.go31.1
.go31.1:
  %.r31.1 = extractvalue {i64, i1} %.w31.1, 0
  %.w31.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r31.1, i64 8)
  %.o31.2 = extractvalue {i64, i1} %.w31.2, 1
  br i1 %.o31.2, label %.trap, label %.go31.2
.go31.2:
  %.r31.2 = extractvalue {i64, i1} %.w31.2, 0
  store i64 %.r31.2, ptr %.s.i64.v.length
  br label %.L33
.L33:
  %.n33.0 = load i64, ptr %.s.i64.v.length
  %.o33.0 = icmp uge i64 %.n33.0, 4611686018427387904
  br i1 %.o33.0, label %.trap, label %.go33.0
.go33.0:
  %.h33.0 = load i64, ptr %.len.v
  %.u33.0 = icmp ugt i64 %.h33.0, %.n33.0
  br i1 %.u33.0, label %.trap, label %.go33.0u
.go33.0u:
  %.f33.0 = load ptr, ptr %.ptr.v
  %.w33.0 = icmp eq ptr %.f33.0, null
  br i1 %.w33.0, label %.trap, label %.go33.0w
.go33.0w:
  %.w33.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n33.0, i64 8)
  %.o33.0y = extractvalue {i64, i1} %.w33.0y, 1
  br i1 %.o33.0y, label %.trap, label %.go33.0y
.go33.0y:
  %.y33.0 = extractvalue {i64, i1} %.w33.0y, 0
  %.g33.0 = mul i64 %.h33.0, 8
  %.d33.0 = call ptr @wyve_pool_stretch(ptr %.f33.0, i64 %.g33.0, i64 %.y33.0, i1 true)
  store ptr %.d33.0, ptr %.ptr.v
  store i64 %.n33.0, ptr %.len.v
  br label %.L34
.L34:
  %.r34.0 = load i64, ptr %.s.i64.v.count
  %.r34.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d34.2 = load ptr, ptr %.ptr.v
  %.z34.2 = load i64, ptr %.len.v
  %.o34.2 = icmp uge i64 %.r34.0, %.z34.2
  br i1 %.o34.2, label %.trap, label %.go34.2
.go34.2:
  %.p34.2 = getelementptr inbounds i64, ptr %.d34.2, i64 %.r34.0
  store i64 %.r34.1, ptr %.p34.2, align 8
  br label %.L30
.L32:
  %.r32.0 = load i64, ptr %.s.i64.v.count
  %.r32.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d32.2 = load ptr, ptr %.ptr.v
  %.z32.2 = load i64, ptr %.len.v
  %.o32.2 = icmp uge i64 %.r32.0, %.z32.2
  br i1 %.o32.2, label %.trap, label %.go32.2
.go32.2:
  %.p32.2 = getelementptr inbounds i64, ptr %.d32.2, i64 %.r32.0
  store i64 %.r32.1, ptr %.p32.2, align 8
  br label %.L30
.L30:
  %.r30.0 = load i64, ptr %.s.i64.v.count
  %.r30.1 = add i64 %.r30.0, 1
  store i64 %.r30.1, ptr %.s.i64.v.count
  br label %.L35
.L35:
  %.r35.0 = load i64, ptr %.s.i64.i
  %.r35.1 = add i64 %.r35.0, 1
  store i64 %.r35.1, ptr %.s.i64.i
  br label %.L12, !llvm.loop !37
.L26:
  br label %.L12, !llvm.loop !38
.L13:
  br label %.L7
.L11:
  br label %.L7
.L9:
  br label %.L7
.L7:
  %.r7.0 = load i64, ptr %.s.i64.i
  %.r7.1 = load i64, ptr %.s.i64.n
  %.r7.2 = icmp ult i64 %.r7.0, %.r7.1
  br i1 %.r7.2, label %.L37, label %.L36
.L37:
  %.a37.0 = load i64, ptr %.s.i64.i
  %.b37.0 = load i64, ptr %.s.i64.v.count
  %.c37.0 = icmp ule i64 %.a37.0, %.b37.0
  call void @llvm.assume(i1 %.c37.0)
  br label %.L38
.L38:
  %.r38.0 = load i64, ptr %.s.i64.i
  %.o38.1 = icmp uge i64 %.r38.0, %n
  br i1 %.o38.1, label %.trap, label %.go38.1
.go38.1:
  %.p38.1 = getelementptr inbounds i64, ptr %xs, i64 %.r38.0
  %.r38.1 = load i64, ptr %.p38.1, align 8
  %.z38.2 = icmp eq i64 1009, 0
  br i1 %.z38.2, label %.trap, label %.go38.2
.go38.2:
  %.m38.2 = icmp eq i64 %.r38.1, -9223372036854775808
  %.n38.2 = icmp eq i64 1009, -1
  %.o38.2 = and i1 %.m38.2, %.n38.2
  br i1 %.o38.2, label %.trap, label %.go38.2b
.go38.2b:
  %.r38.2 = srem i64 %.r38.1, 1009
  store i64 %.r38.2, ptr %.s.long..new.Wyve$Int64
  br label %.L39
.L39:
  %.a39.0 = load i64, ptr %.s.i64.v.count
  %.b39.0 = load i64, ptr %.s.i64.i
  %.c39.0 = icmp ule i64 %.a39.0, %.b39.0
  call void @llvm.assume(i1 %.c39.0)
  br label %.L40
.L40:
  %.r40.0 = load i64, ptr %.s.i64.v.count
  %.d40.1 = load ptr, ptr %.ptr.v
  %.z40.1 = load i64, ptr %.len.v
  %.r40.1 = add i64 %.z40.1, 0
  %.r40.2 = icmp uge i64 %.r40.0, %.r40.1
  br i1 %.r40.2, label %.L42, label %.L43
.L42:
  %.d42.0 = load ptr, ptr %.ptr.v
  %.z42.0 = load i64, ptr %.len.v
  %.r42.0 = add i64 %.z42.0, 0
  %.w42.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r42.0, i64 2)
  %.o42.1 = extractvalue {i64, i1} %.w42.1, 1
  br i1 %.o42.1, label %.trap, label %.go42.1
.go42.1:
  %.r42.1 = extractvalue {i64, i1} %.w42.1, 0
  %.w42.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r42.1, i64 8)
  %.o42.2 = extractvalue {i64, i1} %.w42.2, 1
  br i1 %.o42.2, label %.trap, label %.go42.2
.go42.2:
  %.r42.2 = extractvalue {i64, i1} %.w42.2, 0
  store i64 %.r42.2, ptr %.s.i64.v.length
  br label %.L44
.L44:
  %.n44.0 = load i64, ptr %.s.i64.v.length
  %.o44.0 = icmp uge i64 %.n44.0, 4611686018427387904
  br i1 %.o44.0, label %.trap, label %.go44.0
.go44.0:
  %.h44.0 = load i64, ptr %.len.v
  %.u44.0 = icmp ugt i64 %.h44.0, %.n44.0
  br i1 %.u44.0, label %.trap, label %.go44.0u
.go44.0u:
  %.f44.0 = load ptr, ptr %.ptr.v
  %.w44.0 = icmp eq ptr %.f44.0, null
  br i1 %.w44.0, label %.trap, label %.go44.0w
.go44.0w:
  %.w44.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n44.0, i64 8)
  %.o44.0y = extractvalue {i64, i1} %.w44.0y, 1
  br i1 %.o44.0y, label %.trap, label %.go44.0y
.go44.0y:
  %.y44.0 = extractvalue {i64, i1} %.w44.0y, 0
  %.g44.0 = mul i64 %.h44.0, 8
  %.d44.0 = call ptr @wyve_pool_stretch(ptr %.f44.0, i64 %.g44.0, i64 %.y44.0, i1 true)
  store ptr %.d44.0, ptr %.ptr.v
  store i64 %.n44.0, ptr %.len.v
  br label %.L45
.L45:
  %.r45.0 = load i64, ptr %.s.i64.v.count
  %.r45.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d45.2 = load ptr, ptr %.ptr.v
  %.z45.2 = load i64, ptr %.len.v
  %.o45.2 = icmp uge i64 %.r45.0, %.z45.2
  br i1 %.o45.2, label %.trap, label %.go45.2
.go45.2:
  %.p45.2 = getelementptr inbounds i64, ptr %.d45.2, i64 %.r45.0
  store i64 %.r45.1, ptr %.p45.2, align 8
  br label %.L41
.L43:
  %.r43.0 = load i64, ptr %.s.i64.v.count
  %.r43.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d43.2 = load ptr, ptr %.ptr.v
  %.z43.2 = load i64, ptr %.len.v
  %.o43.2 = icmp uge i64 %.r43.0, %.z43.2
  br i1 %.o43.2, label %.trap, label %.go43.2
.go43.2:
  %.p43.2 = getelementptr inbounds i64, ptr %.d43.2, i64 %.r43.0
  store i64 %.r43.1, ptr %.p43.2, align 8
  br label %.L41
.L41:
  %.r41.0 = load i64, ptr %.s.i64.v.count
  %.r41.1 = add i64 %.r41.0, 1
  store i64 %.r41.1, ptr %.s.i64.v.count
  br label %.L46
.L46:
  %.r46.0 = load i64, ptr %.s.i64.i
  %.r46.1 = add i64 %.r46.0, 1
  store i64 %.r46.1, ptr %.s.i64.i
  br label %.L7, !llvm.loop !39
.L36:
  %.r36.0 = load i64, ptr %.s.i64.v.count
  %.r36.1 = icmp ugt i64 %.r36.0, 0
  store i1 %.r36.1, ptr %.s.i1..c0.if
  br label %.L47
.L47:
  %.r47.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r47.0, label %.L49, label %.L50
.L49:
  %.r49.0 = load i64, ptr %.s.i64.v.count
  %.r49.1 = sub i64 %.r49.0, 1
  %.r49.2 = load i64, ptr %.s.i64.v.count
  %.r49.3 = sub i64 %.r49.2, 1
  %.r49.4 = load i64, ptr %.s.i64.v.count
  %.o49.5 = icmp ult i64 %.r49.4, 1
  br i1 %.o49.5, label %.trap, label %.go49.5
.go49.5:
  %.r49.5 = sub nuw i64 %.r49.4, 1
  %.o49.6 = icmp uge i64 %.r49.5, %.r49.2
  br i1 %.o49.6, label %.trap, label %.go49.6
.go49.6:
  %.r49.6 = sub nuw i64 %.r49.3, %.r49.5
  %.o49.7 = icmp uge i64 %.r49.6, %.r49.0
  br i1 %.o49.7, label %.trap, label %.go49.7
.go49.7:
  %.r49.7 = sub nuw i64 %.r49.1, %.r49.6
  %.d49.8 = load ptr, ptr %.ptr.v
  %.z49.8 = load i64, ptr %.len.v
  %.o49.8 = icmp uge i64 %.r49.7, %.z49.8
  br i1 %.o49.8, label %.trap, label %.go49.8
.go49.8:
  %.p49.8 = getelementptr inbounds i64, ptr %.d49.8, i64 %.r49.7
  %.r49.8 = load i64, ptr %.p49.8, align 8
  store i64 %.r49.8, ptr %.s.long..c0
  br label %.L48
.L50:
  store i64 0, ptr %.s.long..c0
  br label %.L48
.L48:
  %.r48.0 = load i64, ptr %.s.long..c0
  store i64 %.r48.0, ptr %.s.long..value
  br label %.L51
.L51:
  %.d51.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d51.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.long..value
  ret i64 %.r52.0
.L53:
  %.d53.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d53.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !40
.trap:
  call void @llvm.trap()
  unreachable
}

; function S [rows:count:]
define i64 @S_rows_count_(ptr %xs, i64 %n) nounwind align 64 {
.entry:
  %.s.i64.n = alloca i64
  %.s.i64.v.length = alloca i64
  %.s.i64.v.count = alloca i64
  %.s.i64.i = alloca i64
  %.s.i64..fill.turns = alloca i64
  %.s.i64..fill.turn = alloca i64
  %.s.long..new.Wyve$Int64 = alloca i64
  %.s.i1..c0.if = alloca i1
  %.s.long..c0 = alloca i64
  %.s.long..value = alloca i64
  store i64 %n, ptr %.s.i64.n
  store i64 0, ptr %.s.i64.v.length
  store i64 0, ptr %.s.i64.v.count
  store i64 0, ptr %.s.i64.i
  store i64 0, ptr %.s.i64..fill.turns
  store i64 0, ptr %.s.i64..fill.turn
  store i64 0, ptr %.s.long..new.Wyve$Int64
  store i1 false, ptr %.s.i1..c0.if
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..value
  %.ptr.v = alloca ptr
  store ptr null, ptr %.ptr.v
  %.len.v = alloca i64
  store i64 0, ptr %.len.v
  %.mark.0 = alloca {ptr, ptr}
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.d0.0 = call {ptr, ptr} @wyve_pool_open()
  store {ptr, ptr} %.d0.0, ptr %.mark.0
  br label %.L2
.L2:
  store i64 8, ptr %.s.i64.v.length
  br label %.L3
.L3:
  %.r3.0 = load i64, ptr %.s.i64.v.length
  %.o3.1 = icmp uge i64 %.r3.0, 4611686018427387904
  br i1 %.o3.1, label %.trap, label %.go3.1
.go3.1:
  %.w3.1y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r3.0, i64 8)
  %.o3.1y = extractvalue {i64, i1} %.w3.1y, 1
  br i1 %.o3.1y, label %.trap, label %.go3.1y
.go3.1y:
  %.y3.1 = extractvalue {i64, i1} %.w3.1y, 0
  %.d3.1 = call ptr @wyve_pool_alloc_raw(i64 %.y3.1)
  store ptr %.d3.1, ptr %.ptr.v
  store i64 %.r3.0, ptr %.len.v
  br label %.L4
.L4:
  store i64 0, ptr %.s.i64.v.count
  br label %.L5
.L5:
  store i64 0, ptr %.s.i64.i
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.i64.i
  %.r6.1 = load i64, ptr %.s.i64.n
  %.r6.2 = icmp ult i64 %.r6.0, %.r6.1
  br i1 %.r6.2, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.n
  %.r8.1 = add i64 %n, 0
  %.r8.2 = icmp ule i64 %.r8.0, %.r8.1
  br i1 %.r8.2, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.i64.n
  %.r10.1 = icmp ule i64 %.r10.0, 72057594037927936
  br i1 %.r10.1, label %.L12, label %.L13
.L12:
  %.r12.0 = load i64, ptr %.s.i64.i
  %.r12.1 = load i64, ptr %.s.i64.n
  %.r12.2 = icmp ult i64 %.r12.0, %.r12.1
  br i1 %.r12.2, label %.L14, label %.L7
.L14:
  %.r14.0 = load i64, ptr %.s.i64.v.count
  %.d14.1 = load ptr, ptr %.ptr.v
  %.z14.1 = load i64, ptr %.len.v
  %.r14.1 = add i64 %.z14.1, 0
  %.r14.2 = icmp ult i64 %.r14.0, %.r14.1
  br i1 %.r14.2, label %.L16, label %.L17
.L16:
  %.r16.0 = load i64, ptr %.s.i64.n
  %.r16.1 = load i64, ptr %.s.i64.i
  %.r16.2 = sub i64 %.r16.0, %.r16.1
  %.d16.3 = load ptr, ptr %.ptr.v
  %.z16.3 = load i64, ptr %.len.v
  %.r16.3 = add i64 %.z16.3, 0
  %.r16.4 = load i64, ptr %.s.i64.v.count
  %.r16.5 = sub i64 %.r16.3, %.r16.4
  %.r16.6 = call i64 @llvm.umin.i64(i64 %.r16.2, i64 %.r16.5)
  store i64 %.r16.6, ptr %.s.i64..fill.turns
  br label %.L18
.L18:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L19
.L19:
  %.r19.0 = load i64, ptr %.s.i64..fill.turn
  %.r19.1 = load i64, ptr %.s.i64..fill.turns
  %.r19.2 = icmp ult i64 %.r19.0, %.r19.1
  br i1 %.r19.2, label %.L20, label %.L15
.L20:
  %.r20.0 = load i64, ptr %.s.i64.i
  %.p20.1 = getelementptr inbounds i32, ptr %xs, i64 %.r20.0
  %.r20.1 = load i32, ptr %.p20.1, align 4, !noundef !{}
  %.r20.2 = sext i32 %.r20.1 to i64
  %.z20.3 = icmp eq i64 100, 0
  br i1 %.z20.3, label %.trap, label %.go20.3
.go20.3:
  %.m20.3 = icmp eq i64 %.r20.2, -9223372036854775808
  %.n20.3 = icmp eq i64 100, -1
  %.o20.3 = and i1 %.m20.3, %.n20.3
  br i1 %.o20.3, label %.trap, label %.go20.3b
.go20.3b:
  %.r20.3 = srem i64 %.r20.2, 100
  store i64 %.r20.3, ptr %.s.long..new.Wyve$Int64
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.i64.v.count
  %.r21.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d21.2 = load ptr, ptr %.ptr.v
  %.z21.2 = load i64, ptr %.len.v
  %.p21.2 = getelementptr inbounds i64, ptr %.d21.2, i64 %.r21.0
  store i64 %.r21.1, ptr %.p21.2, align 8
  br label %.L22
.L22:
  %.r22.0 = load i64, ptr %.s.i64.v.count
  %.r22.1 = add i64 %.r22.0, 1
  store i64 %.r22.1, ptr %.s.i64.v.count
  br label %.L23
.L23:
  %.r23.0 = load i64, ptr %.s.i64.i
  %.r23.1 = add i64 %.r23.0, 1
  store i64 %.r23.1, ptr %.s.i64.i
  br label %.L24
.L24:
  %.r24.0 = load i64, ptr %.s.i64..fill.turn
  %.r24.1 = add i64 %.r24.0, 1
  store i64 %.r24.1, ptr %.s.i64..fill.turn
  br label %.L19, !llvm.loop !48
.L17:
  br label %.L15
.L15:
  %.r15.0 = load i64, ptr %.s.i64.i
  %.r15.1 = load i64, ptr %.s.i64.n
  %.r15.2 = icmp ult i64 %.r15.0, %.r15.1
  br i1 %.r15.2, label %.L25, label %.L26
.L25:
  %.a25.0 = load i64, ptr %.s.i64.i
  %.b25.0 = load i64, ptr %.s.i64.v.count
  %.c25.0 = icmp ule i64 %.a25.0, %.b25.0
  call void @llvm.assume(i1 %.c25.0)
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64.i
  %.o27.1 = icmp uge i64 %.r27.0, %n
  br i1 %.o27.1, label %.trap, label %.go27.1
.go27.1:
  %.p27.1 = getelementptr inbounds i32, ptr %xs, i64 %.r27.0
  %.r27.1 = load i32, ptr %.p27.1, align 4
  %.r27.2 = sext i32 %.r27.1 to i64
  %.z27.3 = icmp eq i64 100, 0
  br i1 %.z27.3, label %.trap, label %.go27.3
.go27.3:
  %.m27.3 = icmp eq i64 %.r27.2, -9223372036854775808
  %.n27.3 = icmp eq i64 100, -1
  %.o27.3 = and i1 %.m27.3, %.n27.3
  br i1 %.o27.3, label %.trap, label %.go27.3b
.go27.3b:
  %.r27.3 = srem i64 %.r27.2, 100
  store i64 %.r27.3, ptr %.s.long..new.Wyve$Int64
  br label %.L28
.L28:
  %.a28.0 = load i64, ptr %.s.i64.v.count
  %.b28.0 = load i64, ptr %.s.i64.i
  %.c28.0 = icmp ule i64 %.a28.0, %.b28.0
  call void @llvm.assume(i1 %.c28.0)
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.i64.v.count
  %.d29.1 = load ptr, ptr %.ptr.v
  %.z29.1 = load i64, ptr %.len.v
  %.r29.1 = add i64 %.z29.1, 0
  %.r29.2 = icmp uge i64 %.r29.0, %.r29.1
  br i1 %.r29.2, label %.L31, label %.L32
.L31:
  %.d31.0 = load ptr, ptr %.ptr.v
  %.z31.0 = load i64, ptr %.len.v
  %.r31.0 = add i64 %.z31.0, 0
  %.w31.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r31.0, i64 2)
  %.o31.1 = extractvalue {i64, i1} %.w31.1, 1
  br i1 %.o31.1, label %.trap, label %.go31.1
.go31.1:
  %.r31.1 = extractvalue {i64, i1} %.w31.1, 0
  %.w31.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r31.1, i64 8)
  %.o31.2 = extractvalue {i64, i1} %.w31.2, 1
  br i1 %.o31.2, label %.trap, label %.go31.2
.go31.2:
  %.r31.2 = extractvalue {i64, i1} %.w31.2, 0
  store i64 %.r31.2, ptr %.s.i64.v.length
  br label %.L33
.L33:
  %.n33.0 = load i64, ptr %.s.i64.v.length
  %.o33.0 = icmp uge i64 %.n33.0, 4611686018427387904
  br i1 %.o33.0, label %.trap, label %.go33.0
.go33.0:
  %.h33.0 = load i64, ptr %.len.v
  %.u33.0 = icmp ugt i64 %.h33.0, %.n33.0
  br i1 %.u33.0, label %.trap, label %.go33.0u
.go33.0u:
  %.f33.0 = load ptr, ptr %.ptr.v
  %.w33.0 = icmp eq ptr %.f33.0, null
  br i1 %.w33.0, label %.trap, label %.go33.0w
.go33.0w:
  %.w33.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n33.0, i64 8)
  %.o33.0y = extractvalue {i64, i1} %.w33.0y, 1
  br i1 %.o33.0y, label %.trap, label %.go33.0y
.go33.0y:
  %.y33.0 = extractvalue {i64, i1} %.w33.0y, 0
  %.g33.0 = mul i64 %.h33.0, 8
  %.d33.0 = call ptr @wyve_pool_stretch(ptr %.f33.0, i64 %.g33.0, i64 %.y33.0, i1 true)
  store ptr %.d33.0, ptr %.ptr.v
  store i64 %.n33.0, ptr %.len.v
  br label %.L34
.L34:
  %.r34.0 = load i64, ptr %.s.i64.v.count
  %.r34.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d34.2 = load ptr, ptr %.ptr.v
  %.z34.2 = load i64, ptr %.len.v
  %.o34.2 = icmp uge i64 %.r34.0, %.z34.2
  br i1 %.o34.2, label %.trap, label %.go34.2
.go34.2:
  %.p34.2 = getelementptr inbounds i64, ptr %.d34.2, i64 %.r34.0
  store i64 %.r34.1, ptr %.p34.2, align 8
  br label %.L30
.L32:
  %.r32.0 = load i64, ptr %.s.i64.v.count
  %.r32.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d32.2 = load ptr, ptr %.ptr.v
  %.z32.2 = load i64, ptr %.len.v
  %.o32.2 = icmp uge i64 %.r32.0, %.z32.2
  br i1 %.o32.2, label %.trap, label %.go32.2
.go32.2:
  %.p32.2 = getelementptr inbounds i64, ptr %.d32.2, i64 %.r32.0
  store i64 %.r32.1, ptr %.p32.2, align 8
  br label %.L30
.L30:
  %.r30.0 = load i64, ptr %.s.i64.v.count
  %.r30.1 = add i64 %.r30.0, 1
  store i64 %.r30.1, ptr %.s.i64.v.count
  br label %.L35
.L35:
  %.r35.0 = load i64, ptr %.s.i64.i
  %.r35.1 = add i64 %.r35.0, 1
  store i64 %.r35.1, ptr %.s.i64.i
  br label %.L12, !llvm.loop !49
.L26:
  br label %.L12, !llvm.loop !50
.L13:
  br label %.L7
.L11:
  br label %.L7
.L9:
  br label %.L7
.L7:
  %.r7.0 = load i64, ptr %.s.i64.i
  %.r7.1 = load i64, ptr %.s.i64.n
  %.r7.2 = icmp ult i64 %.r7.0, %.r7.1
  br i1 %.r7.2, label %.L37, label %.L36
.L37:
  %.a37.0 = load i64, ptr %.s.i64.i
  %.b37.0 = load i64, ptr %.s.i64.v.count
  %.c37.0 = icmp ule i64 %.a37.0, %.b37.0
  call void @llvm.assume(i1 %.c37.0)
  br label %.L38
.L38:
  %.r38.0 = load i64, ptr %.s.i64.i
  %.o38.1 = icmp uge i64 %.r38.0, %n
  br i1 %.o38.1, label %.trap, label %.go38.1
.go38.1:
  %.p38.1 = getelementptr inbounds i32, ptr %xs, i64 %.r38.0
  %.r38.1 = load i32, ptr %.p38.1, align 4
  %.r38.2 = sext i32 %.r38.1 to i64
  %.z38.3 = icmp eq i64 100, 0
  br i1 %.z38.3, label %.trap, label %.go38.3
.go38.3:
  %.m38.3 = icmp eq i64 %.r38.2, -9223372036854775808
  %.n38.3 = icmp eq i64 100, -1
  %.o38.3 = and i1 %.m38.3, %.n38.3
  br i1 %.o38.3, label %.trap, label %.go38.3b
.go38.3b:
  %.r38.3 = srem i64 %.r38.2, 100
  store i64 %.r38.3, ptr %.s.long..new.Wyve$Int64
  br label %.L39
.L39:
  %.a39.0 = load i64, ptr %.s.i64.v.count
  %.b39.0 = load i64, ptr %.s.i64.i
  %.c39.0 = icmp ule i64 %.a39.0, %.b39.0
  call void @llvm.assume(i1 %.c39.0)
  br label %.L40
.L40:
  %.r40.0 = load i64, ptr %.s.i64.v.count
  %.d40.1 = load ptr, ptr %.ptr.v
  %.z40.1 = load i64, ptr %.len.v
  %.r40.1 = add i64 %.z40.1, 0
  %.r40.2 = icmp uge i64 %.r40.0, %.r40.1
  br i1 %.r40.2, label %.L42, label %.L43
.L42:
  %.d42.0 = load ptr, ptr %.ptr.v
  %.z42.0 = load i64, ptr %.len.v
  %.r42.0 = add i64 %.z42.0, 0
  %.w42.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r42.0, i64 2)
  %.o42.1 = extractvalue {i64, i1} %.w42.1, 1
  br i1 %.o42.1, label %.trap, label %.go42.1
.go42.1:
  %.r42.1 = extractvalue {i64, i1} %.w42.1, 0
  %.w42.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r42.1, i64 8)
  %.o42.2 = extractvalue {i64, i1} %.w42.2, 1
  br i1 %.o42.2, label %.trap, label %.go42.2
.go42.2:
  %.r42.2 = extractvalue {i64, i1} %.w42.2, 0
  store i64 %.r42.2, ptr %.s.i64.v.length
  br label %.L44
.L44:
  %.n44.0 = load i64, ptr %.s.i64.v.length
  %.o44.0 = icmp uge i64 %.n44.0, 4611686018427387904
  br i1 %.o44.0, label %.trap, label %.go44.0
.go44.0:
  %.h44.0 = load i64, ptr %.len.v
  %.u44.0 = icmp ugt i64 %.h44.0, %.n44.0
  br i1 %.u44.0, label %.trap, label %.go44.0u
.go44.0u:
  %.f44.0 = load ptr, ptr %.ptr.v
  %.w44.0 = icmp eq ptr %.f44.0, null
  br i1 %.w44.0, label %.trap, label %.go44.0w
.go44.0w:
  %.w44.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n44.0, i64 8)
  %.o44.0y = extractvalue {i64, i1} %.w44.0y, 1
  br i1 %.o44.0y, label %.trap, label %.go44.0y
.go44.0y:
  %.y44.0 = extractvalue {i64, i1} %.w44.0y, 0
  %.g44.0 = mul i64 %.h44.0, 8
  %.d44.0 = call ptr @wyve_pool_stretch(ptr %.f44.0, i64 %.g44.0, i64 %.y44.0, i1 true)
  store ptr %.d44.0, ptr %.ptr.v
  store i64 %.n44.0, ptr %.len.v
  br label %.L45
.L45:
  %.r45.0 = load i64, ptr %.s.i64.v.count
  %.r45.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d45.2 = load ptr, ptr %.ptr.v
  %.z45.2 = load i64, ptr %.len.v
  %.o45.2 = icmp uge i64 %.r45.0, %.z45.2
  br i1 %.o45.2, label %.trap, label %.go45.2
.go45.2:
  %.p45.2 = getelementptr inbounds i64, ptr %.d45.2, i64 %.r45.0
  store i64 %.r45.1, ptr %.p45.2, align 8
  br label %.L41
.L43:
  %.r43.0 = load i64, ptr %.s.i64.v.count
  %.r43.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d43.2 = load ptr, ptr %.ptr.v
  %.z43.2 = load i64, ptr %.len.v
  %.o43.2 = icmp uge i64 %.r43.0, %.z43.2
  br i1 %.o43.2, label %.trap, label %.go43.2
.go43.2:
  %.p43.2 = getelementptr inbounds i64, ptr %.d43.2, i64 %.r43.0
  store i64 %.r43.1, ptr %.p43.2, align 8
  br label %.L41
.L41:
  %.r41.0 = load i64, ptr %.s.i64.v.count
  %.r41.1 = add i64 %.r41.0, 1
  store i64 %.r41.1, ptr %.s.i64.v.count
  br label %.L46
.L46:
  %.r46.0 = load i64, ptr %.s.i64.i
  %.r46.1 = add i64 %.r46.0, 1
  store i64 %.r46.1, ptr %.s.i64.i
  br label %.L7, !llvm.loop !51
.L36:
  %.r36.0 = load i64, ptr %.s.i64.v.count
  %.r36.1 = icmp ugt i64 %.r36.0, 0
  store i1 %.r36.1, ptr %.s.i1..c0.if
  br label %.L47
.L47:
  %.r47.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r47.0, label %.L49, label %.L50
.L49:
  %.r49.0 = load i64, ptr %.s.i64.v.count
  %.r49.1 = sub i64 %.r49.0, 1
  %.r49.2 = load i64, ptr %.s.i64.v.count
  %.r49.3 = sub i64 %.r49.2, 1
  %.r49.4 = load i64, ptr %.s.i64.v.count
  %.o49.5 = icmp ult i64 %.r49.4, 1
  br i1 %.o49.5, label %.trap, label %.go49.5
.go49.5:
  %.r49.5 = sub nuw i64 %.r49.4, 1
  %.o49.6 = icmp uge i64 %.r49.5, %.r49.2
  br i1 %.o49.6, label %.trap, label %.go49.6
.go49.6:
  %.r49.6 = sub nuw i64 %.r49.3, %.r49.5
  %.o49.7 = icmp uge i64 %.r49.6, %.r49.0
  br i1 %.o49.7, label %.trap, label %.go49.7
.go49.7:
  %.r49.7 = sub nuw i64 %.r49.1, %.r49.6
  %.d49.8 = load ptr, ptr %.ptr.v
  %.z49.8 = load i64, ptr %.len.v
  %.o49.8 = icmp uge i64 %.r49.7, %.z49.8
  br i1 %.o49.8, label %.trap, label %.go49.8
.go49.8:
  %.p49.8 = getelementptr inbounds i64, ptr %.d49.8, i64 %.r49.7
  %.r49.8 = load i64, ptr %.p49.8, align 8
  store i64 %.r49.8, ptr %.s.long..c0
  br label %.L48
.L50:
  store i64 0, ptr %.s.long..c0
  br label %.L48
.L48:
  %.r48.0 = load i64, ptr %.s.long..c0
  store i64 %.r48.0, ptr %.s.long..value
  br label %.L51
.L51:
  %.d51.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d51.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.long..value
  ret i64 %.r52.0
.L53:
  %.d53.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d53.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !52
.trap:
  call void @llvm.trap()
  unreachable
}

; pools
%wyve.pool = type { ptr, ptr, ptr, ptr } ; next free byte, end, newest chunk, zero from here on
@wyve_pool = weak_odr thread_local global %wyve.pool zeroinitializer
@wyve_pool_chunk = weak global i64 65536
@wyve_pool_spare = weak global ptr null

define weak_odr void @wyve_pool_keep(ptr %c) nounwind noinline cold {
  %least = load i64, ptr @wyve_pool_chunk
  %c.end = getelementptr i8, ptr %c, i64 8
  %end = load ptr, ptr %c.end
  %a = ptrtoint ptr %c to i64
  %b = ptrtoint ptr %end to i64
  %size = sub i64 %b, %a
  %each = icmp eq i64 %least, 0
  ; what was written to counts: the rest may be addresses only
  %c.high = getelementptr i8, ptr %c, i64 16
  %high = load ptr, ptr %c.high
  %h = ptrtoint ptr %high to i64
  %used = sub i64 %h, %a
  %much = icmp ugt i64 %used, 134217728
  %no = or i1 %each, %much
  br i1 %no, label %give, label %swap
swap:
  %old = atomicrmw xchg ptr @wyve_pool_spare, ptr %c acq_rel
  %none = icmp eq ptr %old, null
  br i1 %none, label %done, label %which
which:
  %o.end = getelementptr i8, ptr %old, i64 8
  %oe = load ptr, ptr %o.end
  %oa = ptrtoint ptr %old to i64
  %ob = ptrtoint ptr %oe to i64
  %osize = sub i64 %ob, %oa
  %larger = icmp ugt i64 %osize, %size
  br i1 %larger, label %again, label %drop
again:
  %other = atomicrmw xchg ptr @wyve_pool_spare, ptr %old acq_rel
  br label %drop
drop:
  %out = phi ptr [ %old, %which ], [ %other, %again ]
  call void @free(ptr %out)
  ret void
give:
  call void @free(ptr %c)
  ret void
done:
  ret void
}

; a chunk of `size` bytes, or of `least` if there are not so many addresses
define weak_odr ptr @wyve_pool_get(i64 %size, i64 %least) nounwind noinline cold {
  %spare = atomicrmw xchg ptr @wyve_pool_spare, ptr null acq_rel
  %none = icmp eq ptr %spare, null
  br i1 %none, label %new, label %look
look:
  %s.end = getelementptr i8, ptr %spare, i64 8
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %spare to i64
  %b = ptrtoint ptr %end to i64
  %has = sub i64 %b, %a
  %will = icmp uge i64 %has, %size
  br i1 %will, label %use, label %back
use:
  ret ptr %spare
back:
  call void @wyve_pool_keep(ptr %spare)
  br label %new
new:
  %most = call ptr @calloc(i64 1, i64 %size)
  %none.most = icmp eq ptr %most, null
  br i1 %none.most, label %fewer, label %fill
fewer:
  %few = call ptr @calloc(i64 1, i64 %least)
  %empty = icmp eq ptr %few, null
  br i1 %empty, label %trap, label %fill
fill:
  %c = phi ptr [ %most, %new ], [ %few, %fewer ]
  %got = phi i64 [ %size, %new ], [ %least, %fewer ]
  %c.end = getelementptr i8, ptr %c, i64 8
  %e = getelementptr i8, ptr %c, i64 %got
  store ptr %e, ptr %c.end
  %c.high = getelementptr i8, ptr %c, i64 16
  %at = getelementptr i8, ptr %c, i64 32
  store ptr %at, ptr %c.high
  ret ptr %c
trap:
  call void @llvm.trap()
  unreachable
}

; `up` bytes in a new chunk, with room for `want` in all
define weak_odr noalias ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %want, i1 %zeroed) nounwind noinline cold {
  %least = load i64, ptr @wyve_pool_chunk
  %few = icmp ult i64 %want, %least
  %most = select i1 %few, i64 %least, i64 %want
  %alone = icmp eq i64 %least, 0
  %asks = select i1 %alone, i64 %up, i64 %most
  ; From 1 MB on a chunk takes 512 MB at once, of addresses: memory is what is written to. While on the way there by smaller chunks each of them
  ; would be copied into the next. With 1 GB in one piece x86 is slower: up to 1.3 times where a program runs for 10 ms. On Linux, with 32 bytes for `calloc` and 32 in front, these are whole pages of 2 MB.
  %l.off = sub i64 %asks, 1048576
  %l.is = icmp ult i64 %l.off, 535822336
  %l.each = xor i1 %alone, true
  %l.long = and i1 %l.is, %l.each
  %room = select i1 %l.long, i64 536870848, i64 %asks
  %size = add i64 %room, 32
  ; what there has to be, if there are not so many addresses
  %needs = add i64 %up, 32
  %bad = icmp ult i64 %needs, %up
  br i1 %bad, label %trap, label %get
get:
  %c = call ptr @wyve_pool_get(i64 %size, i64 %needs)
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %old = load ptr, ptr %newest
  store ptr %old, ptr %c
  %c.end = getelementptr i8, ptr %c, i64 8
  %end = load ptr, ptr %c.end
  store ptr %c, ptr %newest
  %at = getelementptr i8, ptr %c, i64 32
  %cur = getelementptr i8, ptr %at, i64 %up
  store ptr %cur, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  store ptr %end, ptr %s.end
  %c.high = getelementptr i8, ptr %c, i64 16
  %zero = load ptr, ptr %c.high
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  store ptr %zero, ptr %high
  %used = icmp ult ptr %at, %zero
  %must = and i1 %used, %zeroed
  br i1 %must, label %clear, label %done
clear:
  %z = ptrtoint ptr %zero to i64
  %z.at = ptrtoint ptr %at to i64
  %dirty = sub i64 %z, %z.at
  %more.dirty = icmp ult i64 %dirty, %up
  %some = select i1 %more.dirty, i64 %dirty, i64 %up
  call void @llvm.memset.p0.i64(ptr align 16 %at, i8 0, i64 %some, i1 false)
  br label %done
done:
  ret ptr %at
trap:
  call void @llvm.trap()
  unreachable
}

define weak_odr noalias ptr @wyve_pool_alloc(i64 %bytes) nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %more = add i64 %bytes, 15
  %bad = icmp ult i64 %more, %bytes
  br i1 %bad, label %trap, label %fine
fine:
  %up = and i64 %more, -16
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  ; also for nothing at all when there is no chunk yet: null is for an array that is gone
  %full = icmp ule i64 %left, %up
  br i1 %full, label %grow, label %take
take:
  %next = getelementptr i8, ptr %cur, i64 %up
  store ptr %next, ptr %s
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %zero = load ptr, ptr %high
  %used = icmp ult ptr %cur, %zero
  br i1 %used, label %clear, label %clean
clear:
  call void @llvm.memset.p0.i64(ptr align 16 %cur, i8 0, i64 %up, i1 false)
  br label %clean
clean:
  ret ptr %cur
grow:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %up, i1 true)
  ret ptr %new
trap:
  call void @llvm.trap()
  unreachable
}

; the first one makes the first chunk, or every pool would make and free its own
define weak_odr {ptr, ptr} @wyve_pool_open() nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %have = load ptr, ptr %newest
  %none = icmp eq ptr %have, null
  br i1 %none, label %first, label %mark
first:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 0, i64 0, i1 true)
  br label %mark
mark:
  %cur = load ptr, ptr %s
  %c = load ptr, ptr %newest
  %m = insertvalue {ptr, ptr} undef, ptr %cur, 0
  %m2 = insertvalue {ptr, ptr} %m, ptr %c, 1
  ret {ptr, ptr} %m2
}

define weak_odr void @wyve_pool_close({ptr, ptr} %m) nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %cur = extractvalue {ptr, ptr} %m, 0
  %chunk = extractvalue {ptr, ptr} %m, 1
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %came = load ptr, ptr %s
  store ptr %cur, ptr %s
  %first = load ptr, ptr %newest
  %same = icmp eq ptr %first, %chunk
  %was = load ptr, ptr %high
  %past = icmp ugt ptr %came, %was
  %now = select i1 %past, ptr %came, ptr %was
  br i1 %same, label %here, label %newer
here:
  store ptr %now, ptr %high
  ret void
newer:
  br label %drop
drop:
  %c = phi ptr [ %first, %newer ], [ %before, %drop ]
  ; of the newest it is known how far it was used
  %c.used = phi ptr [ %now, %newer ], [ null, %drop ]
  %before = load ptr, ptr %c
  %d.end = getelementptr i8, ptr %c, i64 8
  %all = load ptr, ptr %d.end
  %unknown = icmp eq ptr %c.used, null
  %until = select i1 %unknown, ptr %all, ptr %c.used
  %c.high = getelementptr i8, ptr %c, i64 16
  store ptr %until, ptr %c.high
  call void @wyve_pool_keep(ptr %c)
  %last = icmp eq ptr %before, %chunk
  br i1 %last, label %back, label %drop
back:
  store ptr %chunk, ptr %newest
  %c.end = getelementptr i8, ptr %chunk, i64 8
  %end = load ptr, ptr %c.end
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  store ptr %end, ptr %s.end
  ; how far that one was used, nobody has kept
  store ptr %end, ptr %high
  ret void
}

define weak_odr noalias ptr @wyve_pool_alloc_raw(i64 %bytes) nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %more = add i64 %bytes, 15
  %bad = icmp ult i64 %more, %bytes
  br i1 %bad, label %trap, label %fine
fine:
  %up = and i64 %more, -16
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  ; also for nothing at all when there is no chunk yet: null is for an array that is gone
  %full = icmp ule i64 %left, %up
  br i1 %full, label %grow, label %take
take:
  %next = getelementptr i8, ptr %cur, i64 %up
  store ptr %next, ptr %s
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %zero = load ptr, ptr %high
  %used = icmp ult ptr %cur, %zero
  br i1 %used, label %clear, label %clean
clear:
  br label %clean
clean:
  ret ptr %cur
grow:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %up, i1 false)
  ret ptr %new
trap:
  call void @llvm.trap()
  unreachable
}

define weak_odr ptr @wyve_pool_stretch(ptr %from, i64 %had, i64 %bytes, i1 %alone) nounwind noinline cold {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %more = add i64 %bytes, 15
  %bad = icmp ult i64 %more, %bytes
  br i1 %bad, label %trap, label %fine
fine:
  %up = and i64 %more, -16
  ; its memory was zeroed up to here, whatever its length
  %had.more = add i64 %had, 15
  %had.up = and i64 %had.more, -16
  %after = getelementptr i8, ptr %from, i64 %had.up
  %rest = sub i64 %up, %had.up
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  %last = icmp eq ptr %after, %cur
  %room = icmp ule i64 %rest, %left
  %may = and i1 %last, %room
  %stay = and i1 %may, %alone
  br i1 %stay, label %longer, label %move
longer:
  %next = getelementptr i8, ptr %cur, i64 %rest
  store ptr %next, ptr %s
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %zero = load ptr, ptr %high
  %used = icmp ult ptr %cur, %zero
  br i1 %used, label %clear, label %done
clear:
  ; only what was written to: the rest may be a hundred times as much
  %z = ptrtoint ptr %zero to i64
  %dirty = sub i64 %z, %a
  %more.dirty = icmp ult i64 %dirty, %rest
  %some = select i1 %more.dirty, i64 %dirty, i64 %rest
  call void @llvm.memset.p0.i64(ptr align 16 %cur, i8 0, i64 %some, i1 false)
  br label %done
done:
  ret ptr %from
move:
  %fits = icmp ule i64 %up, %left
  br i1 %fits, label %here, label %new
here:
  %h = call ptr @wyve_pool_alloc(i64 %bytes)
  br label %copy
new:
  %huge = icmp ugt i64 %up, 1099511627776
  %times = shl i64 %up, 2
  ; twice the length, and a little, twice
  %four = add i64 %times, 4096
  %want = select i1 %huge, i64 %up, i64 %four
  %n = call ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %want, i1 true)
  br label %copy
copy:
  %to = phi ptr [ %h, %here ], [ %n, %new ]
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %from, i64 %had, i1 false)
  ret ptr %to
trap:
  call void @llvm.trap()
  unreachable
}

; what is left of a division of a number that is known to fit 32 bits. In 64 bits it is as fast as in 32 where vectors have 16 bytes, or faster
define internal i64 @wyve_near_srem(i64 %a, i64 %b) nounwind "min-legal-vector-width"="0" alwaysinline {
  %r = srem i64 %a, %b
  ret i64 %r
}

define internal i64 @wyve_near_urem(i64 %a, i64 %b) nounwind "min-legal-vector-width"="0" alwaysinline {
  %r = urem i64 %a, %b
  ret i64 %r
}

; the same with vectors of 32 bytes: LLVM works out several at once in 32 bits, and one at a time in 64
define internal i64 @wyve_near_srem_short(i64 %a, i64 %b) nounwind "min-legal-vector-width"="0" alwaysinline {
  %x = trunc i64 %a to i32
  %y = trunc i64 %b to i32
  %r = srem i32 %x, %y
  %w = sext i32 %r to i64
  ret i64 %w
}

define internal i64 @wyve_near_urem_short(i64 %a, i64 %b) nounwind "min-legal-vector-width"="0" alwaysinline {
  %x = trunc i64 %a to i32
  %y = trunc i64 %b to i32
  %r = urem i32 %x, %y
  %w = zext i32 %r to i64
  ret i64 %w
}

declare void @llvm.trap()
declare void @llvm.assume(i1)
declare void @llvm.memset.p0.i64(ptr nocapture writeonly, i8, i64, i1 immarg)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias nocapture writeonly, ptr noalias nocapture readonly, i64, i1 immarg)
declare nonnull ptr @llvm.threadlocal.address.p0(ptr nonnull)
declare noalias ptr @calloc(i64, i64)
declare void @free(ptr)
declare {i32, i1} @llvm.sadd.with.overflow.i32(i32, i32)
declare {i64, i1} @llvm.uadd.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.sadd.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.umul.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.smul.with.overflow.i64(i64, i64)
declare i64 @llvm.umin.i64(i64, i64)
@__cpu_model = external hidden global { i32, i32, i32, [1 x i32] }

!0 = distinct !{!0, !2}
!1 = distinct !{!1, !2}
!2 = !{!"llvm.loop.align", i32 32}
!3 = !{!"llvm.loop.vectorize.width", i32 1}
!4 = !{!"llvm.loop.interleave.count", i32 1}
!5 = !{!"llvm.loop.unroll.count", i32 2}
!6 = !{!"branch_weights", i32 1000, i32 1}
!7 = !{!"branch_weights", i32 1, i32 8}
!8 = !{!"branch_weights", i32 8, i32 1}
!9 = distinct !{!9, !14}
!10 = distinct !{!10, !14}
!11 = distinct !{!11, !14}
!12 = distinct !{!12, !14}
!13 = distinct !{!13, !14}
!14 = !{!"llvm.loop.align", i32 32}
!15 = !{!"llvm.loop.vectorize.width", i32 1}
!16 = !{!"llvm.loop.interleave.count", i32 1}
!17 = !{!"llvm.loop.unroll.count", i32 2}
!18 = !{!"branch_weights", i32 1000, i32 1}
!19 = !{!"branch_weights", i32 1, i32 8}
!20 = !{!"branch_weights", i32 8, i32 1}
!21 = distinct !{!21, !29}
!22 = distinct !{!22, !29}
!23 = distinct !{!23, !29}
!24 = distinct !{!24, !29}
!25 = distinct !{!25, !29}
!26 = distinct !{!26, !29}
!27 = distinct !{!27, !29}
!28 = distinct !{!28, !29}
!29 = !{!"llvm.loop.align", i32 32}
!30 = !{!"llvm.loop.vectorize.width", i32 1}
!31 = !{!"llvm.loop.interleave.count", i32 1}
!32 = !{!"llvm.loop.unroll.count", i32 2}
!33 = !{!"branch_weights", i32 1000, i32 1}
!34 = !{!"branch_weights", i32 1, i32 8}
!35 = !{!"branch_weights", i32 8, i32 1}
!36 = distinct !{!36, !41}
!37 = distinct !{!37, !41}
!38 = distinct !{!38, !41}
!39 = distinct !{!39, !41}
!40 = distinct !{!40, !41}
!41 = !{!"llvm.loop.align", i32 32}
!42 = !{!"llvm.loop.vectorize.width", i32 1}
!43 = !{!"llvm.loop.interleave.count", i32 1}
!44 = !{!"llvm.loop.unroll.count", i32 2}
!45 = !{!"branch_weights", i32 1000, i32 1}
!46 = !{!"branch_weights", i32 1, i32 8}
!47 = !{!"branch_weights", i32 8, i32 1}
!48 = distinct !{!48, !53}
!49 = distinct !{!49, !53}
!50 = distinct !{!50, !53}
!51 = distinct !{!51, !53}
!52 = distinct !{!52, !53}
!53 = !{!"llvm.loop.align", i32 32}
!54 = !{!"llvm.loop.vectorize.width", i32 1}
!55 = !{!"llvm.loop.interleave.count", i32 1}
!56 = !{!"llvm.loop.unroll.count", i32 2}
!57 = !{!"branch_weights", i32 1000, i32 1}
!58 = !{!"branch_weights", i32 1, i32 8}
!59 = !{!"branch_weights", i32 8, i32 1}
