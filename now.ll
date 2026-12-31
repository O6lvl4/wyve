

; function S [hash:from:by:]
define i64 @S_hash_from_by_(i64 %n, i64 %a, i64 %k) nounwind {
.entry:
  %.cpu = load i32, ptr getelementptr inbounds (i8, ptr @__cpu_model, i64 12), align 4
  %.both = and i32 %.cpu, 197632
  %.has = icmp eq i32 %.both, 197632
  br i1 %.has, label %.wide, label %.plain
.wide:
  %.w = tail call i64 @S_hash_from_by_.wide(i64 %n, i64 %a, i64 %k)
  ret i64 %.w
.plain:
  %.p = tail call i64 @S_hash_from_by_.plain(i64 %n, i64 %a, i64 %k)
  ret i64 %.p
}

define internal i64 @S_hash_from_by_.wide(i64 %n, i64 %a, i64 %k) nounwind noinline "target-features"="+avx2,+bmi,+bmi2" align 64 {
.entry:
  %.s.long.n = alloca i64
  %.s.long.a = alloca i64
  %.s.long.k = alloca i64
  %.s.i64.v.length = alloca i64
  %.s.i64.v.count = alloca i64
  %.s.long.i = alloca i64
  %.s.i64..fill.turns = alloca i64
  %.s.i64..fill.turn = alloca i64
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
  %.r5.0 = load i64, ptr %.s.long.a
  store i64 %.r5.0, ptr %.s.long.i
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.long.a
  %.r6.1 = load i64, ptr %.s.long.n
  %.w6.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r6.0, i64 %.r6.1)
  %.o6.2 = extractvalue {i64, i1} %.w6.2, 1
  br i1 %.o6.2, label %.trap, label %.go6.2
.go6.2:
  %.r6.2 = extractvalue {i64, i1} %.w6.2, 0
  %.r6.3 = load i64, ptr %.s.long.i
  %.r6.4 = sub i64 %.r6.2, %.r6.3
  %.r6.5 = add i64 %.r6.4, 0
  %.r6.6 = icmp ult i64 32, %.r6.5
  br i1 %.r6.6, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.long.i
  %.r8.1 = load i64, ptr %.s.long.a
  %.r8.2 = load i64, ptr %.s.long.n
  %.w8.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r8.1, i64 %.r8.2)
  %.o8.3 = extractvalue {i64, i1} %.w8.3, 1
  br i1 %.o8.3, label %.trap, label %.go8.3
.go8.3:
  %.r8.3 = extractvalue {i64, i1} %.w8.3, 0
  %.r8.4 = icmp slt i64 %.r8.0, %.r8.3
  br i1 %.r8.4, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.long.i
  %.r10.1 = icmp sge i64 %.r10.0, -16777216
  br i1 %.r10.1, label %.L12, label %.L13
.L12:
  %.r12.0 = load i64, ptr %.s.long.a
  %.r12.1 = load i64, ptr %.s.long.n
  %.w12.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r12.0, i64 %.r12.1)
  %.o12.2 = extractvalue {i64, i1} %.w12.2, 1
  br i1 %.o12.2, label %.trap, label %.go12.2
.go12.2:
  %.r12.2 = extractvalue {i64, i1} %.w12.2, 0
  %.r12.3 = icmp sle i64 %.r12.2, 16777216
  br i1 %.r12.3, label %.L14, label %.L15
.L14:
  %.r14.0 = load i64, ptr %.s.long.k
  %.r14.1 = icmp sge i64 %.r14.0, -16777216
  br i1 %.r14.1, label %.L16, label %.L17
.L16:
  %.r16.0 = load i64, ptr %.s.long.k
  %.r16.1 = icmp sle i64 %.r16.0, 16777216
  br i1 %.r16.1, label %.L18, label %.L19
.L18:
  %.r18.0 = load i64, ptr %.s.long.i
  %.r18.1 = load i64, ptr %.s.long.a
  %.r18.2 = load i64, ptr %.s.long.n
  %.w18.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r18.1, i64 %.r18.2)
  %.o18.3 = extractvalue {i64, i1} %.w18.3, 1
  br i1 %.o18.3, label %.trap, label %.go18.3
.go18.3:
  %.r18.3 = extractvalue {i64, i1} %.w18.3, 0
  %.r18.4 = icmp slt i64 %.r18.0, %.r18.3
  br i1 %.r18.4, label %.L20, label %.L7
.L20:
  %.r20.0 = load i64, ptr %.s.i64.v.count
  %.d20.1 = load ptr, ptr %.ptr.v
  %.z20.1 = load i64, ptr %.len.v
  %.r20.1 = add i64 %.z20.1, 0
  %.r20.2 = icmp ult i64 %.r20.0, %.r20.1
  br i1 %.r20.2, label %.L22, label %.L23
.L22:
  %.r22.0 = load i64, ptr %.s.long.a
  %.r22.1 = load i64, ptr %.s.long.n
  %.w22.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r22.0, i64 %.r22.1)
  %.o22.2 = extractvalue {i64, i1} %.w22.2, 1
  br i1 %.o22.2, label %.trap, label %.go22.2
.go22.2:
  %.r22.2 = extractvalue {i64, i1} %.w22.2, 0
  %.r22.3 = load i64, ptr %.s.long.i
  %.r22.4 = sub i64 %.r22.2, %.r22.3
  %.r22.5 = add i64 %.r22.4, 0
  %.d22.6 = load ptr, ptr %.ptr.v
  %.z22.6 = load i64, ptr %.len.v
  %.r22.6 = add i64 %.z22.6, 0
  %.r22.7 = load i64, ptr %.s.i64.v.count
  %.r22.8 = sub i64 %.r22.6, %.r22.7
  %.r22.9 = call i64 @llvm.umin.i64(i64 %.r22.5, i64 %.r22.8)
  store i64 %.r22.9, ptr %.s.i64..fill.turns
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
  %.r26.0 = load i64, ptr %.s.long.i
  %.r26.1 = mul i64 %.r26.0, 31
  %.r26.2 = load i64, ptr %.s.long.k
  %.r26.3 = add i64 %.r26.1, %.r26.2
  %.r26.4 = select i1 true, i64 %.r26.3, i64 %.r26.3
  %.z26.5 = icmp eq i64 1009, 0
  br i1 %.z26.5, label %.trap, label %.go26.5
.go26.5:
  %.m26.5 = icmp eq i64 %.r26.4, -9223372036854775808
  %.n26.5 = icmp eq i64 1009, -1
  %.o26.5 = and i1 %.m26.5, %.n26.5
  br i1 %.o26.5, label %.trap, label %.go26.5b
.go26.5b:
  %.r26.5 = call i64 @wyve_near_srem_short(i64 %.r26.4, i64 1009)
  store i64 %.r26.5, ptr %.s.long..new.Wyve$Int64
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64.v.count
  %.r27.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d27.2 = load ptr, ptr %.ptr.v
  %.z27.2 = load i64, ptr %.len.v
  %.p27.2 = getelementptr inbounds i64, ptr %.d27.2, i64 %.r27.0
  store i64 %.r27.1, ptr %.p27.2, align 8
  br label %.L28
.L28:
  %.r28.0 = load i64, ptr %.s.i64.v.count
  %.r28.1 = add i64 %.r28.0, 1
  store i64 %.r28.1, ptr %.s.i64.v.count
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.long.i
  %.r29.1 = add i64 %.r29.0, 1
  store i64 %.r29.1, ptr %.s.long.i
  br label %.L30
.L30:
  %.r30.0 = load i64, ptr %.s.i64..fill.turn
  %.r30.1 = add i64 %.r30.0, 1
  store i64 %.r30.1, ptr %.s.i64..fill.turn
  br label %.L25, !llvm.loop !0
.L23:
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.long.i
  %.r21.1 = load i64, ptr %.s.long.a
  %.r21.2 = load i64, ptr %.s.long.n
  %.w21.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r21.1, i64 %.r21.2)
  %.o21.3 = extractvalue {i64, i1} %.w21.3, 1
  br i1 %.o21.3, label %.trap, label %.go21.3
.go21.3:
  %.r21.3 = extractvalue {i64, i1} %.w21.3, 0
  %.r21.4 = icmp slt i64 %.r21.0, %.r21.3
  br i1 %.r21.4, label %.L31, label %.L32
.L31:
  %.r31.0 = load i64, ptr %.s.long.i
  %.w31.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r31.0, i64 31)
  %.o31.1 = extractvalue {i64, i1} %.w31.1, 1
  br i1 %.o31.1, label %.trap, label %.go31.1
.go31.1:
  %.r31.1 = extractvalue {i64, i1} %.w31.1, 0
  %.r31.2 = load i64, ptr %.s.long.k
  %.w31.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r31.1, i64 %.r31.2)
  %.o31.3 = extractvalue {i64, i1} %.w31.3, 1
  br i1 %.o31.3, label %.trap, label %.go31.3
.go31.3:
  %.r31.3 = extractvalue {i64, i1} %.w31.3, 0
  %.z31.4 = icmp eq i64 1009, 0
  br i1 %.z31.4, label %.trap, label %.go31.4
.go31.4:
  %.m31.4 = icmp eq i64 %.r31.3, -9223372036854775808
  %.n31.4 = icmp eq i64 1009, -1
  %.o31.4 = and i1 %.m31.4, %.n31.4
  br i1 %.o31.4, label %.trap, label %.go31.4b
.go31.4b:
  %.r31.4 = srem i64 %.r31.3, 1009
  store i64 %.r31.4, ptr %.s.long..new.Wyve$Int64
  br label %.L33
.L33:
  %.r33.0 = load i64, ptr %.s.i64.v.count
  %.d33.1 = load ptr, ptr %.ptr.v
  %.z33.1 = load i64, ptr %.len.v
  %.r33.1 = add i64 %.z33.1, 0
  %.r33.2 = icmp uge i64 %.r33.0, %.r33.1
  br i1 %.r33.2, label %.L35, label %.L36
.L35:
  %.d35.0 = load ptr, ptr %.ptr.v
  %.z35.0 = load i64, ptr %.len.v
  %.r35.0 = add i64 %.z35.0, 0
  %.w35.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r35.0, i64 2)
  %.o35.1 = extractvalue {i64, i1} %.w35.1, 1
  br i1 %.o35.1, label %.trap, label %.go35.1
.go35.1:
  %.r35.1 = extractvalue {i64, i1} %.w35.1, 0
  %.w35.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r35.1, i64 8)
  %.o35.2 = extractvalue {i64, i1} %.w35.2, 1
  br i1 %.o35.2, label %.trap, label %.go35.2
.go35.2:
  %.r35.2 = extractvalue {i64, i1} %.w35.2, 0
  store i64 %.r35.2, ptr %.s.i64.v.length
  br label %.L37
.L37:
  %.n37.0 = load i64, ptr %.s.i64.v.length
  %.o37.0 = icmp uge i64 %.n37.0, 4611686018427387904
  br i1 %.o37.0, label %.trap, label %.go37.0
.go37.0:
  %.h37.0 = load i64, ptr %.len.v
  %.u37.0 = icmp ugt i64 %.h37.0, %.n37.0
  br i1 %.u37.0, label %.trap, label %.go37.0u
.go37.0u:
  %.f37.0 = load ptr, ptr %.ptr.v
  %.w37.0 = icmp eq ptr %.f37.0, null
  br i1 %.w37.0, label %.trap, label %.go37.0w
.go37.0w:
  %.w37.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n37.0, i64 8)
  %.o37.0y = extractvalue {i64, i1} %.w37.0y, 1
  br i1 %.o37.0y, label %.trap, label %.go37.0y
.go37.0y:
  %.y37.0 = extractvalue {i64, i1} %.w37.0y, 0
  %.g37.0 = mul i64 %.h37.0, 8
  %.d37.0 = call ptr @wyve_pool_stretch(ptr %.f37.0, i64 %.g37.0, i64 %.y37.0, i1 true)
  store ptr %.d37.0, ptr %.ptr.v
  store i64 %.n37.0, ptr %.len.v
  br label %.L38
.L38:
  %.r38.0 = load i64, ptr %.s.i64.v.count
  %.r38.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d38.2 = load ptr, ptr %.ptr.v
  %.z38.2 = load i64, ptr %.len.v
  %.o38.2 = icmp uge i64 %.r38.0, %.z38.2
  br i1 %.o38.2, label %.trap, label %.go38.2
.go38.2:
  %.p38.2 = getelementptr inbounds i64, ptr %.d38.2, i64 %.r38.0
  store i64 %.r38.1, ptr %.p38.2, align 8
  br label %.L34
.L36:
  %.r36.0 = load i64, ptr %.s.i64.v.count
  %.r36.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d36.2 = load ptr, ptr %.ptr.v
  %.z36.2 = load i64, ptr %.len.v
  %.o36.2 = icmp uge i64 %.r36.0, %.z36.2
  br i1 %.o36.2, label %.trap, label %.go36.2
.go36.2:
  %.p36.2 = getelementptr inbounds i64, ptr %.d36.2, i64 %.r36.0
  store i64 %.r36.1, ptr %.p36.2, align 8
  br label %.L34
.L34:
  %.r34.0 = load i64, ptr %.s.i64.v.count
  %.w34.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r34.0, i64 1)
  %.o34.1 = extractvalue {i64, i1} %.w34.1, 1
  br i1 %.o34.1, label %.trap, label %.go34.1
.go34.1:
  %.r34.1 = extractvalue {i64, i1} %.w34.1, 0
  store i64 %.r34.1, ptr %.s.i64.v.count
  br label %.L39
.L39:
  %.r39.0 = load i64, ptr %.s.long.i
  %.w39.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r39.0, i64 1)
  %.o39.1 = extractvalue {i64, i1} %.w39.1, 1
  br i1 %.o39.1, label %.trap, label %.go39.1
.go39.1:
  %.r39.1 = extractvalue {i64, i1} %.w39.1, 0
  store i64 %.r39.1, ptr %.s.long.i
  br label %.L18, !llvm.loop !1
.L32:
  br label %.L18, !llvm.loop !2
.L19:
  br label %.L7
.L17:
  br label %.L7
.L15:
  br label %.L7
.L13:
  br label %.L7
.L11:
  br label %.L7
.L9:
  br label %.L7
.L7:
  %.r7.0 = load i64, ptr %.s.long.i
  %.r7.1 = load i64, ptr %.s.long.a
  %.r7.2 = load i64, ptr %.s.long.n
  %.w7.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r7.1, i64 %.r7.2)
  %.o7.3 = extractvalue {i64, i1} %.w7.3, 1
  br i1 %.o7.3, label %.trap, label %.go7.3
.go7.3:
  %.r7.3 = extractvalue {i64, i1} %.w7.3, 0
  %.r7.4 = icmp slt i64 %.r7.0, %.r7.3
  br i1 %.r7.4, label %.L41, label %.L42
.L41:
  %.r41.0 = load i64, ptr %.s.long.i
  %.r41.1 = icmp sge i64 %.r41.0, -72057594037927936
  br i1 %.r41.1, label %.L43, label %.L44
.L43:
  %.r43.0 = load i64, ptr %.s.long.a
  %.r43.1 = load i64, ptr %.s.long.n
  %.w43.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r43.0, i64 %.r43.1)
  %.o43.2 = extractvalue {i64, i1} %.w43.2, 1
  br i1 %.o43.2, label %.trap, label %.go43.2
.go43.2:
  %.r43.2 = extractvalue {i64, i1} %.w43.2, 0
  %.r43.3 = icmp sle i64 %.r43.2, 72057594037927936
  br i1 %.r43.3, label %.L45, label %.L46
.L45:
  %.r45.0 = load i64, ptr %.s.long.k
  %.r45.1 = icmp sge i64 %.r45.0, -72057594037927936
  br i1 %.r45.1, label %.L47, label %.L48
.L47:
  %.r47.0 = load i64, ptr %.s.long.k
  %.r47.1 = icmp sle i64 %.r47.0, 72057594037927936
  br i1 %.r47.1, label %.L49, label %.L50
.L49:
  %.r49.0 = load i64, ptr %.s.long.i
  %.r49.1 = load i64, ptr %.s.long.a
  %.r49.2 = load i64, ptr %.s.long.n
  %.w49.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r49.1, i64 %.r49.2)
  %.o49.3 = extractvalue {i64, i1} %.w49.3, 1
  br i1 %.o49.3, label %.trap, label %.go49.3
.go49.3:
  %.r49.3 = extractvalue {i64, i1} %.w49.3, 0
  %.r49.4 = icmp slt i64 %.r49.0, %.r49.3
  br i1 %.r49.4, label %.L51, label %.L40
.L51:
  %.r51.0 = load i64, ptr %.s.i64.v.count
  %.d51.1 = load ptr, ptr %.ptr.v
  %.z51.1 = load i64, ptr %.len.v
  %.r51.1 = add i64 %.z51.1, 0
  %.r51.2 = icmp ult i64 %.r51.0, %.r51.1
  br i1 %.r51.2, label %.L53, label %.L54
.L53:
  %.r53.0 = load i64, ptr %.s.long.a
  %.r53.1 = load i64, ptr %.s.long.n
  %.w53.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r53.0, i64 %.r53.1)
  %.o53.2 = extractvalue {i64, i1} %.w53.2, 1
  br i1 %.o53.2, label %.trap, label %.go53.2
.go53.2:
  %.r53.2 = extractvalue {i64, i1} %.w53.2, 0
  %.r53.3 = load i64, ptr %.s.long.i
  %.r53.4 = sub i64 %.r53.2, %.r53.3
  %.r53.5 = add i64 %.r53.4, 0
  %.d53.6 = load ptr, ptr %.ptr.v
  %.z53.6 = load i64, ptr %.len.v
  %.r53.6 = add i64 %.z53.6, 0
  %.r53.7 = load i64, ptr %.s.i64.v.count
  %.r53.8 = sub i64 %.r53.6, %.r53.7
  %.r53.9 = call i64 @llvm.umin.i64(i64 %.r53.5, i64 %.r53.8)
  store i64 %.r53.9, ptr %.s.i64..fill.turns
  br label %.L55
.L55:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L56
.L56:
  %.r56.0 = load i64, ptr %.s.i64..fill.turn
  %.r56.1 = load i64, ptr %.s.i64..fill.turns
  %.r56.2 = icmp ult i64 %.r56.0, %.r56.1
  br i1 %.r56.2, label %.L57, label %.L52
.L57:
  %.r57.0 = load i64, ptr %.s.long.i
  %.r57.1 = mul i64 %.r57.0, 31
  %.r57.2 = load i64, ptr %.s.long.k
  %.r57.3 = add i64 %.r57.1, %.r57.2
  %.z57.4 = icmp eq i64 1009, 0
  br i1 %.z57.4, label %.trap, label %.go57.4
.go57.4:
  %.m57.4 = icmp eq i64 %.r57.3, -9223372036854775808
  %.n57.4 = icmp eq i64 1009, -1
  %.o57.4 = and i1 %.m57.4, %.n57.4
  br i1 %.o57.4, label %.trap, label %.go57.4b
.go57.4b:
  %.r57.4 = srem i64 %.r57.3, 1009
  store i64 %.r57.4, ptr %.s.long..new.Wyve$Int64
  br label %.L58
.L58:
  %.r58.0 = load i64, ptr %.s.i64.v.count
  %.r58.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d58.2 = load ptr, ptr %.ptr.v
  %.z58.2 = load i64, ptr %.len.v
  %.p58.2 = getelementptr inbounds i64, ptr %.d58.2, i64 %.r58.0
  store i64 %.r58.1, ptr %.p58.2, align 8
  br label %.L59
.L59:
  %.r59.0 = load i64, ptr %.s.i64.v.count
  %.r59.1 = add i64 %.r59.0, 1
  store i64 %.r59.1, ptr %.s.i64.v.count
  br label %.L60
.L60:
  %.r60.0 = load i64, ptr %.s.long.i
  %.r60.1 = add i64 %.r60.0, 1
  store i64 %.r60.1, ptr %.s.long.i
  br label %.L61
.L61:
  %.r61.0 = load i64, ptr %.s.i64..fill.turn
  %.r61.1 = add i64 %.r61.0, 1
  store i64 %.r61.1, ptr %.s.i64..fill.turn
  br label %.L56, !llvm.loop !3
.L54:
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.long.i
  %.r52.1 = load i64, ptr %.s.long.a
  %.r52.2 = load i64, ptr %.s.long.n
  %.w52.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r52.1, i64 %.r52.2)
  %.o52.3 = extractvalue {i64, i1} %.w52.3, 1
  br i1 %.o52.3, label %.trap, label %.go52.3
.go52.3:
  %.r52.3 = extractvalue {i64, i1} %.w52.3, 0
  %.r52.4 = icmp slt i64 %.r52.0, %.r52.3
  br i1 %.r52.4, label %.L62, label %.L63
.L62:
  %.r62.0 = load i64, ptr %.s.long.i
  %.w62.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r62.0, i64 31)
  %.o62.1 = extractvalue {i64, i1} %.w62.1, 1
  br i1 %.o62.1, label %.trap, label %.go62.1
.go62.1:
  %.r62.1 = extractvalue {i64, i1} %.w62.1, 0
  %.r62.2 = load i64, ptr %.s.long.k
  %.w62.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r62.1, i64 %.r62.2)
  %.o62.3 = extractvalue {i64, i1} %.w62.3, 1
  br i1 %.o62.3, label %.trap, label %.go62.3
.go62.3:
  %.r62.3 = extractvalue {i64, i1} %.w62.3, 0
  %.z62.4 = icmp eq i64 1009, 0
  br i1 %.z62.4, label %.trap, label %.go62.4
.go62.4:
  %.m62.4 = icmp eq i64 %.r62.3, -9223372036854775808
  %.n62.4 = icmp eq i64 1009, -1
  %.o62.4 = and i1 %.m62.4, %.n62.4
  br i1 %.o62.4, label %.trap, label %.go62.4b
.go62.4b:
  %.r62.4 = srem i64 %.r62.3, 1009
  store i64 %.r62.4, ptr %.s.long..new.Wyve$Int64
  br label %.L64
.L64:
  %.r64.0 = load i64, ptr %.s.i64.v.count
  %.d64.1 = load ptr, ptr %.ptr.v
  %.z64.1 = load i64, ptr %.len.v
  %.r64.1 = add i64 %.z64.1, 0
  %.r64.2 = icmp uge i64 %.r64.0, %.r64.1
  br i1 %.r64.2, label %.L66, label %.L67
.L66:
  %.d66.0 = load ptr, ptr %.ptr.v
  %.z66.0 = load i64, ptr %.len.v
  %.r66.0 = add i64 %.z66.0, 0
  %.w66.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r66.0, i64 2)
  %.o66.1 = extractvalue {i64, i1} %.w66.1, 1
  br i1 %.o66.1, label %.trap, label %.go66.1
.go66.1:
  %.r66.1 = extractvalue {i64, i1} %.w66.1, 0
  %.w66.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r66.1, i64 8)
  %.o66.2 = extractvalue {i64, i1} %.w66.2, 1
  br i1 %.o66.2, label %.trap, label %.go66.2
.go66.2:
  %.r66.2 = extractvalue {i64, i1} %.w66.2, 0
  store i64 %.r66.2, ptr %.s.i64.v.length
  br label %.L68
.L68:
  %.n68.0 = load i64, ptr %.s.i64.v.length
  %.o68.0 = icmp uge i64 %.n68.0, 4611686018427387904
  br i1 %.o68.0, label %.trap, label %.go68.0
.go68.0:
  %.h68.0 = load i64, ptr %.len.v
  %.u68.0 = icmp ugt i64 %.h68.0, %.n68.0
  br i1 %.u68.0, label %.trap, label %.go68.0u
.go68.0u:
  %.f68.0 = load ptr, ptr %.ptr.v
  %.w68.0 = icmp eq ptr %.f68.0, null
  br i1 %.w68.0, label %.trap, label %.go68.0w
.go68.0w:
  %.w68.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n68.0, i64 8)
  %.o68.0y = extractvalue {i64, i1} %.w68.0y, 1
  br i1 %.o68.0y, label %.trap, label %.go68.0y
.go68.0y:
  %.y68.0 = extractvalue {i64, i1} %.w68.0y, 0
  %.g68.0 = mul i64 %.h68.0, 8
  %.d68.0 = call ptr @wyve_pool_stretch(ptr %.f68.0, i64 %.g68.0, i64 %.y68.0, i1 true)
  store ptr %.d68.0, ptr %.ptr.v
  store i64 %.n68.0, ptr %.len.v
  br label %.L69
.L69:
  %.r69.0 = load i64, ptr %.s.i64.v.count
  %.r69.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d69.2 = load ptr, ptr %.ptr.v
  %.z69.2 = load i64, ptr %.len.v
  %.o69.2 = icmp uge i64 %.r69.0, %.z69.2
  br i1 %.o69.2, label %.trap, label %.go69.2
.go69.2:
  %.p69.2 = getelementptr inbounds i64, ptr %.d69.2, i64 %.r69.0
  store i64 %.r69.1, ptr %.p69.2, align 8
  br label %.L65
.L67:
  %.r67.0 = load i64, ptr %.s.i64.v.count
  %.r67.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d67.2 = load ptr, ptr %.ptr.v
  %.z67.2 = load i64, ptr %.len.v
  %.o67.2 = icmp uge i64 %.r67.0, %.z67.2
  br i1 %.o67.2, label %.trap, label %.go67.2
.go67.2:
  %.p67.2 = getelementptr inbounds i64, ptr %.d67.2, i64 %.r67.0
  store i64 %.r67.1, ptr %.p67.2, align 8
  br label %.L65
.L65:
  %.r65.0 = load i64, ptr %.s.i64.v.count
  %.w65.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r65.0, i64 1)
  %.o65.1 = extractvalue {i64, i1} %.w65.1, 1
  br i1 %.o65.1, label %.trap, label %.go65.1
.go65.1:
  %.r65.1 = extractvalue {i64, i1} %.w65.1, 0
  store i64 %.r65.1, ptr %.s.i64.v.count
  br label %.L70
.L70:
  %.r70.0 = load i64, ptr %.s.long.i
  %.w70.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r70.0, i64 1)
  %.o70.1 = extractvalue {i64, i1} %.w70.1, 1
  br i1 %.o70.1, label %.trap, label %.go70.1
.go70.1:
  %.r70.1 = extractvalue {i64, i1} %.w70.1, 0
  store i64 %.r70.1, ptr %.s.long.i
  br label %.L49, !llvm.loop !4
.L63:
  br label %.L49, !llvm.loop !5
.L50:
  br label %.L40
.L48:
  br label %.L40
.L46:
  br label %.L40
.L44:
  br label %.L40
.L42:
  br label %.L40
.L40:
  %.r40.0 = load i64, ptr %.s.long.i
  %.r40.1 = load i64, ptr %.s.long.a
  %.r40.2 = load i64, ptr %.s.long.n
  %.w40.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r40.1, i64 %.r40.2)
  %.o40.3 = extractvalue {i64, i1} %.w40.3, 1
  br i1 %.o40.3, label %.trap, label %.go40.3
.go40.3:
  %.r40.3 = extractvalue {i64, i1} %.w40.3, 0
  %.r40.4 = icmp slt i64 %.r40.0, %.r40.3
  br i1 %.r40.4, label %.L72, label %.L71
.L72:
  %.r72.0 = load i64, ptr %.s.long.i
  %.w72.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r72.0, i64 31)
  %.o72.1 = extractvalue {i64, i1} %.w72.1, 1
  br i1 %.o72.1, label %.trap, label %.go72.1
.go72.1:
  %.r72.1 = extractvalue {i64, i1} %.w72.1, 0
  %.r72.2 = load i64, ptr %.s.long.k
  %.w72.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r72.1, i64 %.r72.2)
  %.o72.3 = extractvalue {i64, i1} %.w72.3, 1
  br i1 %.o72.3, label %.trap, label %.go72.3
.go72.3:
  %.r72.3 = extractvalue {i64, i1} %.w72.3, 0
  %.z72.4 = icmp eq i64 1009, 0
  br i1 %.z72.4, label %.trap, label %.go72.4
.go72.4:
  %.m72.4 = icmp eq i64 %.r72.3, -9223372036854775808
  %.n72.4 = icmp eq i64 1009, -1
  %.o72.4 = and i1 %.m72.4, %.n72.4
  br i1 %.o72.4, label %.trap, label %.go72.4b
.go72.4b:
  %.r72.4 = srem i64 %.r72.3, 1009
  store i64 %.r72.4, ptr %.s.long..new.Wyve$Int64
  br label %.L73
.L73:
  %.r73.0 = load i64, ptr %.s.i64.v.count
  %.d73.1 = load ptr, ptr %.ptr.v
  %.z73.1 = load i64, ptr %.len.v
  %.r73.1 = add i64 %.z73.1, 0
  %.r73.2 = icmp uge i64 %.r73.0, %.r73.1
  br i1 %.r73.2, label %.L75, label %.L76
.L75:
  %.d75.0 = load ptr, ptr %.ptr.v
  %.z75.0 = load i64, ptr %.len.v
  %.r75.0 = add i64 %.z75.0, 0
  %.w75.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r75.0, i64 2)
  %.o75.1 = extractvalue {i64, i1} %.w75.1, 1
  br i1 %.o75.1, label %.trap, label %.go75.1
.go75.1:
  %.r75.1 = extractvalue {i64, i1} %.w75.1, 0
  %.w75.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r75.1, i64 8)
  %.o75.2 = extractvalue {i64, i1} %.w75.2, 1
  br i1 %.o75.2, label %.trap, label %.go75.2
.go75.2:
  %.r75.2 = extractvalue {i64, i1} %.w75.2, 0
  store i64 %.r75.2, ptr %.s.i64.v.length
  br label %.L77
.L77:
  %.n77.0 = load i64, ptr %.s.i64.v.length
  %.o77.0 = icmp uge i64 %.n77.0, 4611686018427387904
  br i1 %.o77.0, label %.trap, label %.go77.0
.go77.0:
  %.h77.0 = load i64, ptr %.len.v
  %.u77.0 = icmp ugt i64 %.h77.0, %.n77.0
  br i1 %.u77.0, label %.trap, label %.go77.0u
.go77.0u:
  %.f77.0 = load ptr, ptr %.ptr.v
  %.w77.0 = icmp eq ptr %.f77.0, null
  br i1 %.w77.0, label %.trap, label %.go77.0w
.go77.0w:
  %.w77.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n77.0, i64 8)
  %.o77.0y = extractvalue {i64, i1} %.w77.0y, 1
  br i1 %.o77.0y, label %.trap, label %.go77.0y
.go77.0y:
  %.y77.0 = extractvalue {i64, i1} %.w77.0y, 0
  %.g77.0 = mul i64 %.h77.0, 8
  %.d77.0 = call ptr @wyve_pool_stretch(ptr %.f77.0, i64 %.g77.0, i64 %.y77.0, i1 true)
  store ptr %.d77.0, ptr %.ptr.v
  store i64 %.n77.0, ptr %.len.v
  br label %.L78
.L78:
  %.r78.0 = load i64, ptr %.s.i64.v.count
  %.r78.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d78.2 = load ptr, ptr %.ptr.v
  %.z78.2 = load i64, ptr %.len.v
  %.o78.2 = icmp uge i64 %.r78.0, %.z78.2
  br i1 %.o78.2, label %.trap, label %.go78.2
.go78.2:
  %.p78.2 = getelementptr inbounds i64, ptr %.d78.2, i64 %.r78.0
  store i64 %.r78.1, ptr %.p78.2, align 8
  br label %.L74
.L76:
  %.r76.0 = load i64, ptr %.s.i64.v.count
  %.r76.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d76.2 = load ptr, ptr %.ptr.v
  %.z76.2 = load i64, ptr %.len.v
  %.o76.2 = icmp uge i64 %.r76.0, %.z76.2
  br i1 %.o76.2, label %.trap, label %.go76.2
.go76.2:
  %.p76.2 = getelementptr inbounds i64, ptr %.d76.2, i64 %.r76.0
  store i64 %.r76.1, ptr %.p76.2, align 8
  br label %.L74
.L74:
  %.r74.0 = load i64, ptr %.s.i64.v.count
  %.w74.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r74.0, i64 1)
  %.o74.1 = extractvalue {i64, i1} %.w74.1, 1
  br i1 %.o74.1, label %.trap, label %.go74.1
.go74.1:
  %.r74.1 = extractvalue {i64, i1} %.w74.1, 0
  store i64 %.r74.1, ptr %.s.i64.v.count
  br label %.L79
.L79:
  %.r79.0 = load i64, ptr %.s.long.i
  %.w79.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r79.0, i64 1)
  %.o79.1 = extractvalue {i64, i1} %.w79.1, 1
  br i1 %.o79.1, label %.trap, label %.go79.1
.go79.1:
  %.r79.1 = extractvalue {i64, i1} %.w79.1, 0
  store i64 %.r79.1, ptr %.s.long.i
  br label %.L40, !llvm.loop !6
.L71:
  %.r71.0 = load i64, ptr %.s.i64.v.count
  %.r71.1 = icmp ugt i64 %.r71.0, 0
  store i1 %.r71.1, ptr %.s.i1..c0.if
  br label %.L80
.L80:
  %.r80.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r80.0, label %.L82, label %.L83
.L82:
  %.r82.0 = load i64, ptr %.s.i64.v.count
  %.r82.1 = sub i64 %.r82.0, 1
  %.r82.2 = load i64, ptr %.s.i64.v.count
  %.r82.3 = sub i64 %.r82.2, 1
  %.r82.4 = load i64, ptr %.s.i64.v.count
  %.o82.5 = icmp ult i64 %.r82.4, 1
  br i1 %.o82.5, label %.trap, label %.go82.5
.go82.5:
  %.r82.5 = sub nuw i64 %.r82.4, 1
  %.o82.6 = icmp uge i64 %.r82.5, %.r82.2
  br i1 %.o82.6, label %.trap, label %.go82.6
.go82.6:
  %.r82.6 = sub nuw i64 %.r82.3, %.r82.5
  %.o82.7 = icmp uge i64 %.r82.6, %.r82.0
  br i1 %.o82.7, label %.trap, label %.go82.7
.go82.7:
  %.r82.7 = sub nuw i64 %.r82.1, %.r82.6
  %.d82.8 = load ptr, ptr %.ptr.v
  %.z82.8 = load i64, ptr %.len.v
  %.o82.8 = icmp uge i64 %.r82.7, %.z82.8
  br i1 %.o82.8, label %.trap, label %.go82.8
.go82.8:
  %.p82.8 = getelementptr inbounds i64, ptr %.d82.8, i64 %.r82.7
  %.r82.8 = load i64, ptr %.p82.8, align 8
  store i64 %.r82.8, ptr %.s.long..c0
  br label %.L81
.L83:
  store i64 0, ptr %.s.long..c0
  br label %.L81
.L81:
  %.r81.0 = load i64, ptr %.s.long..c0
  store i64 %.r81.0, ptr %.s.long..value
  br label %.L84
.L84:
  %.d84.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d84.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L85
.L85:
  %.r85.0 = load i64, ptr %.s.long..value
  ret i64 %.r85.0
.L86:
  %.d86.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d86.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !7
.trap:
  call void @llvm.trap()
  unreachable
}

define internal i64 @S_hash_from_by_.plain(i64 %n, i64 %a, i64 %k) nounwind align 64 {
.entry:
  %.s.long.n = alloca i64
  %.s.long.a = alloca i64
  %.s.long.k = alloca i64
  %.s.i64.v.length = alloca i64
  %.s.i64.v.count = alloca i64
  %.s.long.i = alloca i64
  %.s.i64..fill.turns = alloca i64
  %.s.i64..fill.turn = alloca i64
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
  %.r5.0 = load i64, ptr %.s.long.a
  store i64 %.r5.0, ptr %.s.long.i
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.long.a
  %.r6.1 = load i64, ptr %.s.long.n
  %.w6.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r6.0, i64 %.r6.1)
  %.o6.2 = extractvalue {i64, i1} %.w6.2, 1
  br i1 %.o6.2, label %.trap, label %.go6.2
.go6.2:
  %.r6.2 = extractvalue {i64, i1} %.w6.2, 0
  %.r6.3 = load i64, ptr %.s.long.i
  %.r6.4 = sub i64 %.r6.2, %.r6.3
  %.r6.5 = add i64 %.r6.4, 0
  %.r6.6 = icmp ult i64 32, %.r6.5
  br i1 %.r6.6, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.long.i
  %.r8.1 = load i64, ptr %.s.long.a
  %.r8.2 = load i64, ptr %.s.long.n
  %.w8.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r8.1, i64 %.r8.2)
  %.o8.3 = extractvalue {i64, i1} %.w8.3, 1
  br i1 %.o8.3, label %.trap, label %.go8.3
.go8.3:
  %.r8.3 = extractvalue {i64, i1} %.w8.3, 0
  %.r8.4 = icmp slt i64 %.r8.0, %.r8.3
  br i1 %.r8.4, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.long.i
  %.r10.1 = icmp sge i64 %.r10.0, -16777216
  br i1 %.r10.1, label %.L12, label %.L13
.L12:
  %.r12.0 = load i64, ptr %.s.long.a
  %.r12.1 = load i64, ptr %.s.long.n
  %.w12.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r12.0, i64 %.r12.1)
  %.o12.2 = extractvalue {i64, i1} %.w12.2, 1
  br i1 %.o12.2, label %.trap, label %.go12.2
.go12.2:
  %.r12.2 = extractvalue {i64, i1} %.w12.2, 0
  %.r12.3 = icmp sle i64 %.r12.2, 16777216
  br i1 %.r12.3, label %.L14, label %.L15
.L14:
  %.r14.0 = load i64, ptr %.s.long.k
  %.r14.1 = icmp sge i64 %.r14.0, -16777216
  br i1 %.r14.1, label %.L16, label %.L17
.L16:
  %.r16.0 = load i64, ptr %.s.long.k
  %.r16.1 = icmp sle i64 %.r16.0, 16777216
  br i1 %.r16.1, label %.L18, label %.L19
.L18:
  %.r18.0 = load i64, ptr %.s.long.i
  %.r18.1 = load i64, ptr %.s.long.a
  %.r18.2 = load i64, ptr %.s.long.n
  %.w18.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r18.1, i64 %.r18.2)
  %.o18.3 = extractvalue {i64, i1} %.w18.3, 1
  br i1 %.o18.3, label %.trap, label %.go18.3
.go18.3:
  %.r18.3 = extractvalue {i64, i1} %.w18.3, 0
  %.r18.4 = icmp slt i64 %.r18.0, %.r18.3
  br i1 %.r18.4, label %.L20, label %.L7
.L20:
  %.r20.0 = load i64, ptr %.s.i64.v.count
  %.d20.1 = load ptr, ptr %.ptr.v
  %.z20.1 = load i64, ptr %.len.v
  %.r20.1 = add i64 %.z20.1, 0
  %.r20.2 = icmp ult i64 %.r20.0, %.r20.1
  br i1 %.r20.2, label %.L22, label %.L23
.L22:
  %.r22.0 = load i64, ptr %.s.long.a
  %.r22.1 = load i64, ptr %.s.long.n
  %.w22.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r22.0, i64 %.r22.1)
  %.o22.2 = extractvalue {i64, i1} %.w22.2, 1
  br i1 %.o22.2, label %.trap, label %.go22.2
.go22.2:
  %.r22.2 = extractvalue {i64, i1} %.w22.2, 0
  %.r22.3 = load i64, ptr %.s.long.i
  %.r22.4 = sub i64 %.r22.2, %.r22.3
  %.r22.5 = add i64 %.r22.4, 0
  %.d22.6 = load ptr, ptr %.ptr.v
  %.z22.6 = load i64, ptr %.len.v
  %.r22.6 = add i64 %.z22.6, 0
  %.r22.7 = load i64, ptr %.s.i64.v.count
  %.r22.8 = sub i64 %.r22.6, %.r22.7
  %.r22.9 = call i64 @llvm.umin.i64(i64 %.r22.5, i64 %.r22.8)
  store i64 %.r22.9, ptr %.s.i64..fill.turns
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
  %.r26.0 = load i64, ptr %.s.long.i
  %.r26.1 = mul i64 %.r26.0, 31
  %.r26.2 = load i64, ptr %.s.long.k
  %.r26.3 = add i64 %.r26.1, %.r26.2
  %.r26.4 = select i1 true, i64 %.r26.3, i64 %.r26.3
  %.z26.5 = icmp eq i64 1009, 0
  br i1 %.z26.5, label %.trap, label %.go26.5
.go26.5:
  %.m26.5 = icmp eq i64 %.r26.4, -9223372036854775808
  %.n26.5 = icmp eq i64 1009, -1
  %.o26.5 = and i1 %.m26.5, %.n26.5
  br i1 %.o26.5, label %.trap, label %.go26.5b
.go26.5b:
  %.r26.5 = call i64 @wyve_near_srem(i64 %.r26.4, i64 1009)
  store i64 %.r26.5, ptr %.s.long..new.Wyve$Int64
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64.v.count
  %.r27.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d27.2 = load ptr, ptr %.ptr.v
  %.z27.2 = load i64, ptr %.len.v
  %.p27.2 = getelementptr inbounds i64, ptr %.d27.2, i64 %.r27.0
  store i64 %.r27.1, ptr %.p27.2, align 8
  br label %.L28
.L28:
  %.r28.0 = load i64, ptr %.s.i64.v.count
  %.r28.1 = add i64 %.r28.0, 1
  store i64 %.r28.1, ptr %.s.i64.v.count
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.long.i
  %.r29.1 = add i64 %.r29.0, 1
  store i64 %.r29.1, ptr %.s.long.i
  br label %.L30
.L30:
  %.r30.0 = load i64, ptr %.s.i64..fill.turn
  %.r30.1 = add i64 %.r30.0, 1
  store i64 %.r30.1, ptr %.s.i64..fill.turn
  br label %.L25, !llvm.loop !0
.L23:
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.long.i
  %.r21.1 = load i64, ptr %.s.long.a
  %.r21.2 = load i64, ptr %.s.long.n
  %.w21.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r21.1, i64 %.r21.2)
  %.o21.3 = extractvalue {i64, i1} %.w21.3, 1
  br i1 %.o21.3, label %.trap, label %.go21.3
.go21.3:
  %.r21.3 = extractvalue {i64, i1} %.w21.3, 0
  %.r21.4 = icmp slt i64 %.r21.0, %.r21.3
  br i1 %.r21.4, label %.L31, label %.L32
.L31:
  %.r31.0 = load i64, ptr %.s.long.i
  %.w31.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r31.0, i64 31)
  %.o31.1 = extractvalue {i64, i1} %.w31.1, 1
  br i1 %.o31.1, label %.trap, label %.go31.1
.go31.1:
  %.r31.1 = extractvalue {i64, i1} %.w31.1, 0
  %.r31.2 = load i64, ptr %.s.long.k
  %.w31.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r31.1, i64 %.r31.2)
  %.o31.3 = extractvalue {i64, i1} %.w31.3, 1
  br i1 %.o31.3, label %.trap, label %.go31.3
.go31.3:
  %.r31.3 = extractvalue {i64, i1} %.w31.3, 0
  %.z31.4 = icmp eq i64 1009, 0
  br i1 %.z31.4, label %.trap, label %.go31.4
.go31.4:
  %.m31.4 = icmp eq i64 %.r31.3, -9223372036854775808
  %.n31.4 = icmp eq i64 1009, -1
  %.o31.4 = and i1 %.m31.4, %.n31.4
  br i1 %.o31.4, label %.trap, label %.go31.4b
.go31.4b:
  %.r31.4 = srem i64 %.r31.3, 1009
  store i64 %.r31.4, ptr %.s.long..new.Wyve$Int64
  br label %.L33
.L33:
  %.r33.0 = load i64, ptr %.s.i64.v.count
  %.d33.1 = load ptr, ptr %.ptr.v
  %.z33.1 = load i64, ptr %.len.v
  %.r33.1 = add i64 %.z33.1, 0
  %.r33.2 = icmp uge i64 %.r33.0, %.r33.1
  br i1 %.r33.2, label %.L35, label %.L36
.L35:
  %.d35.0 = load ptr, ptr %.ptr.v
  %.z35.0 = load i64, ptr %.len.v
  %.r35.0 = add i64 %.z35.0, 0
  %.w35.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r35.0, i64 2)
  %.o35.1 = extractvalue {i64, i1} %.w35.1, 1
  br i1 %.o35.1, label %.trap, label %.go35.1
.go35.1:
  %.r35.1 = extractvalue {i64, i1} %.w35.1, 0
  %.w35.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r35.1, i64 8)
  %.o35.2 = extractvalue {i64, i1} %.w35.2, 1
  br i1 %.o35.2, label %.trap, label %.go35.2
.go35.2:
  %.r35.2 = extractvalue {i64, i1} %.w35.2, 0
  store i64 %.r35.2, ptr %.s.i64.v.length
  br label %.L37
.L37:
  %.n37.0 = load i64, ptr %.s.i64.v.length
  %.o37.0 = icmp uge i64 %.n37.0, 4611686018427387904
  br i1 %.o37.0, label %.trap, label %.go37.0
.go37.0:
  %.h37.0 = load i64, ptr %.len.v
  %.u37.0 = icmp ugt i64 %.h37.0, %.n37.0
  br i1 %.u37.0, label %.trap, label %.go37.0u
.go37.0u:
  %.f37.0 = load ptr, ptr %.ptr.v
  %.w37.0 = icmp eq ptr %.f37.0, null
  br i1 %.w37.0, label %.trap, label %.go37.0w
.go37.0w:
  %.w37.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n37.0, i64 8)
  %.o37.0y = extractvalue {i64, i1} %.w37.0y, 1
  br i1 %.o37.0y, label %.trap, label %.go37.0y
.go37.0y:
  %.y37.0 = extractvalue {i64, i1} %.w37.0y, 0
  %.g37.0 = mul i64 %.h37.0, 8
  %.d37.0 = call ptr @wyve_pool_stretch(ptr %.f37.0, i64 %.g37.0, i64 %.y37.0, i1 true)
  store ptr %.d37.0, ptr %.ptr.v
  store i64 %.n37.0, ptr %.len.v
  br label %.L38
.L38:
  %.r38.0 = load i64, ptr %.s.i64.v.count
  %.r38.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d38.2 = load ptr, ptr %.ptr.v
  %.z38.2 = load i64, ptr %.len.v
  %.o38.2 = icmp uge i64 %.r38.0, %.z38.2
  br i1 %.o38.2, label %.trap, label %.go38.2
.go38.2:
  %.p38.2 = getelementptr inbounds i64, ptr %.d38.2, i64 %.r38.0
  store i64 %.r38.1, ptr %.p38.2, align 8
  br label %.L34
.L36:
  %.r36.0 = load i64, ptr %.s.i64.v.count
  %.r36.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d36.2 = load ptr, ptr %.ptr.v
  %.z36.2 = load i64, ptr %.len.v
  %.o36.2 = icmp uge i64 %.r36.0, %.z36.2
  br i1 %.o36.2, label %.trap, label %.go36.2
.go36.2:
  %.p36.2 = getelementptr inbounds i64, ptr %.d36.2, i64 %.r36.0
  store i64 %.r36.1, ptr %.p36.2, align 8
  br label %.L34
.L34:
  %.r34.0 = load i64, ptr %.s.i64.v.count
  %.w34.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r34.0, i64 1)
  %.o34.1 = extractvalue {i64, i1} %.w34.1, 1
  br i1 %.o34.1, label %.trap, label %.go34.1
.go34.1:
  %.r34.1 = extractvalue {i64, i1} %.w34.1, 0
  store i64 %.r34.1, ptr %.s.i64.v.count
  br label %.L39
.L39:
  %.r39.0 = load i64, ptr %.s.long.i
  %.w39.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r39.0, i64 1)
  %.o39.1 = extractvalue {i64, i1} %.w39.1, 1
  br i1 %.o39.1, label %.trap, label %.go39.1
.go39.1:
  %.r39.1 = extractvalue {i64, i1} %.w39.1, 0
  store i64 %.r39.1, ptr %.s.long.i
  br label %.L18, !llvm.loop !1
.L32:
  br label %.L18, !llvm.loop !2
.L19:
  br label %.L7
.L17:
  br label %.L7
.L15:
  br label %.L7
.L13:
  br label %.L7
.L11:
  br label %.L7
.L9:
  br label %.L7
.L7:
  %.r7.0 = load i64, ptr %.s.long.i
  %.r7.1 = load i64, ptr %.s.long.a
  %.r7.2 = load i64, ptr %.s.long.n
  %.w7.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r7.1, i64 %.r7.2)
  %.o7.3 = extractvalue {i64, i1} %.w7.3, 1
  br i1 %.o7.3, label %.trap, label %.go7.3
.go7.3:
  %.r7.3 = extractvalue {i64, i1} %.w7.3, 0
  %.r7.4 = icmp slt i64 %.r7.0, %.r7.3
  br i1 %.r7.4, label %.L41, label %.L42
.L41:
  %.r41.0 = load i64, ptr %.s.long.i
  %.r41.1 = icmp sge i64 %.r41.0, -72057594037927936
  br i1 %.r41.1, label %.L43, label %.L44
.L43:
  %.r43.0 = load i64, ptr %.s.long.a
  %.r43.1 = load i64, ptr %.s.long.n
  %.w43.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r43.0, i64 %.r43.1)
  %.o43.2 = extractvalue {i64, i1} %.w43.2, 1
  br i1 %.o43.2, label %.trap, label %.go43.2
.go43.2:
  %.r43.2 = extractvalue {i64, i1} %.w43.2, 0
  %.r43.3 = icmp sle i64 %.r43.2, 72057594037927936
  br i1 %.r43.3, label %.L45, label %.L46
.L45:
  %.r45.0 = load i64, ptr %.s.long.k
  %.r45.1 = icmp sge i64 %.r45.0, -72057594037927936
  br i1 %.r45.1, label %.L47, label %.L48
.L47:
  %.r47.0 = load i64, ptr %.s.long.k
  %.r47.1 = icmp sle i64 %.r47.0, 72057594037927936
  br i1 %.r47.1, label %.L49, label %.L50
.L49:
  %.r49.0 = load i64, ptr %.s.long.i
  %.r49.1 = load i64, ptr %.s.long.a
  %.r49.2 = load i64, ptr %.s.long.n
  %.w49.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r49.1, i64 %.r49.2)
  %.o49.3 = extractvalue {i64, i1} %.w49.3, 1
  br i1 %.o49.3, label %.trap, label %.go49.3
.go49.3:
  %.r49.3 = extractvalue {i64, i1} %.w49.3, 0
  %.r49.4 = icmp slt i64 %.r49.0, %.r49.3
  br i1 %.r49.4, label %.L51, label %.L40
.L51:
  %.r51.0 = load i64, ptr %.s.i64.v.count
  %.d51.1 = load ptr, ptr %.ptr.v
  %.z51.1 = load i64, ptr %.len.v
  %.r51.1 = add i64 %.z51.1, 0
  %.r51.2 = icmp ult i64 %.r51.0, %.r51.1
  br i1 %.r51.2, label %.L53, label %.L54
.L53:
  %.r53.0 = load i64, ptr %.s.long.a
  %.r53.1 = load i64, ptr %.s.long.n
  %.w53.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r53.0, i64 %.r53.1)
  %.o53.2 = extractvalue {i64, i1} %.w53.2, 1
  br i1 %.o53.2, label %.trap, label %.go53.2
.go53.2:
  %.r53.2 = extractvalue {i64, i1} %.w53.2, 0
  %.r53.3 = load i64, ptr %.s.long.i
  %.r53.4 = sub i64 %.r53.2, %.r53.3
  %.r53.5 = add i64 %.r53.4, 0
  %.d53.6 = load ptr, ptr %.ptr.v
  %.z53.6 = load i64, ptr %.len.v
  %.r53.6 = add i64 %.z53.6, 0
  %.r53.7 = load i64, ptr %.s.i64.v.count
  %.r53.8 = sub i64 %.r53.6, %.r53.7
  %.r53.9 = call i64 @llvm.umin.i64(i64 %.r53.5, i64 %.r53.8)
  store i64 %.r53.9, ptr %.s.i64..fill.turns
  br label %.L55
.L55:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L56
.L56:
  %.r56.0 = load i64, ptr %.s.i64..fill.turn
  %.r56.1 = load i64, ptr %.s.i64..fill.turns
  %.r56.2 = icmp ult i64 %.r56.0, %.r56.1
  br i1 %.r56.2, label %.L57, label %.L52
.L57:
  %.r57.0 = load i64, ptr %.s.long.i
  %.r57.1 = mul i64 %.r57.0, 31
  %.r57.2 = load i64, ptr %.s.long.k
  %.r57.3 = add i64 %.r57.1, %.r57.2
  %.z57.4 = icmp eq i64 1009, 0
  br i1 %.z57.4, label %.trap, label %.go57.4
.go57.4:
  %.m57.4 = icmp eq i64 %.r57.3, -9223372036854775808
  %.n57.4 = icmp eq i64 1009, -1
  %.o57.4 = and i1 %.m57.4, %.n57.4
  br i1 %.o57.4, label %.trap, label %.go57.4b
.go57.4b:
  %.r57.4 = srem i64 %.r57.3, 1009
  store i64 %.r57.4, ptr %.s.long..new.Wyve$Int64
  br label %.L58
.L58:
  %.r58.0 = load i64, ptr %.s.i64.v.count
  %.r58.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d58.2 = load ptr, ptr %.ptr.v
  %.z58.2 = load i64, ptr %.len.v
  %.p58.2 = getelementptr inbounds i64, ptr %.d58.2, i64 %.r58.0
  store i64 %.r58.1, ptr %.p58.2, align 8
  br label %.L59
.L59:
  %.r59.0 = load i64, ptr %.s.i64.v.count
  %.r59.1 = add i64 %.r59.0, 1
  store i64 %.r59.1, ptr %.s.i64.v.count
  br label %.L60
.L60:
  %.r60.0 = load i64, ptr %.s.long.i
  %.r60.1 = add i64 %.r60.0, 1
  store i64 %.r60.1, ptr %.s.long.i
  br label %.L61
.L61:
  %.r61.0 = load i64, ptr %.s.i64..fill.turn
  %.r61.1 = add i64 %.r61.0, 1
  store i64 %.r61.1, ptr %.s.i64..fill.turn
  br label %.L56, !llvm.loop !3
.L54:
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.long.i
  %.r52.1 = load i64, ptr %.s.long.a
  %.r52.2 = load i64, ptr %.s.long.n
  %.w52.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r52.1, i64 %.r52.2)
  %.o52.3 = extractvalue {i64, i1} %.w52.3, 1
  br i1 %.o52.3, label %.trap, label %.go52.3
.go52.3:
  %.r52.3 = extractvalue {i64, i1} %.w52.3, 0
  %.r52.4 = icmp slt i64 %.r52.0, %.r52.3
  br i1 %.r52.4, label %.L62, label %.L63
.L62:
  %.r62.0 = load i64, ptr %.s.long.i
  %.w62.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r62.0, i64 31)
  %.o62.1 = extractvalue {i64, i1} %.w62.1, 1
  br i1 %.o62.1, label %.trap, label %.go62.1
.go62.1:
  %.r62.1 = extractvalue {i64, i1} %.w62.1, 0
  %.r62.2 = load i64, ptr %.s.long.k
  %.w62.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r62.1, i64 %.r62.2)
  %.o62.3 = extractvalue {i64, i1} %.w62.3, 1
  br i1 %.o62.3, label %.trap, label %.go62.3
.go62.3:
  %.r62.3 = extractvalue {i64, i1} %.w62.3, 0
  %.z62.4 = icmp eq i64 1009, 0
  br i1 %.z62.4, label %.trap, label %.go62.4
.go62.4:
  %.m62.4 = icmp eq i64 %.r62.3, -9223372036854775808
  %.n62.4 = icmp eq i64 1009, -1
  %.o62.4 = and i1 %.m62.4, %.n62.4
  br i1 %.o62.4, label %.trap, label %.go62.4b
.go62.4b:
  %.r62.4 = srem i64 %.r62.3, 1009
  store i64 %.r62.4, ptr %.s.long..new.Wyve$Int64
  br label %.L64
.L64:
  %.r64.0 = load i64, ptr %.s.i64.v.count
  %.d64.1 = load ptr, ptr %.ptr.v
  %.z64.1 = load i64, ptr %.len.v
  %.r64.1 = add i64 %.z64.1, 0
  %.r64.2 = icmp uge i64 %.r64.0, %.r64.1
  br i1 %.r64.2, label %.L66, label %.L67
.L66:
  %.d66.0 = load ptr, ptr %.ptr.v
  %.z66.0 = load i64, ptr %.len.v
  %.r66.0 = add i64 %.z66.0, 0
  %.w66.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r66.0, i64 2)
  %.o66.1 = extractvalue {i64, i1} %.w66.1, 1
  br i1 %.o66.1, label %.trap, label %.go66.1
.go66.1:
  %.r66.1 = extractvalue {i64, i1} %.w66.1, 0
  %.w66.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r66.1, i64 8)
  %.o66.2 = extractvalue {i64, i1} %.w66.2, 1
  br i1 %.o66.2, label %.trap, label %.go66.2
.go66.2:
  %.r66.2 = extractvalue {i64, i1} %.w66.2, 0
  store i64 %.r66.2, ptr %.s.i64.v.length
  br label %.L68
.L68:
  %.n68.0 = load i64, ptr %.s.i64.v.length
  %.o68.0 = icmp uge i64 %.n68.0, 4611686018427387904
  br i1 %.o68.0, label %.trap, label %.go68.0
.go68.0:
  %.h68.0 = load i64, ptr %.len.v
  %.u68.0 = icmp ugt i64 %.h68.0, %.n68.0
  br i1 %.u68.0, label %.trap, label %.go68.0u
.go68.0u:
  %.f68.0 = load ptr, ptr %.ptr.v
  %.w68.0 = icmp eq ptr %.f68.0, null
  br i1 %.w68.0, label %.trap, label %.go68.0w
.go68.0w:
  %.w68.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n68.0, i64 8)
  %.o68.0y = extractvalue {i64, i1} %.w68.0y, 1
  br i1 %.o68.0y, label %.trap, label %.go68.0y
.go68.0y:
  %.y68.0 = extractvalue {i64, i1} %.w68.0y, 0
  %.g68.0 = mul i64 %.h68.0, 8
  %.d68.0 = call ptr @wyve_pool_stretch(ptr %.f68.0, i64 %.g68.0, i64 %.y68.0, i1 true)
  store ptr %.d68.0, ptr %.ptr.v
  store i64 %.n68.0, ptr %.len.v
  br label %.L69
.L69:
  %.r69.0 = load i64, ptr %.s.i64.v.count
  %.r69.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d69.2 = load ptr, ptr %.ptr.v
  %.z69.2 = load i64, ptr %.len.v
  %.o69.2 = icmp uge i64 %.r69.0, %.z69.2
  br i1 %.o69.2, label %.trap, label %.go69.2
.go69.2:
  %.p69.2 = getelementptr inbounds i64, ptr %.d69.2, i64 %.r69.0
  store i64 %.r69.1, ptr %.p69.2, align 8
  br label %.L65
.L67:
  %.r67.0 = load i64, ptr %.s.i64.v.count
  %.r67.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d67.2 = load ptr, ptr %.ptr.v
  %.z67.2 = load i64, ptr %.len.v
  %.o67.2 = icmp uge i64 %.r67.0, %.z67.2
  br i1 %.o67.2, label %.trap, label %.go67.2
.go67.2:
  %.p67.2 = getelementptr inbounds i64, ptr %.d67.2, i64 %.r67.0
  store i64 %.r67.1, ptr %.p67.2, align 8
  br label %.L65
.L65:
  %.r65.0 = load i64, ptr %.s.i64.v.count
  %.w65.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r65.0, i64 1)
  %.o65.1 = extractvalue {i64, i1} %.w65.1, 1
  br i1 %.o65.1, label %.trap, label %.go65.1
.go65.1:
  %.r65.1 = extractvalue {i64, i1} %.w65.1, 0
  store i64 %.r65.1, ptr %.s.i64.v.count
  br label %.L70
.L70:
  %.r70.0 = load i64, ptr %.s.long.i
  %.w70.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r70.0, i64 1)
  %.o70.1 = extractvalue {i64, i1} %.w70.1, 1
  br i1 %.o70.1, label %.trap, label %.go70.1
.go70.1:
  %.r70.1 = extractvalue {i64, i1} %.w70.1, 0
  store i64 %.r70.1, ptr %.s.long.i
  br label %.L49, !llvm.loop !4
.L63:
  br label %.L49, !llvm.loop !5
.L50:
  br label %.L40
.L48:
  br label %.L40
.L46:
  br label %.L40
.L44:
  br label %.L40
.L42:
  br label %.L40
.L40:
  %.r40.0 = load i64, ptr %.s.long.i
  %.r40.1 = load i64, ptr %.s.long.a
  %.r40.2 = load i64, ptr %.s.long.n
  %.w40.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r40.1, i64 %.r40.2)
  %.o40.3 = extractvalue {i64, i1} %.w40.3, 1
  br i1 %.o40.3, label %.trap, label %.go40.3
.go40.3:
  %.r40.3 = extractvalue {i64, i1} %.w40.3, 0
  %.r40.4 = icmp slt i64 %.r40.0, %.r40.3
  br i1 %.r40.4, label %.L72, label %.L71
.L72:
  %.r72.0 = load i64, ptr %.s.long.i
  %.w72.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r72.0, i64 31)
  %.o72.1 = extractvalue {i64, i1} %.w72.1, 1
  br i1 %.o72.1, label %.trap, label %.go72.1
.go72.1:
  %.r72.1 = extractvalue {i64, i1} %.w72.1, 0
  %.r72.2 = load i64, ptr %.s.long.k
  %.w72.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r72.1, i64 %.r72.2)
  %.o72.3 = extractvalue {i64, i1} %.w72.3, 1
  br i1 %.o72.3, label %.trap, label %.go72.3
.go72.3:
  %.r72.3 = extractvalue {i64, i1} %.w72.3, 0
  %.z72.4 = icmp eq i64 1009, 0
  br i1 %.z72.4, label %.trap, label %.go72.4
.go72.4:
  %.m72.4 = icmp eq i64 %.r72.3, -9223372036854775808
  %.n72.4 = icmp eq i64 1009, -1
  %.o72.4 = and i1 %.m72.4, %.n72.4
  br i1 %.o72.4, label %.trap, label %.go72.4b
.go72.4b:
  %.r72.4 = srem i64 %.r72.3, 1009
  store i64 %.r72.4, ptr %.s.long..new.Wyve$Int64
  br label %.L73
.L73:
  %.r73.0 = load i64, ptr %.s.i64.v.count
  %.d73.1 = load ptr, ptr %.ptr.v
  %.z73.1 = load i64, ptr %.len.v
  %.r73.1 = add i64 %.z73.1, 0
  %.r73.2 = icmp uge i64 %.r73.0, %.r73.1
  br i1 %.r73.2, label %.L75, label %.L76
.L75:
  %.d75.0 = load ptr, ptr %.ptr.v
  %.z75.0 = load i64, ptr %.len.v
  %.r75.0 = add i64 %.z75.0, 0
  %.w75.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r75.0, i64 2)
  %.o75.1 = extractvalue {i64, i1} %.w75.1, 1
  br i1 %.o75.1, label %.trap, label %.go75.1
.go75.1:
  %.r75.1 = extractvalue {i64, i1} %.w75.1, 0
  %.w75.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r75.1, i64 8)
  %.o75.2 = extractvalue {i64, i1} %.w75.2, 1
  br i1 %.o75.2, label %.trap, label %.go75.2
.go75.2:
  %.r75.2 = extractvalue {i64, i1} %.w75.2, 0
  store i64 %.r75.2, ptr %.s.i64.v.length
  br label %.L77
.L77:
  %.n77.0 = load i64, ptr %.s.i64.v.length
  %.o77.0 = icmp uge i64 %.n77.0, 4611686018427387904
  br i1 %.o77.0, label %.trap, label %.go77.0
.go77.0:
  %.h77.0 = load i64, ptr %.len.v
  %.u77.0 = icmp ugt i64 %.h77.0, %.n77.0
  br i1 %.u77.0, label %.trap, label %.go77.0u
.go77.0u:
  %.f77.0 = load ptr, ptr %.ptr.v
  %.w77.0 = icmp eq ptr %.f77.0, null
  br i1 %.w77.0, label %.trap, label %.go77.0w
.go77.0w:
  %.w77.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n77.0, i64 8)
  %.o77.0y = extractvalue {i64, i1} %.w77.0y, 1
  br i1 %.o77.0y, label %.trap, label %.go77.0y
.go77.0y:
  %.y77.0 = extractvalue {i64, i1} %.w77.0y, 0
  %.g77.0 = mul i64 %.h77.0, 8
  %.d77.0 = call ptr @wyve_pool_stretch(ptr %.f77.0, i64 %.g77.0, i64 %.y77.0, i1 true)
  store ptr %.d77.0, ptr %.ptr.v
  store i64 %.n77.0, ptr %.len.v
  br label %.L78
.L78:
  %.r78.0 = load i64, ptr %.s.i64.v.count
  %.r78.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d78.2 = load ptr, ptr %.ptr.v
  %.z78.2 = load i64, ptr %.len.v
  %.o78.2 = icmp uge i64 %.r78.0, %.z78.2
  br i1 %.o78.2, label %.trap, label %.go78.2
.go78.2:
  %.p78.2 = getelementptr inbounds i64, ptr %.d78.2, i64 %.r78.0
  store i64 %.r78.1, ptr %.p78.2, align 8
  br label %.L74
.L76:
  %.r76.0 = load i64, ptr %.s.i64.v.count
  %.r76.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d76.2 = load ptr, ptr %.ptr.v
  %.z76.2 = load i64, ptr %.len.v
  %.o76.2 = icmp uge i64 %.r76.0, %.z76.2
  br i1 %.o76.2, label %.trap, label %.go76.2
.go76.2:
  %.p76.2 = getelementptr inbounds i64, ptr %.d76.2, i64 %.r76.0
  store i64 %.r76.1, ptr %.p76.2, align 8
  br label %.L74
.L74:
  %.r74.0 = load i64, ptr %.s.i64.v.count
  %.w74.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r74.0, i64 1)
  %.o74.1 = extractvalue {i64, i1} %.w74.1, 1
  br i1 %.o74.1, label %.trap, label %.go74.1
.go74.1:
  %.r74.1 = extractvalue {i64, i1} %.w74.1, 0
  store i64 %.r74.1, ptr %.s.i64.v.count
  br label %.L79
.L79:
  %.r79.0 = load i64, ptr %.s.long.i
  %.w79.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r79.0, i64 1)
  %.o79.1 = extractvalue {i64, i1} %.w79.1, 1
  br i1 %.o79.1, label %.trap, label %.go79.1
.go79.1:
  %.r79.1 = extractvalue {i64, i1} %.w79.1, 0
  store i64 %.r79.1, ptr %.s.long.i
  br label %.L40, !llvm.loop !6
.L71:
  %.r71.0 = load i64, ptr %.s.i64.v.count
  %.r71.1 = icmp ugt i64 %.r71.0, 0
  store i1 %.r71.1, ptr %.s.i1..c0.if
  br label %.L80
.L80:
  %.r80.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r80.0, label %.L82, label %.L83
.L82:
  %.r82.0 = load i64, ptr %.s.i64.v.count
  %.r82.1 = sub i64 %.r82.0, 1
  %.r82.2 = load i64, ptr %.s.i64.v.count
  %.r82.3 = sub i64 %.r82.2, 1
  %.r82.4 = load i64, ptr %.s.i64.v.count
  %.o82.5 = icmp ult i64 %.r82.4, 1
  br i1 %.o82.5, label %.trap, label %.go82.5
.go82.5:
  %.r82.5 = sub nuw i64 %.r82.4, 1
  %.o82.6 = icmp uge i64 %.r82.5, %.r82.2
  br i1 %.o82.6, label %.trap, label %.go82.6
.go82.6:
  %.r82.6 = sub nuw i64 %.r82.3, %.r82.5
  %.o82.7 = icmp uge i64 %.r82.6, %.r82.0
  br i1 %.o82.7, label %.trap, label %.go82.7
.go82.7:
  %.r82.7 = sub nuw i64 %.r82.1, %.r82.6
  %.d82.8 = load ptr, ptr %.ptr.v
  %.z82.8 = load i64, ptr %.len.v
  %.o82.8 = icmp uge i64 %.r82.7, %.z82.8
  br i1 %.o82.8, label %.trap, label %.go82.8
.go82.8:
  %.p82.8 = getelementptr inbounds i64, ptr %.d82.8, i64 %.r82.7
  %.r82.8 = load i64, ptr %.p82.8, align 8
  store i64 %.r82.8, ptr %.s.long..c0
  br label %.L81
.L83:
  store i64 0, ptr %.s.long..c0
  br label %.L81
.L81:
  %.r81.0 = load i64, ptr %.s.long..c0
  store i64 %.r81.0, ptr %.s.long..value
  br label %.L84
.L84:
  %.d84.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d84.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L85
.L85:
  %.r85.0 = load i64, ptr %.s.long..value
  ret i64 %.r85.0
.L86:
  %.d86.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d86.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !7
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
  br label %.L25, !llvm.loop !15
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
  br label %.L18, !llvm.loop !16
.L32:
  br label %.L18, !llvm.loop !17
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
  br label %.L11, !llvm.loop !18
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
  br label %.L1, !llvm.loop !19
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
  %.r6.0 = load i64, ptr %.s.i64.n
  %.r6.1 = load i64, ptr %.s.i64.i
  %.r6.2 = sub i64 %.r6.0, %.r6.1
  %.r6.3 = icmp ult i64 32, %.r6.2
  br i1 %.r6.3, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.i
  %.r8.1 = load i64, ptr %.s.i64.n
  %.r8.2 = icmp ult i64 %.r8.0, %.r8.1
  br i1 %.r8.2, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.i64.n
  %.r10.1 = icmp ule i64 %.r10.0, 67108864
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
  %.r20.1 = select i1 true, i64 %.r20.0, i64 %.r20.0
  %.z20.2 = icmp eq i64 60, 0
  br i1 %.z20.2, label %.trap, label %.go20.2
.go20.2:
  %.r20.2 = call i64 @wyve_near_urem_short(i64 %.r20.1, i64 60)
  store i64 %.r20.2, ptr %.s.i64..new.Wyve$UInteger
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.i64.v.count
  %.r21.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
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
  br label %.L19, !llvm.loop !27
.L17:
  br label %.L15
.L15:
  %.r15.0 = load i64, ptr %.s.i64.i
  %.r15.1 = load i64, ptr %.s.i64.n
  %.r15.2 = icmp ult i64 %.r15.0, %.r15.1
  br i1 %.r15.2, label %.L25, label %.L26
.L25:
  %.r25.0 = load i64, ptr %.s.i64.i
  %.z25.1 = icmp eq i64 60, 0
  br i1 %.z25.1, label %.trap, label %.go25.1
.go25.1:
  %.r25.1 = urem i64 %.r25.0, 60
  store i64 %.r25.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L27
.L27:
  %.a27.0 = load i64, ptr %.s.i64.v.count
  %.b27.0 = load i64, ptr %.s.i64.i
  %.c27.0 = icmp ule i64 %.a27.0, %.b27.0
  call void @llvm.assume(i1 %.c27.0)
  br label %.L28
.L28:
  %.r28.0 = load i64, ptr %.s.i64.v.count
  %.d28.1 = load ptr, ptr %.ptr.v
  %.z28.1 = load i64, ptr %.len.v
  %.r28.1 = add i64 %.z28.1, 0
  %.r28.2 = icmp uge i64 %.r28.0, %.r28.1
  br i1 %.r28.2, label %.L30, label %.L31
.L30:
  %.d30.0 = load ptr, ptr %.ptr.v
  %.z30.0 = load i64, ptr %.len.v
  %.r30.0 = add i64 %.z30.0, 0
  %.w30.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r30.0, i64 2)
  %.o30.1 = extractvalue {i64, i1} %.w30.1, 1
  br i1 %.o30.1, label %.trap, label %.go30.1
.go30.1:
  %.r30.1 = extractvalue {i64, i1} %.w30.1, 0
  %.w30.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r30.1, i64 8)
  %.o30.2 = extractvalue {i64, i1} %.w30.2, 1
  br i1 %.o30.2, label %.trap, label %.go30.2
.go30.2:
  %.r30.2 = extractvalue {i64, i1} %.w30.2, 0
  store i64 %.r30.2, ptr %.s.i64.v.length
  br label %.L32
.L32:
  %.n32.0 = load i64, ptr %.s.i64.v.length
  %.o32.0 = icmp uge i64 %.n32.0, 4611686018427387904
  br i1 %.o32.0, label %.trap, label %.go32.0
.go32.0:
  %.h32.0 = load i64, ptr %.len.v
  %.u32.0 = icmp ugt i64 %.h32.0, %.n32.0
  br i1 %.u32.0, label %.trap, label %.go32.0u
.go32.0u:
  %.f32.0 = load ptr, ptr %.ptr.v
  %.w32.0 = icmp eq ptr %.f32.0, null
  br i1 %.w32.0, label %.trap, label %.go32.0w
.go32.0w:
  %.w32.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n32.0, i64 8)
  %.o32.0y = extractvalue {i64, i1} %.w32.0y, 1
  br i1 %.o32.0y, label %.trap, label %.go32.0y
.go32.0y:
  %.y32.0 = extractvalue {i64, i1} %.w32.0y, 0
  %.g32.0 = mul i64 %.h32.0, 8
  %.d32.0 = call ptr @wyve_pool_stretch(ptr %.f32.0, i64 %.g32.0, i64 %.y32.0, i1 true)
  store ptr %.d32.0, ptr %.ptr.v
  store i64 %.n32.0, ptr %.len.v
  br label %.L33
.L33:
  %.r33.0 = load i64, ptr %.s.i64.v.count
  %.r33.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d33.2 = load ptr, ptr %.ptr.v
  %.z33.2 = load i64, ptr %.len.v
  %.o33.2 = icmp uge i64 %.r33.0, %.z33.2
  br i1 %.o33.2, label %.trap, label %.go33.2
.go33.2:
  %.p33.2 = getelementptr inbounds i64, ptr %.d33.2, i64 %.r33.0
  store i64 %.r33.1, ptr %.p33.2, align 8
  br label %.L29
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
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.i64.v.count
  %.r29.1 = add i64 %.r29.0, 1
  store i64 %.r29.1, ptr %.s.i64.v.count
  br label %.L34
.L34:
  %.r34.0 = load i64, ptr %.s.i64.i
  %.r34.1 = add i64 %.r34.0, 1
  store i64 %.r34.1, ptr %.s.i64.i
  br label %.L12, !llvm.loop !28
.L26:
  br label %.L12, !llvm.loop !29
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
  br i1 %.r7.2, label %.L36, label %.L37
.L36:
  %.r36.0 = load i64, ptr %.s.i64.n
  %.r36.1 = icmp ule i64 %.r36.0, 72057594037927936
  br i1 %.r36.1, label %.L38, label %.L39
.L38:
  %.r38.0 = load i64, ptr %.s.i64.i
  %.r38.1 = load i64, ptr %.s.i64.n
  %.r38.2 = icmp ult i64 %.r38.0, %.r38.1
  br i1 %.r38.2, label %.L40, label %.L35
.L40:
  %.r40.0 = load i64, ptr %.s.i64.v.count
  %.d40.1 = load ptr, ptr %.ptr.v
  %.z40.1 = load i64, ptr %.len.v
  %.r40.1 = add i64 %.z40.1, 0
  %.r40.2 = icmp ult i64 %.r40.0, %.r40.1
  br i1 %.r40.2, label %.L42, label %.L43
.L42:
  %.r42.0 = load i64, ptr %.s.i64.n
  %.r42.1 = load i64, ptr %.s.i64.i
  %.r42.2 = sub i64 %.r42.0, %.r42.1
  %.d42.3 = load ptr, ptr %.ptr.v
  %.z42.3 = load i64, ptr %.len.v
  %.r42.3 = add i64 %.z42.3, 0
  %.r42.4 = load i64, ptr %.s.i64.v.count
  %.r42.5 = sub i64 %.r42.3, %.r42.4
  %.r42.6 = call i64 @llvm.umin.i64(i64 %.r42.2, i64 %.r42.5)
  store i64 %.r42.6, ptr %.s.i64..fill.turns
  br label %.L44
.L44:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L45
.L45:
  %.r45.0 = load i64, ptr %.s.i64..fill.turn
  %.r45.1 = load i64, ptr %.s.i64..fill.turns
  %.r45.2 = icmp ult i64 %.r45.0, %.r45.1
  br i1 %.r45.2, label %.L46, label %.L41
.L46:
  %.r46.0 = load i64, ptr %.s.i64.i
  %.z46.1 = icmp eq i64 60, 0
  br i1 %.z46.1, label %.trap, label %.go46.1
.go46.1:
  %.r46.1 = urem i64 %.r46.0, 60
  store i64 %.r46.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L47
.L47:
  %.r47.0 = load i64, ptr %.s.i64.v.count
  %.r47.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d47.2 = load ptr, ptr %.ptr.v
  %.z47.2 = load i64, ptr %.len.v
  %.p47.2 = getelementptr inbounds i64, ptr %.d47.2, i64 %.r47.0
  store i64 %.r47.1, ptr %.p47.2, align 8
  br label %.L48
.L48:
  %.r48.0 = load i64, ptr %.s.i64.v.count
  %.r48.1 = add i64 %.r48.0, 1
  store i64 %.r48.1, ptr %.s.i64.v.count
  br label %.L49
.L49:
  %.r49.0 = load i64, ptr %.s.i64.i
  %.r49.1 = add i64 %.r49.0, 1
  store i64 %.r49.1, ptr %.s.i64.i
  br label %.L50
.L50:
  %.r50.0 = load i64, ptr %.s.i64..fill.turn
  %.r50.1 = add i64 %.r50.0, 1
  store i64 %.r50.1, ptr %.s.i64..fill.turn
  br label %.L45, !llvm.loop !30
.L43:
  br label %.L41
.L41:
  %.r41.0 = load i64, ptr %.s.i64.i
  %.r41.1 = load i64, ptr %.s.i64.n
  %.r41.2 = icmp ult i64 %.r41.0, %.r41.1
  br i1 %.r41.2, label %.L51, label %.L52
.L51:
  %.r51.0 = load i64, ptr %.s.i64.i
  %.z51.1 = icmp eq i64 60, 0
  br i1 %.z51.1, label %.trap, label %.go51.1
.go51.1:
  %.r51.1 = urem i64 %.r51.0, 60
  store i64 %.r51.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L53
.L53:
  %.a53.0 = load i64, ptr %.s.i64.v.count
  %.b53.0 = load i64, ptr %.s.i64.i
  %.c53.0 = icmp ule i64 %.a53.0, %.b53.0
  call void @llvm.assume(i1 %.c53.0)
  br label %.L54
.L54:
  %.r54.0 = load i64, ptr %.s.i64.v.count
  %.d54.1 = load ptr, ptr %.ptr.v
  %.z54.1 = load i64, ptr %.len.v
  %.r54.1 = add i64 %.z54.1, 0
  %.r54.2 = icmp uge i64 %.r54.0, %.r54.1
  br i1 %.r54.2, label %.L56, label %.L57
.L56:
  %.d56.0 = load ptr, ptr %.ptr.v
  %.z56.0 = load i64, ptr %.len.v
  %.r56.0 = add i64 %.z56.0, 0
  %.w56.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r56.0, i64 2)
  %.o56.1 = extractvalue {i64, i1} %.w56.1, 1
  br i1 %.o56.1, label %.trap, label %.go56.1
.go56.1:
  %.r56.1 = extractvalue {i64, i1} %.w56.1, 0
  %.w56.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r56.1, i64 8)
  %.o56.2 = extractvalue {i64, i1} %.w56.2, 1
  br i1 %.o56.2, label %.trap, label %.go56.2
.go56.2:
  %.r56.2 = extractvalue {i64, i1} %.w56.2, 0
  store i64 %.r56.2, ptr %.s.i64.v.length
  br label %.L58
.L58:
  %.n58.0 = load i64, ptr %.s.i64.v.length
  %.o58.0 = icmp uge i64 %.n58.0, 4611686018427387904
  br i1 %.o58.0, label %.trap, label %.go58.0
.go58.0:
  %.h58.0 = load i64, ptr %.len.v
  %.u58.0 = icmp ugt i64 %.h58.0, %.n58.0
  br i1 %.u58.0, label %.trap, label %.go58.0u
.go58.0u:
  %.f58.0 = load ptr, ptr %.ptr.v
  %.w58.0 = icmp eq ptr %.f58.0, null
  br i1 %.w58.0, label %.trap, label %.go58.0w
.go58.0w:
  %.w58.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n58.0, i64 8)
  %.o58.0y = extractvalue {i64, i1} %.w58.0y, 1
  br i1 %.o58.0y, label %.trap, label %.go58.0y
.go58.0y:
  %.y58.0 = extractvalue {i64, i1} %.w58.0y, 0
  %.g58.0 = mul i64 %.h58.0, 8
  %.d58.0 = call ptr @wyve_pool_stretch(ptr %.f58.0, i64 %.g58.0, i64 %.y58.0, i1 true)
  store ptr %.d58.0, ptr %.ptr.v
  store i64 %.n58.0, ptr %.len.v
  br label %.L59
.L59:
  %.r59.0 = load i64, ptr %.s.i64.v.count
  %.r59.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d59.2 = load ptr, ptr %.ptr.v
  %.z59.2 = load i64, ptr %.len.v
  %.o59.2 = icmp uge i64 %.r59.0, %.z59.2
  br i1 %.o59.2, label %.trap, label %.go59.2
.go59.2:
  %.p59.2 = getelementptr inbounds i64, ptr %.d59.2, i64 %.r59.0
  store i64 %.r59.1, ptr %.p59.2, align 8
  br label %.L55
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
  br label %.L55
.L55:
  %.r55.0 = load i64, ptr %.s.i64.v.count
  %.r55.1 = add i64 %.r55.0, 1
  store i64 %.r55.1, ptr %.s.i64.v.count
  br label %.L60
.L60:
  %.r60.0 = load i64, ptr %.s.i64.i
  %.r60.1 = add i64 %.r60.0, 1
  store i64 %.r60.1, ptr %.s.i64.i
  br label %.L38, !llvm.loop !31
.L52:
  br label %.L38, !llvm.loop !32
.L39:
  br label %.L35
.L37:
  br label %.L35
.L35:
  %.r35.0 = load i64, ptr %.s.i64.i
  %.r35.1 = load i64, ptr %.s.i64.n
  %.r35.2 = icmp ult i64 %.r35.0, %.r35.1
  br i1 %.r35.2, label %.L62, label %.L61
.L62:
  %.r62.0 = load i64, ptr %.s.i64.i
  %.z62.1 = icmp eq i64 60, 0
  br i1 %.z62.1, label %.trap, label %.go62.1
.go62.1:
  %.r62.1 = urem i64 %.r62.0, 60
  store i64 %.r62.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L63
.L63:
  %.a63.0 = load i64, ptr %.s.i64.v.count
  %.b63.0 = load i64, ptr %.s.i64.i
  %.c63.0 = icmp ule i64 %.a63.0, %.b63.0
  call void @llvm.assume(i1 %.c63.0)
  br label %.L64
.L64:
  %.r64.0 = load i64, ptr %.s.i64.v.count
  %.d64.1 = load ptr, ptr %.ptr.v
  %.z64.1 = load i64, ptr %.len.v
  %.r64.1 = add i64 %.z64.1, 0
  %.r64.2 = icmp uge i64 %.r64.0, %.r64.1
  br i1 %.r64.2, label %.L66, label %.L67
.L66:
  %.d66.0 = load ptr, ptr %.ptr.v
  %.z66.0 = load i64, ptr %.len.v
  %.r66.0 = add i64 %.z66.0, 0
  %.w66.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r66.0, i64 2)
  %.o66.1 = extractvalue {i64, i1} %.w66.1, 1
  br i1 %.o66.1, label %.trap, label %.go66.1
.go66.1:
  %.r66.1 = extractvalue {i64, i1} %.w66.1, 0
  %.w66.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r66.1, i64 8)
  %.o66.2 = extractvalue {i64, i1} %.w66.2, 1
  br i1 %.o66.2, label %.trap, label %.go66.2
.go66.2:
  %.r66.2 = extractvalue {i64, i1} %.w66.2, 0
  store i64 %.r66.2, ptr %.s.i64.v.length
  br label %.L68
.L68:
  %.n68.0 = load i64, ptr %.s.i64.v.length
  %.o68.0 = icmp uge i64 %.n68.0, 4611686018427387904
  br i1 %.o68.0, label %.trap, label %.go68.0
.go68.0:
  %.h68.0 = load i64, ptr %.len.v
  %.u68.0 = icmp ugt i64 %.h68.0, %.n68.0
  br i1 %.u68.0, label %.trap, label %.go68.0u
.go68.0u:
  %.f68.0 = load ptr, ptr %.ptr.v
  %.w68.0 = icmp eq ptr %.f68.0, null
  br i1 %.w68.0, label %.trap, label %.go68.0w
.go68.0w:
  %.w68.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n68.0, i64 8)
  %.o68.0y = extractvalue {i64, i1} %.w68.0y, 1
  br i1 %.o68.0y, label %.trap, label %.go68.0y
.go68.0y:
  %.y68.0 = extractvalue {i64, i1} %.w68.0y, 0
  %.g68.0 = mul i64 %.h68.0, 8
  %.d68.0 = call ptr @wyve_pool_stretch(ptr %.f68.0, i64 %.g68.0, i64 %.y68.0, i1 true)
  store ptr %.d68.0, ptr %.ptr.v
  store i64 %.n68.0, ptr %.len.v
  br label %.L69
.L69:
  %.r69.0 = load i64, ptr %.s.i64.v.count
  %.r69.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d69.2 = load ptr, ptr %.ptr.v
  %.z69.2 = load i64, ptr %.len.v
  %.o69.2 = icmp uge i64 %.r69.0, %.z69.2
  br i1 %.o69.2, label %.trap, label %.go69.2
.go69.2:
  %.p69.2 = getelementptr inbounds i64, ptr %.d69.2, i64 %.r69.0
  store i64 %.r69.1, ptr %.p69.2, align 8
  br label %.L65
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
  br label %.L65
.L65:
  %.r65.0 = load i64, ptr %.s.i64.v.count
  %.r65.1 = add i64 %.r65.0, 1
  store i64 %.r65.1, ptr %.s.i64.v.count
  br label %.L70
.L70:
  %.r70.0 = load i64, ptr %.s.i64.i
  %.r70.1 = add i64 %.r70.0, 1
  store i64 %.r70.1, ptr %.s.i64.i
  br label %.L35, !llvm.loop !33
.L61:
  %.r61.0 = load i64, ptr %.s.i64.v.count
  %.r61.1 = icmp ugt i64 %.r61.0, 0
  store i1 %.r61.1, ptr %.s.i1..c0.if
  br label %.L71
.L71:
  %.r71.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r71.0, label %.L73, label %.L74
.L73:
  %.r73.0 = load i64, ptr %.s.i64.v.count
  %.r73.1 = sub i64 %.r73.0, 1
  %.r73.2 = load i64, ptr %.s.i64.v.count
  %.r73.3 = sub i64 %.r73.2, 1
  %.r73.4 = load i64, ptr %.s.i64.v.count
  %.o73.5 = icmp ult i64 %.r73.4, 1
  br i1 %.o73.5, label %.trap, label %.go73.5
.go73.5:
  %.r73.5 = sub nuw i64 %.r73.4, 1
  %.o73.6 = icmp uge i64 %.r73.5, %.r73.2
  br i1 %.o73.6, label %.trap, label %.go73.6
.go73.6:
  %.r73.6 = sub nuw i64 %.r73.3, %.r73.5
  %.o73.7 = icmp uge i64 %.r73.6, %.r73.0
  br i1 %.o73.7, label %.trap, label %.go73.7
.go73.7:
  %.r73.7 = sub nuw i64 %.r73.1, %.r73.6
  %.d73.8 = load ptr, ptr %.ptr.v
  %.z73.8 = load i64, ptr %.len.v
  %.o73.8 = icmp uge i64 %.r73.7, %.z73.8
  br i1 %.o73.8, label %.trap, label %.go73.8
.go73.8:
  %.p73.8 = getelementptr inbounds i64, ptr %.d73.8, i64 %.r73.7
  %.r73.8 = load i64, ptr %.p73.8, align 8
  %.o73.9 = icmp slt i64 %.r73.8, 0
  br i1 %.o73.9, label %.trap, label %.go73.9
.go73.9:
  %.r73.9 = add i64 %.r73.8, 0
  store i64 %.r73.9, ptr %.s.long..c0
  br label %.L72
.L74:
  store i64 0, ptr %.s.long..c0
  br label %.L72
.L72:
  %.r72.0 = load i64, ptr %.s.long..c0
  store i64 %.r72.0, ptr %.s.long..value
  br label %.L75
.L75:
  %.d75.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d75.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L76
.L76:
  %.r76.0 = load i64, ptr %.s.long..value
  ret i64 %.r76.0
.L77:
  %.d77.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d77.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !34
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
  %.r6.0 = load i64, ptr %.s.i64.n
  %.r6.1 = load i64, ptr %.s.i64.i
  %.r6.2 = sub i64 %.r6.0, %.r6.1
  %.r6.3 = icmp ult i64 32, %.r6.2
  br i1 %.r6.3, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.i
  %.r8.1 = load i64, ptr %.s.i64.n
  %.r8.2 = icmp ult i64 %.r8.0, %.r8.1
  br i1 %.r8.2, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.i64.n
  %.r10.1 = icmp ule i64 %.r10.0, 67108864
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
  %.r20.1 = select i1 true, i64 %.r20.0, i64 %.r20.0
  %.z20.2 = icmp eq i64 60, 0
  br i1 %.z20.2, label %.trap, label %.go20.2
.go20.2:
  %.r20.2 = call i64 @wyve_near_urem(i64 %.r20.1, i64 60)
  store i64 %.r20.2, ptr %.s.i64..new.Wyve$UInteger
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.i64.v.count
  %.r21.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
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
  br label %.L19, !llvm.loop !27
.L17:
  br label %.L15
.L15:
  %.r15.0 = load i64, ptr %.s.i64.i
  %.r15.1 = load i64, ptr %.s.i64.n
  %.r15.2 = icmp ult i64 %.r15.0, %.r15.1
  br i1 %.r15.2, label %.L25, label %.L26
.L25:
  %.r25.0 = load i64, ptr %.s.i64.i
  %.z25.1 = icmp eq i64 60, 0
  br i1 %.z25.1, label %.trap, label %.go25.1
.go25.1:
  %.r25.1 = urem i64 %.r25.0, 60
  store i64 %.r25.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L27
.L27:
  %.a27.0 = load i64, ptr %.s.i64.v.count
  %.b27.0 = load i64, ptr %.s.i64.i
  %.c27.0 = icmp ule i64 %.a27.0, %.b27.0
  call void @llvm.assume(i1 %.c27.0)
  br label %.L28
.L28:
  %.r28.0 = load i64, ptr %.s.i64.v.count
  %.d28.1 = load ptr, ptr %.ptr.v
  %.z28.1 = load i64, ptr %.len.v
  %.r28.1 = add i64 %.z28.1, 0
  %.r28.2 = icmp uge i64 %.r28.0, %.r28.1
  br i1 %.r28.2, label %.L30, label %.L31
.L30:
  %.d30.0 = load ptr, ptr %.ptr.v
  %.z30.0 = load i64, ptr %.len.v
  %.r30.0 = add i64 %.z30.0, 0
  %.w30.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r30.0, i64 2)
  %.o30.1 = extractvalue {i64, i1} %.w30.1, 1
  br i1 %.o30.1, label %.trap, label %.go30.1
.go30.1:
  %.r30.1 = extractvalue {i64, i1} %.w30.1, 0
  %.w30.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r30.1, i64 8)
  %.o30.2 = extractvalue {i64, i1} %.w30.2, 1
  br i1 %.o30.2, label %.trap, label %.go30.2
.go30.2:
  %.r30.2 = extractvalue {i64, i1} %.w30.2, 0
  store i64 %.r30.2, ptr %.s.i64.v.length
  br label %.L32
.L32:
  %.n32.0 = load i64, ptr %.s.i64.v.length
  %.o32.0 = icmp uge i64 %.n32.0, 4611686018427387904
  br i1 %.o32.0, label %.trap, label %.go32.0
.go32.0:
  %.h32.0 = load i64, ptr %.len.v
  %.u32.0 = icmp ugt i64 %.h32.0, %.n32.0
  br i1 %.u32.0, label %.trap, label %.go32.0u
.go32.0u:
  %.f32.0 = load ptr, ptr %.ptr.v
  %.w32.0 = icmp eq ptr %.f32.0, null
  br i1 %.w32.0, label %.trap, label %.go32.0w
.go32.0w:
  %.w32.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n32.0, i64 8)
  %.o32.0y = extractvalue {i64, i1} %.w32.0y, 1
  br i1 %.o32.0y, label %.trap, label %.go32.0y
.go32.0y:
  %.y32.0 = extractvalue {i64, i1} %.w32.0y, 0
  %.g32.0 = mul i64 %.h32.0, 8
  %.d32.0 = call ptr @wyve_pool_stretch(ptr %.f32.0, i64 %.g32.0, i64 %.y32.0, i1 true)
  store ptr %.d32.0, ptr %.ptr.v
  store i64 %.n32.0, ptr %.len.v
  br label %.L33
.L33:
  %.r33.0 = load i64, ptr %.s.i64.v.count
  %.r33.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d33.2 = load ptr, ptr %.ptr.v
  %.z33.2 = load i64, ptr %.len.v
  %.o33.2 = icmp uge i64 %.r33.0, %.z33.2
  br i1 %.o33.2, label %.trap, label %.go33.2
.go33.2:
  %.p33.2 = getelementptr inbounds i64, ptr %.d33.2, i64 %.r33.0
  store i64 %.r33.1, ptr %.p33.2, align 8
  br label %.L29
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
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.i64.v.count
  %.r29.1 = add i64 %.r29.0, 1
  store i64 %.r29.1, ptr %.s.i64.v.count
  br label %.L34
.L34:
  %.r34.0 = load i64, ptr %.s.i64.i
  %.r34.1 = add i64 %.r34.0, 1
  store i64 %.r34.1, ptr %.s.i64.i
  br label %.L12, !llvm.loop !28
.L26:
  br label %.L12, !llvm.loop !29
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
  br i1 %.r7.2, label %.L36, label %.L37
.L36:
  %.r36.0 = load i64, ptr %.s.i64.n
  %.r36.1 = icmp ule i64 %.r36.0, 72057594037927936
  br i1 %.r36.1, label %.L38, label %.L39
.L38:
  %.r38.0 = load i64, ptr %.s.i64.i
  %.r38.1 = load i64, ptr %.s.i64.n
  %.r38.2 = icmp ult i64 %.r38.0, %.r38.1
  br i1 %.r38.2, label %.L40, label %.L35
.L40:
  %.r40.0 = load i64, ptr %.s.i64.v.count
  %.d40.1 = load ptr, ptr %.ptr.v
  %.z40.1 = load i64, ptr %.len.v
  %.r40.1 = add i64 %.z40.1, 0
  %.r40.2 = icmp ult i64 %.r40.0, %.r40.1
  br i1 %.r40.2, label %.L42, label %.L43
.L42:
  %.r42.0 = load i64, ptr %.s.i64.n
  %.r42.1 = load i64, ptr %.s.i64.i
  %.r42.2 = sub i64 %.r42.0, %.r42.1
  %.d42.3 = load ptr, ptr %.ptr.v
  %.z42.3 = load i64, ptr %.len.v
  %.r42.3 = add i64 %.z42.3, 0
  %.r42.4 = load i64, ptr %.s.i64.v.count
  %.r42.5 = sub i64 %.r42.3, %.r42.4
  %.r42.6 = call i64 @llvm.umin.i64(i64 %.r42.2, i64 %.r42.5)
  store i64 %.r42.6, ptr %.s.i64..fill.turns
  br label %.L44
.L44:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L45
.L45:
  %.r45.0 = load i64, ptr %.s.i64..fill.turn
  %.r45.1 = load i64, ptr %.s.i64..fill.turns
  %.r45.2 = icmp ult i64 %.r45.0, %.r45.1
  br i1 %.r45.2, label %.L46, label %.L41
.L46:
  %.r46.0 = load i64, ptr %.s.i64.i
  %.z46.1 = icmp eq i64 60, 0
  br i1 %.z46.1, label %.trap, label %.go46.1
.go46.1:
  %.r46.1 = urem i64 %.r46.0, 60
  store i64 %.r46.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L47
.L47:
  %.r47.0 = load i64, ptr %.s.i64.v.count
  %.r47.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d47.2 = load ptr, ptr %.ptr.v
  %.z47.2 = load i64, ptr %.len.v
  %.p47.2 = getelementptr inbounds i64, ptr %.d47.2, i64 %.r47.0
  store i64 %.r47.1, ptr %.p47.2, align 8
  br label %.L48
.L48:
  %.r48.0 = load i64, ptr %.s.i64.v.count
  %.r48.1 = add i64 %.r48.0, 1
  store i64 %.r48.1, ptr %.s.i64.v.count
  br label %.L49
.L49:
  %.r49.0 = load i64, ptr %.s.i64.i
  %.r49.1 = add i64 %.r49.0, 1
  store i64 %.r49.1, ptr %.s.i64.i
  br label %.L50
.L50:
  %.r50.0 = load i64, ptr %.s.i64..fill.turn
  %.r50.1 = add i64 %.r50.0, 1
  store i64 %.r50.1, ptr %.s.i64..fill.turn
  br label %.L45, !llvm.loop !30
.L43:
  br label %.L41
.L41:
  %.r41.0 = load i64, ptr %.s.i64.i
  %.r41.1 = load i64, ptr %.s.i64.n
  %.r41.2 = icmp ult i64 %.r41.0, %.r41.1
  br i1 %.r41.2, label %.L51, label %.L52
.L51:
  %.r51.0 = load i64, ptr %.s.i64.i
  %.z51.1 = icmp eq i64 60, 0
  br i1 %.z51.1, label %.trap, label %.go51.1
.go51.1:
  %.r51.1 = urem i64 %.r51.0, 60
  store i64 %.r51.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L53
.L53:
  %.a53.0 = load i64, ptr %.s.i64.v.count
  %.b53.0 = load i64, ptr %.s.i64.i
  %.c53.0 = icmp ule i64 %.a53.0, %.b53.0
  call void @llvm.assume(i1 %.c53.0)
  br label %.L54
.L54:
  %.r54.0 = load i64, ptr %.s.i64.v.count
  %.d54.1 = load ptr, ptr %.ptr.v
  %.z54.1 = load i64, ptr %.len.v
  %.r54.1 = add i64 %.z54.1, 0
  %.r54.2 = icmp uge i64 %.r54.0, %.r54.1
  br i1 %.r54.2, label %.L56, label %.L57
.L56:
  %.d56.0 = load ptr, ptr %.ptr.v
  %.z56.0 = load i64, ptr %.len.v
  %.r56.0 = add i64 %.z56.0, 0
  %.w56.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r56.0, i64 2)
  %.o56.1 = extractvalue {i64, i1} %.w56.1, 1
  br i1 %.o56.1, label %.trap, label %.go56.1
.go56.1:
  %.r56.1 = extractvalue {i64, i1} %.w56.1, 0
  %.w56.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r56.1, i64 8)
  %.o56.2 = extractvalue {i64, i1} %.w56.2, 1
  br i1 %.o56.2, label %.trap, label %.go56.2
.go56.2:
  %.r56.2 = extractvalue {i64, i1} %.w56.2, 0
  store i64 %.r56.2, ptr %.s.i64.v.length
  br label %.L58
.L58:
  %.n58.0 = load i64, ptr %.s.i64.v.length
  %.o58.0 = icmp uge i64 %.n58.0, 4611686018427387904
  br i1 %.o58.0, label %.trap, label %.go58.0
.go58.0:
  %.h58.0 = load i64, ptr %.len.v
  %.u58.0 = icmp ugt i64 %.h58.0, %.n58.0
  br i1 %.u58.0, label %.trap, label %.go58.0u
.go58.0u:
  %.f58.0 = load ptr, ptr %.ptr.v
  %.w58.0 = icmp eq ptr %.f58.0, null
  br i1 %.w58.0, label %.trap, label %.go58.0w
.go58.0w:
  %.w58.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n58.0, i64 8)
  %.o58.0y = extractvalue {i64, i1} %.w58.0y, 1
  br i1 %.o58.0y, label %.trap, label %.go58.0y
.go58.0y:
  %.y58.0 = extractvalue {i64, i1} %.w58.0y, 0
  %.g58.0 = mul i64 %.h58.0, 8
  %.d58.0 = call ptr @wyve_pool_stretch(ptr %.f58.0, i64 %.g58.0, i64 %.y58.0, i1 true)
  store ptr %.d58.0, ptr %.ptr.v
  store i64 %.n58.0, ptr %.len.v
  br label %.L59
.L59:
  %.r59.0 = load i64, ptr %.s.i64.v.count
  %.r59.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d59.2 = load ptr, ptr %.ptr.v
  %.z59.2 = load i64, ptr %.len.v
  %.o59.2 = icmp uge i64 %.r59.0, %.z59.2
  br i1 %.o59.2, label %.trap, label %.go59.2
.go59.2:
  %.p59.2 = getelementptr inbounds i64, ptr %.d59.2, i64 %.r59.0
  store i64 %.r59.1, ptr %.p59.2, align 8
  br label %.L55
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
  br label %.L55
.L55:
  %.r55.0 = load i64, ptr %.s.i64.v.count
  %.r55.1 = add i64 %.r55.0, 1
  store i64 %.r55.1, ptr %.s.i64.v.count
  br label %.L60
.L60:
  %.r60.0 = load i64, ptr %.s.i64.i
  %.r60.1 = add i64 %.r60.0, 1
  store i64 %.r60.1, ptr %.s.i64.i
  br label %.L38, !llvm.loop !31
.L52:
  br label %.L38, !llvm.loop !32
.L39:
  br label %.L35
.L37:
  br label %.L35
.L35:
  %.r35.0 = load i64, ptr %.s.i64.i
  %.r35.1 = load i64, ptr %.s.i64.n
  %.r35.2 = icmp ult i64 %.r35.0, %.r35.1
  br i1 %.r35.2, label %.L62, label %.L61
.L62:
  %.r62.0 = load i64, ptr %.s.i64.i
  %.z62.1 = icmp eq i64 60, 0
  br i1 %.z62.1, label %.trap, label %.go62.1
.go62.1:
  %.r62.1 = urem i64 %.r62.0, 60
  store i64 %.r62.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L63
.L63:
  %.a63.0 = load i64, ptr %.s.i64.v.count
  %.b63.0 = load i64, ptr %.s.i64.i
  %.c63.0 = icmp ule i64 %.a63.0, %.b63.0
  call void @llvm.assume(i1 %.c63.0)
  br label %.L64
.L64:
  %.r64.0 = load i64, ptr %.s.i64.v.count
  %.d64.1 = load ptr, ptr %.ptr.v
  %.z64.1 = load i64, ptr %.len.v
  %.r64.1 = add i64 %.z64.1, 0
  %.r64.2 = icmp uge i64 %.r64.0, %.r64.1
  br i1 %.r64.2, label %.L66, label %.L67
.L66:
  %.d66.0 = load ptr, ptr %.ptr.v
  %.z66.0 = load i64, ptr %.len.v
  %.r66.0 = add i64 %.z66.0, 0
  %.w66.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r66.0, i64 2)
  %.o66.1 = extractvalue {i64, i1} %.w66.1, 1
  br i1 %.o66.1, label %.trap, label %.go66.1
.go66.1:
  %.r66.1 = extractvalue {i64, i1} %.w66.1, 0
  %.w66.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r66.1, i64 8)
  %.o66.2 = extractvalue {i64, i1} %.w66.2, 1
  br i1 %.o66.2, label %.trap, label %.go66.2
.go66.2:
  %.r66.2 = extractvalue {i64, i1} %.w66.2, 0
  store i64 %.r66.2, ptr %.s.i64.v.length
  br label %.L68
.L68:
  %.n68.0 = load i64, ptr %.s.i64.v.length
  %.o68.0 = icmp uge i64 %.n68.0, 4611686018427387904
  br i1 %.o68.0, label %.trap, label %.go68.0
.go68.0:
  %.h68.0 = load i64, ptr %.len.v
  %.u68.0 = icmp ugt i64 %.h68.0, %.n68.0
  br i1 %.u68.0, label %.trap, label %.go68.0u
.go68.0u:
  %.f68.0 = load ptr, ptr %.ptr.v
  %.w68.0 = icmp eq ptr %.f68.0, null
  br i1 %.w68.0, label %.trap, label %.go68.0w
.go68.0w:
  %.w68.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n68.0, i64 8)
  %.o68.0y = extractvalue {i64, i1} %.w68.0y, 1
  br i1 %.o68.0y, label %.trap, label %.go68.0y
.go68.0y:
  %.y68.0 = extractvalue {i64, i1} %.w68.0y, 0
  %.g68.0 = mul i64 %.h68.0, 8
  %.d68.0 = call ptr @wyve_pool_stretch(ptr %.f68.0, i64 %.g68.0, i64 %.y68.0, i1 true)
  store ptr %.d68.0, ptr %.ptr.v
  store i64 %.n68.0, ptr %.len.v
  br label %.L69
.L69:
  %.r69.0 = load i64, ptr %.s.i64.v.count
  %.r69.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d69.2 = load ptr, ptr %.ptr.v
  %.z69.2 = load i64, ptr %.len.v
  %.o69.2 = icmp uge i64 %.r69.0, %.z69.2
  br i1 %.o69.2, label %.trap, label %.go69.2
.go69.2:
  %.p69.2 = getelementptr inbounds i64, ptr %.d69.2, i64 %.r69.0
  store i64 %.r69.1, ptr %.p69.2, align 8
  br label %.L65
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
  br label %.L65
.L65:
  %.r65.0 = load i64, ptr %.s.i64.v.count
  %.r65.1 = add i64 %.r65.0, 1
  store i64 %.r65.1, ptr %.s.i64.v.count
  br label %.L70
.L70:
  %.r70.0 = load i64, ptr %.s.i64.i
  %.r70.1 = add i64 %.r70.0, 1
  store i64 %.r70.1, ptr %.s.i64.i
  br label %.L35, !llvm.loop !33
.L61:
  %.r61.0 = load i64, ptr %.s.i64.v.count
  %.r61.1 = icmp ugt i64 %.r61.0, 0
  store i1 %.r61.1, ptr %.s.i1..c0.if
  br label %.L71
.L71:
  %.r71.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r71.0, label %.L73, label %.L74
.L73:
  %.r73.0 = load i64, ptr %.s.i64.v.count
  %.r73.1 = sub i64 %.r73.0, 1
  %.r73.2 = load i64, ptr %.s.i64.v.count
  %.r73.3 = sub i64 %.r73.2, 1
  %.r73.4 = load i64, ptr %.s.i64.v.count
  %.o73.5 = icmp ult i64 %.r73.4, 1
  br i1 %.o73.5, label %.trap, label %.go73.5
.go73.5:
  %.r73.5 = sub nuw i64 %.r73.4, 1
  %.o73.6 = icmp uge i64 %.r73.5, %.r73.2
  br i1 %.o73.6, label %.trap, label %.go73.6
.go73.6:
  %.r73.6 = sub nuw i64 %.r73.3, %.r73.5
  %.o73.7 = icmp uge i64 %.r73.6, %.r73.0
  br i1 %.o73.7, label %.trap, label %.go73.7
.go73.7:
  %.r73.7 = sub nuw i64 %.r73.1, %.r73.6
  %.d73.8 = load ptr, ptr %.ptr.v
  %.z73.8 = load i64, ptr %.len.v
  %.o73.8 = icmp uge i64 %.r73.7, %.z73.8
  br i1 %.o73.8, label %.trap, label %.go73.8
.go73.8:
  %.p73.8 = getelementptr inbounds i64, ptr %.d73.8, i64 %.r73.7
  %.r73.8 = load i64, ptr %.p73.8, align 8
  %.o73.9 = icmp slt i64 %.r73.8, 0
  br i1 %.o73.9, label %.trap, label %.go73.9
.go73.9:
  %.r73.9 = add i64 %.r73.8, 0
  store i64 %.r73.9, ptr %.s.long..c0
  br label %.L72
.L74:
  store i64 0, ptr %.s.long..c0
  br label %.L72
.L72:
  %.r72.0 = load i64, ptr %.s.long..c0
  store i64 %.r72.0, ptr %.s.long..value
  br label %.L75
.L75:
  %.d75.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d75.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L76
.L76:
  %.r76.0 = load i64, ptr %.s.long..value
  ret i64 %.r76.0
.L77:
  %.d77.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d77.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L1, !llvm.loop !34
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
  br label %.L19, !llvm.loop !42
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
  br label %.L12, !llvm.loop !43
.L26:
  br label %.L12, !llvm.loop !44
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
  br label %.L7, !llvm.loop !45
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
  br label %.L1, !llvm.loop !46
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
  br label %.L19, !llvm.loop !54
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
  br label %.L12, !llvm.loop !55
.L26:
  br label %.L12, !llvm.loop !56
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
  br label %.L7, !llvm.loop !57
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
  br label %.L1, !llvm.loop !58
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

!0 = distinct !{!0, !8}
!1 = distinct !{!1, !8}
!2 = distinct !{!2, !8}
!3 = distinct !{!3, !8}
!4 = distinct !{!4, !8}
!5 = distinct !{!5, !8}
!6 = distinct !{!6, !8}
!7 = distinct !{!7, !8}
!8 = !{!"llvm.loop.align", i32 32}
!9 = !{!"llvm.loop.vectorize.width", i32 1}
!10 = !{!"llvm.loop.interleave.count", i32 1}
!11 = !{!"llvm.loop.unroll.count", i32 2}
!12 = !{!"branch_weights", i32 1000, i32 1}
!13 = !{!"branch_weights", i32 1, i32 8}
!14 = !{!"branch_weights", i32 8, i32 1}
!15 = distinct !{!15, !20}
!16 = distinct !{!16, !20}
!17 = distinct !{!17, !20}
!18 = distinct !{!18, !20}
!19 = distinct !{!19, !20}
!20 = !{!"llvm.loop.align", i32 32}
!21 = !{!"llvm.loop.vectorize.width", i32 1}
!22 = !{!"llvm.loop.interleave.count", i32 1}
!23 = !{!"llvm.loop.unroll.count", i32 2}
!24 = !{!"branch_weights", i32 1000, i32 1}
!25 = !{!"branch_weights", i32 1, i32 8}
!26 = !{!"branch_weights", i32 8, i32 1}
!27 = distinct !{!27, !35}
!28 = distinct !{!28, !35}
!29 = distinct !{!29, !35}
!30 = distinct !{!30, !35}
!31 = distinct !{!31, !35}
!32 = distinct !{!32, !35}
!33 = distinct !{!33, !35}
!34 = distinct !{!34, !35}
!35 = !{!"llvm.loop.align", i32 32}
!36 = !{!"llvm.loop.vectorize.width", i32 1}
!37 = !{!"llvm.loop.interleave.count", i32 1}
!38 = !{!"llvm.loop.unroll.count", i32 2}
!39 = !{!"branch_weights", i32 1000, i32 1}
!40 = !{!"branch_weights", i32 1, i32 8}
!41 = !{!"branch_weights", i32 8, i32 1}
!42 = distinct !{!42, !47}
!43 = distinct !{!43, !47}
!44 = distinct !{!44, !47}
!45 = distinct !{!45, !47}
!46 = distinct !{!46, !47}
!47 = !{!"llvm.loop.align", i32 32}
!48 = !{!"llvm.loop.vectorize.width", i32 1}
!49 = !{!"llvm.loop.interleave.count", i32 1}
!50 = !{!"llvm.loop.unroll.count", i32 2}
!51 = !{!"branch_weights", i32 1000, i32 1}
!52 = !{!"branch_weights", i32 1, i32 8}
!53 = !{!"branch_weights", i32 8, i32 1}
!54 = distinct !{!54, !59}
!55 = distinct !{!55, !59}
!56 = distinct !{!56, !59}
!57 = distinct !{!57, !59}
!58 = distinct !{!58, !59}
!59 = !{!"llvm.loop.align", i32 32}
!60 = !{!"llvm.loop.vectorize.width", i32 1}
!61 = !{!"llvm.loop.interleave.count", i32 1}
!62 = !{!"llvm.loop.unroll.count", i32 2}
!63 = !{!"branch_weights", i32 1000, i32 1}
!64 = !{!"branch_weights", i32 1, i32 8}
!65 = !{!"branch_weights", i32 8, i32 1}
