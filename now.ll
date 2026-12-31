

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
  %.r6.6 = icmp ult i64 12, %.r6.5
  br i1 %.r6.6, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.long.a
  %.r8.1 = load i64, ptr %.s.long.n
  %.w8.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r8.0, i64 %.r8.1)
  %.o8.2 = extractvalue {i64, i1} %.w8.2, 1
  br i1 %.o8.2, label %.trap, label %.go8.2
.go8.2:
  %.r8.2 = extractvalue {i64, i1} %.w8.2, 0
  %.r8.3 = load i64, ptr %.s.long.i
  %.r8.4 = sub i64 %.r8.2, %.r8.3
  %.r8.5 = add i64 %.r8.4, 0
  %.r8.6 = icmp ult i64 32, %.r8.5
  br i1 %.r8.6, label %.L11, label %.L12
.L11:
  %.r11.0 = load i64, ptr %.s.long.i
  %.r11.1 = load i64, ptr %.s.long.a
  %.r11.2 = load i64, ptr %.s.long.n
  %.w11.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r11.1, i64 %.r11.2)
  %.o11.3 = extractvalue {i64, i1} %.w11.3, 1
  br i1 %.o11.3, label %.trap, label %.go11.3
.go11.3:
  %.r11.3 = extractvalue {i64, i1} %.w11.3, 0
  %.r11.4 = icmp slt i64 %.r11.0, %.r11.3
  br i1 %.r11.4, label %.L13, label %.L14
.L13:
  %.r13.0 = load i64, ptr %.s.long.i
  %.r13.1 = icmp sge i64 %.r13.0, -16777216
  br i1 %.r13.1, label %.L15, label %.L16
.L15:
  %.r15.0 = load i64, ptr %.s.long.a
  %.r15.1 = load i64, ptr %.s.long.n
  %.w15.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r15.0, i64 %.r15.1)
  %.o15.2 = extractvalue {i64, i1} %.w15.2, 1
  br i1 %.o15.2, label %.trap, label %.go15.2
.go15.2:
  %.r15.2 = extractvalue {i64, i1} %.w15.2, 0
  %.r15.3 = icmp sle i64 %.r15.2, 16777216
  br i1 %.r15.3, label %.L17, label %.L18
.L17:
  %.r17.0 = load i64, ptr %.s.long.k
  %.r17.1 = icmp sge i64 %.r17.0, -16777216
  br i1 %.r17.1, label %.L19, label %.L20
.L19:
  %.r19.0 = load i64, ptr %.s.long.k
  %.r19.1 = icmp sle i64 %.r19.0, 16777216
  br i1 %.r19.1, label %.L21, label %.L22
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
  br i1 %.r21.4, label %.L23, label %.L10
.L23:
  %.r23.0 = load i64, ptr %.s.i64.v.count
  %.d23.1 = load ptr, ptr %.ptr.v
  %.z23.1 = load i64, ptr %.len.v
  %.r23.1 = add i64 %.z23.1, 0
  %.r23.2 = icmp ult i64 %.r23.0, %.r23.1
  br i1 %.r23.2, label %.L25, label %.L26
.L25:
  %.r25.0 = load i64, ptr %.s.long.a
  %.r25.1 = load i64, ptr %.s.long.n
  %.w25.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r25.0, i64 %.r25.1)
  %.o25.2 = extractvalue {i64, i1} %.w25.2, 1
  br i1 %.o25.2, label %.trap, label %.go25.2
.go25.2:
  %.r25.2 = extractvalue {i64, i1} %.w25.2, 0
  %.r25.3 = load i64, ptr %.s.long.i
  %.r25.4 = sub i64 %.r25.2, %.r25.3
  %.r25.5 = add i64 %.r25.4, 0
  %.d25.6 = load ptr, ptr %.ptr.v
  %.z25.6 = load i64, ptr %.len.v
  %.r25.6 = add i64 %.z25.6, 0
  %.r25.7 = load i64, ptr %.s.i64.v.count
  %.r25.8 = sub i64 %.r25.6, %.r25.7
  %.r25.9 = call i64 @llvm.umin.i64(i64 %.r25.5, i64 %.r25.8)
  store i64 %.r25.9, ptr %.s.i64..fill.turns
  br label %.L27
.L27:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L28
.L28:
  %.r28.0 = load i64, ptr %.s.i64..fill.turn
  %.r28.1 = load i64, ptr %.s.i64..fill.turns
  %.r28.2 = icmp ult i64 %.r28.0, %.r28.1
  br i1 %.r28.2, label %.L29, label %.L24
.L29:
  %.r29.0 = load i64, ptr %.s.long.i
  %.r29.1 = mul i64 %.r29.0, 31
  %.r29.2 = load i64, ptr %.s.long.k
  %.r29.3 = add i64 %.r29.1, %.r29.2
  %.r29.4 = select i1 true, i64 %.r29.3, i64 %.r29.3
  %.z29.5 = icmp eq i64 1009, 0
  br i1 %.z29.5, label %.trap, label %.go29.5
.go29.5:
  %.m29.5 = icmp eq i64 %.r29.4, -9223372036854775808
  %.n29.5 = icmp eq i64 1009, -1
  %.o29.5 = and i1 %.m29.5, %.n29.5
  br i1 %.o29.5, label %.trap, label %.go29.5b
.go29.5b:
  %.r29.5 = call i64 @wyve_near_srem_short(i64 %.r29.4, i64 1009)
  store i64 %.r29.5, ptr %.s.long..new.Wyve$Int64
  br label %.L30
.L30:
  %.r30.0 = load i64, ptr %.s.i64.v.count
  %.r30.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d30.2 = load ptr, ptr %.ptr.v
  %.z30.2 = load i64, ptr %.len.v
  %.p30.2 = getelementptr inbounds i64, ptr %.d30.2, i64 %.r30.0
  store i64 %.r30.1, ptr %.p30.2, align 8
  br label %.L31
.L31:
  %.r31.0 = load i64, ptr %.s.i64.v.count
  %.r31.1 = add i64 %.r31.0, 1
  store i64 %.r31.1, ptr %.s.i64.v.count
  br label %.L32
.L32:
  %.r32.0 = load i64, ptr %.s.long.i
  %.r32.1 = add i64 %.r32.0, 1
  store i64 %.r32.1, ptr %.s.long.i
  br label %.L33
.L33:
  %.r33.0 = load i64, ptr %.s.i64..fill.turn
  %.r33.1 = add i64 %.r33.0, 1
  store i64 %.r33.1, ptr %.s.i64..fill.turn
  br label %.L28, !llvm.loop !0
.L26:
  br label %.L24
.L24:
  %.r24.0 = load i64, ptr %.s.long.i
  %.r24.1 = load i64, ptr %.s.long.a
  %.r24.2 = load i64, ptr %.s.long.n
  %.w24.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r24.1, i64 %.r24.2)
  %.o24.3 = extractvalue {i64, i1} %.w24.3, 1
  br i1 %.o24.3, label %.trap, label %.go24.3
.go24.3:
  %.r24.3 = extractvalue {i64, i1} %.w24.3, 0
  %.r24.4 = icmp slt i64 %.r24.0, %.r24.3
  br i1 %.r24.4, label %.L34, label %.L35
.L34:
  %.r34.0 = load i64, ptr %.s.long.i
  %.w34.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r34.0, i64 31)
  %.o34.1 = extractvalue {i64, i1} %.w34.1, 1
  br i1 %.o34.1, label %.trap, label %.go34.1
.go34.1:
  %.r34.1 = extractvalue {i64, i1} %.w34.1, 0
  %.r34.2 = load i64, ptr %.s.long.k
  %.w34.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r34.1, i64 %.r34.2)
  %.o34.3 = extractvalue {i64, i1} %.w34.3, 1
  br i1 %.o34.3, label %.trap, label %.go34.3
.go34.3:
  %.r34.3 = extractvalue {i64, i1} %.w34.3, 0
  %.z34.4 = icmp eq i64 1009, 0
  br i1 %.z34.4, label %.trap, label %.go34.4
.go34.4:
  %.m34.4 = icmp eq i64 %.r34.3, -9223372036854775808
  %.n34.4 = icmp eq i64 1009, -1
  %.o34.4 = and i1 %.m34.4, %.n34.4
  br i1 %.o34.4, label %.trap, label %.go34.4b
.go34.4b:
  %.r34.4 = srem i64 %.r34.3, 1009
  store i64 %.r34.4, ptr %.s.long..new.Wyve$Int64
  br label %.L36
.L36:
  %.r36.0 = load i64, ptr %.s.i64.v.count
  %.d36.1 = load ptr, ptr %.ptr.v
  %.z36.1 = load i64, ptr %.len.v
  %.r36.1 = add i64 %.z36.1, 0
  %.r36.2 = icmp uge i64 %.r36.0, %.r36.1
  br i1 %.r36.2, label %.L38, label %.L39
.L38:
  %.d38.0 = load ptr, ptr %.ptr.v
  %.z38.0 = load i64, ptr %.len.v
  %.r38.0 = add i64 %.z38.0, 0
  %.w38.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r38.0, i64 2)
  %.o38.1 = extractvalue {i64, i1} %.w38.1, 1
  br i1 %.o38.1, label %.trap, label %.go38.1
.go38.1:
  %.r38.1 = extractvalue {i64, i1} %.w38.1, 0
  %.w38.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r38.1, i64 8)
  %.o38.2 = extractvalue {i64, i1} %.w38.2, 1
  br i1 %.o38.2, label %.trap, label %.go38.2
.go38.2:
  %.r38.2 = extractvalue {i64, i1} %.w38.2, 0
  store i64 %.r38.2, ptr %.s.i64.v.length
  br label %.L40
.L40:
  %.n40.0 = load i64, ptr %.s.i64.v.length
  %.o40.0 = icmp uge i64 %.n40.0, 4611686018427387904
  br i1 %.o40.0, label %.trap, label %.go40.0
.go40.0:
  %.h40.0 = load i64, ptr %.len.v
  %.u40.0 = icmp ugt i64 %.h40.0, %.n40.0
  br i1 %.u40.0, label %.trap, label %.go40.0u
.go40.0u:
  %.f40.0 = load ptr, ptr %.ptr.v
  %.w40.0 = icmp eq ptr %.f40.0, null
  br i1 %.w40.0, label %.trap, label %.go40.0w
.go40.0w:
  %.w40.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n40.0, i64 8)
  %.o40.0y = extractvalue {i64, i1} %.w40.0y, 1
  br i1 %.o40.0y, label %.trap, label %.go40.0y
.go40.0y:
  %.y40.0 = extractvalue {i64, i1} %.w40.0y, 0
  %.g40.0 = mul i64 %.h40.0, 8
  %.d40.0 = call ptr @wyve_pool_stretch(ptr %.f40.0, i64 %.g40.0, i64 %.y40.0, i1 true)
  store ptr %.d40.0, ptr %.ptr.v
  store i64 %.n40.0, ptr %.len.v
  br label %.L41
.L41:
  %.r41.0 = load i64, ptr %.s.i64.v.count
  %.r41.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d41.2 = load ptr, ptr %.ptr.v
  %.z41.2 = load i64, ptr %.len.v
  %.o41.2 = icmp uge i64 %.r41.0, %.z41.2
  br i1 %.o41.2, label %.trap, label %.go41.2
.go41.2:
  %.p41.2 = getelementptr inbounds i64, ptr %.d41.2, i64 %.r41.0
  store i64 %.r41.1, ptr %.p41.2, align 8
  br label %.L37
.L39:
  %.r39.0 = load i64, ptr %.s.i64.v.count
  %.r39.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d39.2 = load ptr, ptr %.ptr.v
  %.z39.2 = load i64, ptr %.len.v
  %.o39.2 = icmp uge i64 %.r39.0, %.z39.2
  br i1 %.o39.2, label %.trap, label %.go39.2
.go39.2:
  %.p39.2 = getelementptr inbounds i64, ptr %.d39.2, i64 %.r39.0
  store i64 %.r39.1, ptr %.p39.2, align 8
  br label %.L37
.L37:
  %.r37.0 = load i64, ptr %.s.i64.v.count
  %.w37.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r37.0, i64 1)
  %.o37.1 = extractvalue {i64, i1} %.w37.1, 1
  br i1 %.o37.1, label %.trap, label %.go37.1
.go37.1:
  %.r37.1 = extractvalue {i64, i1} %.w37.1, 0
  store i64 %.r37.1, ptr %.s.i64.v.count
  br label %.L42
.L42:
  %.r42.0 = load i64, ptr %.s.long.i
  %.w42.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r42.0, i64 1)
  %.o42.1 = extractvalue {i64, i1} %.w42.1, 1
  br i1 %.o42.1, label %.trap, label %.go42.1
.go42.1:
  %.r42.1 = extractvalue {i64, i1} %.w42.1, 0
  store i64 %.r42.1, ptr %.s.long.i
  br label %.L21, !llvm.loop !1
.L35:
  br label %.L21, !llvm.loop !2
.L22:
  br label %.L10
.L20:
  br label %.L10
.L18:
  br label %.L10
.L16:
  br label %.L10
.L14:
  br label %.L10
.L12:
  br label %.L10
.L10:
  %.r10.0 = load i64, ptr %.s.long.i
  %.r10.1 = load i64, ptr %.s.long.a
  %.r10.2 = load i64, ptr %.s.long.n
  %.w10.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r10.1, i64 %.r10.2)
  %.o10.3 = extractvalue {i64, i1} %.w10.3, 1
  br i1 %.o10.3, label %.trap, label %.go10.3
.go10.3:
  %.r10.3 = extractvalue {i64, i1} %.w10.3, 0
  %.r10.4 = icmp slt i64 %.r10.0, %.r10.3
  br i1 %.r10.4, label %.L43, label %.L44
.L43:
  %.r43.0 = load i64, ptr %.s.long.i
  %.r43.1 = icmp sge i64 %.r43.0, -72057594037927936
  br i1 %.r43.1, label %.L45, label %.L46
.L45:
  %.r45.0 = load i64, ptr %.s.long.a
  %.r45.1 = load i64, ptr %.s.long.n
  %.w45.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r45.0, i64 %.r45.1)
  %.o45.2 = extractvalue {i64, i1} %.w45.2, 1
  br i1 %.o45.2, label %.trap, label %.go45.2
.go45.2:
  %.r45.2 = extractvalue {i64, i1} %.w45.2, 0
  %.r45.3 = icmp sle i64 %.r45.2, 72057594037927936
  br i1 %.r45.3, label %.L47, label %.L48
.L47:
  %.r47.0 = load i64, ptr %.s.long.k
  %.r47.1 = icmp sge i64 %.r47.0, -72057594037927936
  br i1 %.r47.1, label %.L49, label %.L50
.L49:
  %.r49.0 = load i64, ptr %.s.long.k
  %.r49.1 = icmp sle i64 %.r49.0, 72057594037927936
  br i1 %.r49.1, label %.L51, label %.L52
.L51:
  %.r51.0 = load i64, ptr %.s.long.i
  %.r51.1 = load i64, ptr %.s.long.a
  %.r51.2 = load i64, ptr %.s.long.n
  %.w51.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r51.1, i64 %.r51.2)
  %.o51.3 = extractvalue {i64, i1} %.w51.3, 1
  br i1 %.o51.3, label %.trap, label %.go51.3
.go51.3:
  %.r51.3 = extractvalue {i64, i1} %.w51.3, 0
  %.r51.4 = icmp slt i64 %.r51.0, %.r51.3
  br i1 %.r51.4, label %.L53, label %.L7
.L53:
  %.r53.0 = load i64, ptr %.s.i64.v.count
  %.d53.1 = load ptr, ptr %.ptr.v
  %.z53.1 = load i64, ptr %.len.v
  %.r53.1 = add i64 %.z53.1, 0
  %.r53.2 = icmp ult i64 %.r53.0, %.r53.1
  br i1 %.r53.2, label %.L55, label %.L56
.L55:
  %.r55.0 = load i64, ptr %.s.long.a
  %.r55.1 = load i64, ptr %.s.long.n
  %.w55.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r55.0, i64 %.r55.1)
  %.o55.2 = extractvalue {i64, i1} %.w55.2, 1
  br i1 %.o55.2, label %.trap, label %.go55.2
.go55.2:
  %.r55.2 = extractvalue {i64, i1} %.w55.2, 0
  %.r55.3 = load i64, ptr %.s.long.i
  %.r55.4 = sub i64 %.r55.2, %.r55.3
  %.r55.5 = add i64 %.r55.4, 0
  %.d55.6 = load ptr, ptr %.ptr.v
  %.z55.6 = load i64, ptr %.len.v
  %.r55.6 = add i64 %.z55.6, 0
  %.r55.7 = load i64, ptr %.s.i64.v.count
  %.r55.8 = sub i64 %.r55.6, %.r55.7
  %.r55.9 = call i64 @llvm.umin.i64(i64 %.r55.5, i64 %.r55.8)
  store i64 %.r55.9, ptr %.s.i64..fill.turns
  br label %.L57
.L57:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L58
.L58:
  %.r58.0 = load i64, ptr %.s.i64..fill.turn
  %.r58.1 = load i64, ptr %.s.i64..fill.turns
  %.r58.2 = icmp ult i64 %.r58.0, %.r58.1
  br i1 %.r58.2, label %.L59, label %.L54
.L59:
  %.r59.0 = load i64, ptr %.s.long.i
  %.r59.1 = mul i64 %.r59.0, 31
  %.r59.2 = load i64, ptr %.s.long.k
  %.r59.3 = add i64 %.r59.1, %.r59.2
  %.z59.4 = icmp eq i64 1009, 0
  br i1 %.z59.4, label %.trap, label %.go59.4
.go59.4:
  %.m59.4 = icmp eq i64 %.r59.3, -9223372036854775808
  %.n59.4 = icmp eq i64 1009, -1
  %.o59.4 = and i1 %.m59.4, %.n59.4
  br i1 %.o59.4, label %.trap, label %.go59.4b
.go59.4b:
  %.r59.4 = srem i64 %.r59.3, 1009
  store i64 %.r59.4, ptr %.s.long..new.Wyve$Int64
  br label %.L60
.L60:
  %.r60.0 = load i64, ptr %.s.i64.v.count
  %.r60.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d60.2 = load ptr, ptr %.ptr.v
  %.z60.2 = load i64, ptr %.len.v
  %.p60.2 = getelementptr inbounds i64, ptr %.d60.2, i64 %.r60.0
  store i64 %.r60.1, ptr %.p60.2, align 8
  br label %.L61
.L61:
  %.r61.0 = load i64, ptr %.s.i64.v.count
  %.r61.1 = add i64 %.r61.0, 1
  store i64 %.r61.1, ptr %.s.i64.v.count
  br label %.L62
.L62:
  %.r62.0 = load i64, ptr %.s.long.i
  %.r62.1 = add i64 %.r62.0, 1
  store i64 %.r62.1, ptr %.s.long.i
  br label %.L63
.L63:
  %.r63.0 = load i64, ptr %.s.i64..fill.turn
  %.r63.1 = add i64 %.r63.0, 1
  store i64 %.r63.1, ptr %.s.i64..fill.turn
  br label %.L58, !llvm.loop !3
.L56:
  br label %.L54
.L54:
  %.r54.0 = load i64, ptr %.s.long.i
  %.r54.1 = load i64, ptr %.s.long.a
  %.r54.2 = load i64, ptr %.s.long.n
  %.w54.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r54.1, i64 %.r54.2)
  %.o54.3 = extractvalue {i64, i1} %.w54.3, 1
  br i1 %.o54.3, label %.trap, label %.go54.3
.go54.3:
  %.r54.3 = extractvalue {i64, i1} %.w54.3, 0
  %.r54.4 = icmp slt i64 %.r54.0, %.r54.3
  br i1 %.r54.4, label %.L64, label %.L65
.L64:
  %.r64.0 = load i64, ptr %.s.long.i
  %.w64.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r64.0, i64 31)
  %.o64.1 = extractvalue {i64, i1} %.w64.1, 1
  br i1 %.o64.1, label %.trap, label %.go64.1
.go64.1:
  %.r64.1 = extractvalue {i64, i1} %.w64.1, 0
  %.r64.2 = load i64, ptr %.s.long.k
  %.w64.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r64.1, i64 %.r64.2)
  %.o64.3 = extractvalue {i64, i1} %.w64.3, 1
  br i1 %.o64.3, label %.trap, label %.go64.3
.go64.3:
  %.r64.3 = extractvalue {i64, i1} %.w64.3, 0
  %.z64.4 = icmp eq i64 1009, 0
  br i1 %.z64.4, label %.trap, label %.go64.4
.go64.4:
  %.m64.4 = icmp eq i64 %.r64.3, -9223372036854775808
  %.n64.4 = icmp eq i64 1009, -1
  %.o64.4 = and i1 %.m64.4, %.n64.4
  br i1 %.o64.4, label %.trap, label %.go64.4b
.go64.4b:
  %.r64.4 = srem i64 %.r64.3, 1009
  store i64 %.r64.4, ptr %.s.long..new.Wyve$Int64
  br label %.L66
.L66:
  %.r66.0 = load i64, ptr %.s.i64.v.count
  %.d66.1 = load ptr, ptr %.ptr.v
  %.z66.1 = load i64, ptr %.len.v
  %.r66.1 = add i64 %.z66.1, 0
  %.r66.2 = icmp uge i64 %.r66.0, %.r66.1
  br i1 %.r66.2, label %.L68, label %.L69
.L68:
  %.d68.0 = load ptr, ptr %.ptr.v
  %.z68.0 = load i64, ptr %.len.v
  %.r68.0 = add i64 %.z68.0, 0
  %.w68.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r68.0, i64 2)
  %.o68.1 = extractvalue {i64, i1} %.w68.1, 1
  br i1 %.o68.1, label %.trap, label %.go68.1
.go68.1:
  %.r68.1 = extractvalue {i64, i1} %.w68.1, 0
  %.w68.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r68.1, i64 8)
  %.o68.2 = extractvalue {i64, i1} %.w68.2, 1
  br i1 %.o68.2, label %.trap, label %.go68.2
.go68.2:
  %.r68.2 = extractvalue {i64, i1} %.w68.2, 0
  store i64 %.r68.2, ptr %.s.i64.v.length
  br label %.L70
.L70:
  %.n70.0 = load i64, ptr %.s.i64.v.length
  %.o70.0 = icmp uge i64 %.n70.0, 4611686018427387904
  br i1 %.o70.0, label %.trap, label %.go70.0
.go70.0:
  %.h70.0 = load i64, ptr %.len.v
  %.u70.0 = icmp ugt i64 %.h70.0, %.n70.0
  br i1 %.u70.0, label %.trap, label %.go70.0u
.go70.0u:
  %.f70.0 = load ptr, ptr %.ptr.v
  %.w70.0 = icmp eq ptr %.f70.0, null
  br i1 %.w70.0, label %.trap, label %.go70.0w
.go70.0w:
  %.w70.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n70.0, i64 8)
  %.o70.0y = extractvalue {i64, i1} %.w70.0y, 1
  br i1 %.o70.0y, label %.trap, label %.go70.0y
.go70.0y:
  %.y70.0 = extractvalue {i64, i1} %.w70.0y, 0
  %.g70.0 = mul i64 %.h70.0, 8
  %.d70.0 = call ptr @wyve_pool_stretch(ptr %.f70.0, i64 %.g70.0, i64 %.y70.0, i1 true)
  store ptr %.d70.0, ptr %.ptr.v
  store i64 %.n70.0, ptr %.len.v
  br label %.L71
.L71:
  %.r71.0 = load i64, ptr %.s.i64.v.count
  %.r71.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d71.2 = load ptr, ptr %.ptr.v
  %.z71.2 = load i64, ptr %.len.v
  %.o71.2 = icmp uge i64 %.r71.0, %.z71.2
  br i1 %.o71.2, label %.trap, label %.go71.2
.go71.2:
  %.p71.2 = getelementptr inbounds i64, ptr %.d71.2, i64 %.r71.0
  store i64 %.r71.1, ptr %.p71.2, align 8
  br label %.L67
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
  br label %.L67
.L67:
  %.r67.0 = load i64, ptr %.s.i64.v.count
  %.w67.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r67.0, i64 1)
  %.o67.1 = extractvalue {i64, i1} %.w67.1, 1
  br i1 %.o67.1, label %.trap, label %.go67.1
.go67.1:
  %.r67.1 = extractvalue {i64, i1} %.w67.1, 0
  store i64 %.r67.1, ptr %.s.i64.v.count
  br label %.L72
.L72:
  %.r72.0 = load i64, ptr %.s.long.i
  %.w72.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r72.0, i64 1)
  %.o72.1 = extractvalue {i64, i1} %.w72.1, 1
  br i1 %.o72.1, label %.trap, label %.go72.1
.go72.1:
  %.r72.1 = extractvalue {i64, i1} %.w72.1, 0
  store i64 %.r72.1, ptr %.s.long.i
  br label %.L51, !llvm.loop !4
.L65:
  br label %.L51, !llvm.loop !5
.L52:
  br label %.L7
.L50:
  br label %.L7
.L48:
  br label %.L7
.L46:
  br label %.L7
.L44:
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
  br i1 %.r7.4, label %.L74, label %.L73
.L74:
  %.r74.0 = load i64, ptr %.s.long.i
  %.w74.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r74.0, i64 31)
  %.o74.1 = extractvalue {i64, i1} %.w74.1, 1
  br i1 %.o74.1, label %.trap, label %.go74.1
.go74.1:
  %.r74.1 = extractvalue {i64, i1} %.w74.1, 0
  %.r74.2 = load i64, ptr %.s.long.k
  %.w74.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r74.1, i64 %.r74.2)
  %.o74.3 = extractvalue {i64, i1} %.w74.3, 1
  br i1 %.o74.3, label %.trap, label %.go74.3
.go74.3:
  %.r74.3 = extractvalue {i64, i1} %.w74.3, 0
  %.z74.4 = icmp eq i64 1009, 0
  br i1 %.z74.4, label %.trap, label %.go74.4
.go74.4:
  %.m74.4 = icmp eq i64 %.r74.3, -9223372036854775808
  %.n74.4 = icmp eq i64 1009, -1
  %.o74.4 = and i1 %.m74.4, %.n74.4
  br i1 %.o74.4, label %.trap, label %.go74.4b
.go74.4b:
  %.r74.4 = srem i64 %.r74.3, 1009
  store i64 %.r74.4, ptr %.s.long..new.Wyve$Int64
  br label %.L75
.L75:
  %.r75.0 = load i64, ptr %.s.i64.v.count
  %.d75.1 = load ptr, ptr %.ptr.v
  %.z75.1 = load i64, ptr %.len.v
  %.r75.1 = add i64 %.z75.1, 0
  %.r75.2 = icmp uge i64 %.r75.0, %.r75.1
  br i1 %.r75.2, label %.L77, label %.L78
.L77:
  %.d77.0 = load ptr, ptr %.ptr.v
  %.z77.0 = load i64, ptr %.len.v
  %.r77.0 = add i64 %.z77.0, 0
  %.w77.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r77.0, i64 2)
  %.o77.1 = extractvalue {i64, i1} %.w77.1, 1
  br i1 %.o77.1, label %.trap, label %.go77.1
.go77.1:
  %.r77.1 = extractvalue {i64, i1} %.w77.1, 0
  %.w77.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r77.1, i64 8)
  %.o77.2 = extractvalue {i64, i1} %.w77.2, 1
  br i1 %.o77.2, label %.trap, label %.go77.2
.go77.2:
  %.r77.2 = extractvalue {i64, i1} %.w77.2, 0
  store i64 %.r77.2, ptr %.s.i64.v.length
  br label %.L79
.L79:
  %.n79.0 = load i64, ptr %.s.i64.v.length
  %.o79.0 = icmp uge i64 %.n79.0, 4611686018427387904
  br i1 %.o79.0, label %.trap, label %.go79.0
.go79.0:
  %.h79.0 = load i64, ptr %.len.v
  %.u79.0 = icmp ugt i64 %.h79.0, %.n79.0
  br i1 %.u79.0, label %.trap, label %.go79.0u
.go79.0u:
  %.f79.0 = load ptr, ptr %.ptr.v
  %.w79.0 = icmp eq ptr %.f79.0, null
  br i1 %.w79.0, label %.trap, label %.go79.0w
.go79.0w:
  %.w79.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n79.0, i64 8)
  %.o79.0y = extractvalue {i64, i1} %.w79.0y, 1
  br i1 %.o79.0y, label %.trap, label %.go79.0y
.go79.0y:
  %.y79.0 = extractvalue {i64, i1} %.w79.0y, 0
  %.g79.0 = mul i64 %.h79.0, 8
  %.d79.0 = call ptr @wyve_pool_stretch(ptr %.f79.0, i64 %.g79.0, i64 %.y79.0, i1 true)
  store ptr %.d79.0, ptr %.ptr.v
  store i64 %.n79.0, ptr %.len.v
  br label %.L80
.L80:
  %.r80.0 = load i64, ptr %.s.i64.v.count
  %.r80.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d80.2 = load ptr, ptr %.ptr.v
  %.z80.2 = load i64, ptr %.len.v
  %.o80.2 = icmp uge i64 %.r80.0, %.z80.2
  br i1 %.o80.2, label %.trap, label %.go80.2
.go80.2:
  %.p80.2 = getelementptr inbounds i64, ptr %.d80.2, i64 %.r80.0
  store i64 %.r80.1, ptr %.p80.2, align 8
  br label %.L76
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
  br label %.L76
.L76:
  %.r76.0 = load i64, ptr %.s.i64.v.count
  %.w76.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r76.0, i64 1)
  %.o76.1 = extractvalue {i64, i1} %.w76.1, 1
  br i1 %.o76.1, label %.trap, label %.go76.1
.go76.1:
  %.r76.1 = extractvalue {i64, i1} %.w76.1, 0
  store i64 %.r76.1, ptr %.s.i64.v.count
  br label %.L81
.L81:
  %.r81.0 = load i64, ptr %.s.long.i
  %.w81.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r81.0, i64 1)
  %.o81.1 = extractvalue {i64, i1} %.w81.1, 1
  br i1 %.o81.1, label %.trap, label %.go81.1
.go81.1:
  %.r81.1 = extractvalue {i64, i1} %.w81.1, 0
  store i64 %.r81.1, ptr %.s.long.i
  br label %.L7, !llvm.loop !6
.L73:
  %.r73.0 = load i64, ptr %.s.i64.v.count
  %.r73.1 = icmp ugt i64 %.r73.0, 0
  store i1 %.r73.1, ptr %.s.i1..c0.if
  br label %.L82
.L82:
  %.r82.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r82.0, label %.L84, label %.L85
.L84:
  %.r84.0 = load i64, ptr %.s.i64.v.count
  %.r84.1 = sub i64 %.r84.0, 1
  %.r84.2 = load i64, ptr %.s.i64.v.count
  %.r84.3 = sub i64 %.r84.2, 1
  %.r84.4 = load i64, ptr %.s.i64.v.count
  %.o84.5 = icmp ult i64 %.r84.4, 1
  br i1 %.o84.5, label %.trap, label %.go84.5
.go84.5:
  %.r84.5 = sub nuw i64 %.r84.4, 1
  %.o84.6 = icmp uge i64 %.r84.5, %.r84.2
  br i1 %.o84.6, label %.trap, label %.go84.6
.go84.6:
  %.r84.6 = sub nuw i64 %.r84.3, %.r84.5
  %.o84.7 = icmp uge i64 %.r84.6, %.r84.0
  br i1 %.o84.7, label %.trap, label %.go84.7
.go84.7:
  %.r84.7 = sub nuw i64 %.r84.1, %.r84.6
  %.d84.8 = load ptr, ptr %.ptr.v
  %.z84.8 = load i64, ptr %.len.v
  %.o84.8 = icmp uge i64 %.r84.7, %.z84.8
  br i1 %.o84.8, label %.trap, label %.go84.8
.go84.8:
  %.p84.8 = getelementptr inbounds i64, ptr %.d84.8, i64 %.r84.7
  %.r84.8 = load i64, ptr %.p84.8, align 8
  store i64 %.r84.8, ptr %.s.long..c0
  br label %.L83
.L85:
  store i64 0, ptr %.s.long..c0
  br label %.L83
.L83:
  %.r83.0 = load i64, ptr %.s.long..c0
  store i64 %.r83.0, ptr %.s.long..value
  br label %.L86
.L86:
  %.d86.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d86.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L87
.L87:
  %.r87.0 = load i64, ptr %.s.long..value
  ret i64 %.r87.0
.L88:
  %.d88.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d88.0)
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
  %.r6.6 = icmp ult i64 12, %.r6.5
  br i1 %.r6.6, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.long.a
  %.r8.1 = load i64, ptr %.s.long.n
  %.w8.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r8.0, i64 %.r8.1)
  %.o8.2 = extractvalue {i64, i1} %.w8.2, 1
  br i1 %.o8.2, label %.trap, label %.go8.2
.go8.2:
  %.r8.2 = extractvalue {i64, i1} %.w8.2, 0
  %.r8.3 = load i64, ptr %.s.long.i
  %.r8.4 = sub i64 %.r8.2, %.r8.3
  %.r8.5 = add i64 %.r8.4, 0
  %.r8.6 = icmp ult i64 32, %.r8.5
  br i1 %.r8.6, label %.L11, label %.L12
.L11:
  %.r11.0 = load i64, ptr %.s.long.i
  %.r11.1 = load i64, ptr %.s.long.a
  %.r11.2 = load i64, ptr %.s.long.n
  %.w11.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r11.1, i64 %.r11.2)
  %.o11.3 = extractvalue {i64, i1} %.w11.3, 1
  br i1 %.o11.3, label %.trap, label %.go11.3
.go11.3:
  %.r11.3 = extractvalue {i64, i1} %.w11.3, 0
  %.r11.4 = icmp slt i64 %.r11.0, %.r11.3
  br i1 %.r11.4, label %.L13, label %.L14
.L13:
  %.r13.0 = load i64, ptr %.s.long.i
  %.r13.1 = icmp sge i64 %.r13.0, -16777216
  br i1 %.r13.1, label %.L15, label %.L16
.L15:
  %.r15.0 = load i64, ptr %.s.long.a
  %.r15.1 = load i64, ptr %.s.long.n
  %.w15.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r15.0, i64 %.r15.1)
  %.o15.2 = extractvalue {i64, i1} %.w15.2, 1
  br i1 %.o15.2, label %.trap, label %.go15.2
.go15.2:
  %.r15.2 = extractvalue {i64, i1} %.w15.2, 0
  %.r15.3 = icmp sle i64 %.r15.2, 16777216
  br i1 %.r15.3, label %.L17, label %.L18
.L17:
  %.r17.0 = load i64, ptr %.s.long.k
  %.r17.1 = icmp sge i64 %.r17.0, -16777216
  br i1 %.r17.1, label %.L19, label %.L20
.L19:
  %.r19.0 = load i64, ptr %.s.long.k
  %.r19.1 = icmp sle i64 %.r19.0, 16777216
  br i1 %.r19.1, label %.L21, label %.L22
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
  br i1 %.r21.4, label %.L23, label %.L10
.L23:
  %.r23.0 = load i64, ptr %.s.i64.v.count
  %.d23.1 = load ptr, ptr %.ptr.v
  %.z23.1 = load i64, ptr %.len.v
  %.r23.1 = add i64 %.z23.1, 0
  %.r23.2 = icmp ult i64 %.r23.0, %.r23.1
  br i1 %.r23.2, label %.L25, label %.L26
.L25:
  %.r25.0 = load i64, ptr %.s.long.a
  %.r25.1 = load i64, ptr %.s.long.n
  %.w25.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r25.0, i64 %.r25.1)
  %.o25.2 = extractvalue {i64, i1} %.w25.2, 1
  br i1 %.o25.2, label %.trap, label %.go25.2
.go25.2:
  %.r25.2 = extractvalue {i64, i1} %.w25.2, 0
  %.r25.3 = load i64, ptr %.s.long.i
  %.r25.4 = sub i64 %.r25.2, %.r25.3
  %.r25.5 = add i64 %.r25.4, 0
  %.d25.6 = load ptr, ptr %.ptr.v
  %.z25.6 = load i64, ptr %.len.v
  %.r25.6 = add i64 %.z25.6, 0
  %.r25.7 = load i64, ptr %.s.i64.v.count
  %.r25.8 = sub i64 %.r25.6, %.r25.7
  %.r25.9 = call i64 @llvm.umin.i64(i64 %.r25.5, i64 %.r25.8)
  store i64 %.r25.9, ptr %.s.i64..fill.turns
  br label %.L27
.L27:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L28
.L28:
  %.r28.0 = load i64, ptr %.s.i64..fill.turn
  %.r28.1 = load i64, ptr %.s.i64..fill.turns
  %.r28.2 = icmp ult i64 %.r28.0, %.r28.1
  br i1 %.r28.2, label %.L29, label %.L24
.L29:
  %.r29.0 = load i64, ptr %.s.long.i
  %.r29.1 = mul i64 %.r29.0, 31
  %.r29.2 = load i64, ptr %.s.long.k
  %.r29.3 = add i64 %.r29.1, %.r29.2
  %.r29.4 = select i1 true, i64 %.r29.3, i64 %.r29.3
  %.z29.5 = icmp eq i64 1009, 0
  br i1 %.z29.5, label %.trap, label %.go29.5
.go29.5:
  %.m29.5 = icmp eq i64 %.r29.4, -9223372036854775808
  %.n29.5 = icmp eq i64 1009, -1
  %.o29.5 = and i1 %.m29.5, %.n29.5
  br i1 %.o29.5, label %.trap, label %.go29.5b
.go29.5b:
  %.r29.5 = call i64 @wyve_near_srem(i64 %.r29.4, i64 1009)
  store i64 %.r29.5, ptr %.s.long..new.Wyve$Int64
  br label %.L30
.L30:
  %.r30.0 = load i64, ptr %.s.i64.v.count
  %.r30.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d30.2 = load ptr, ptr %.ptr.v
  %.z30.2 = load i64, ptr %.len.v
  %.p30.2 = getelementptr inbounds i64, ptr %.d30.2, i64 %.r30.0
  store i64 %.r30.1, ptr %.p30.2, align 8
  br label %.L31
.L31:
  %.r31.0 = load i64, ptr %.s.i64.v.count
  %.r31.1 = add i64 %.r31.0, 1
  store i64 %.r31.1, ptr %.s.i64.v.count
  br label %.L32
.L32:
  %.r32.0 = load i64, ptr %.s.long.i
  %.r32.1 = add i64 %.r32.0, 1
  store i64 %.r32.1, ptr %.s.long.i
  br label %.L33
.L33:
  %.r33.0 = load i64, ptr %.s.i64..fill.turn
  %.r33.1 = add i64 %.r33.0, 1
  store i64 %.r33.1, ptr %.s.i64..fill.turn
  br label %.L28, !llvm.loop !0
.L26:
  br label %.L24
.L24:
  %.r24.0 = load i64, ptr %.s.long.i
  %.r24.1 = load i64, ptr %.s.long.a
  %.r24.2 = load i64, ptr %.s.long.n
  %.w24.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r24.1, i64 %.r24.2)
  %.o24.3 = extractvalue {i64, i1} %.w24.3, 1
  br i1 %.o24.3, label %.trap, label %.go24.3
.go24.3:
  %.r24.3 = extractvalue {i64, i1} %.w24.3, 0
  %.r24.4 = icmp slt i64 %.r24.0, %.r24.3
  br i1 %.r24.4, label %.L34, label %.L35
.L34:
  %.r34.0 = load i64, ptr %.s.long.i
  %.w34.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r34.0, i64 31)
  %.o34.1 = extractvalue {i64, i1} %.w34.1, 1
  br i1 %.o34.1, label %.trap, label %.go34.1
.go34.1:
  %.r34.1 = extractvalue {i64, i1} %.w34.1, 0
  %.r34.2 = load i64, ptr %.s.long.k
  %.w34.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r34.1, i64 %.r34.2)
  %.o34.3 = extractvalue {i64, i1} %.w34.3, 1
  br i1 %.o34.3, label %.trap, label %.go34.3
.go34.3:
  %.r34.3 = extractvalue {i64, i1} %.w34.3, 0
  %.z34.4 = icmp eq i64 1009, 0
  br i1 %.z34.4, label %.trap, label %.go34.4
.go34.4:
  %.m34.4 = icmp eq i64 %.r34.3, -9223372036854775808
  %.n34.4 = icmp eq i64 1009, -1
  %.o34.4 = and i1 %.m34.4, %.n34.4
  br i1 %.o34.4, label %.trap, label %.go34.4b
.go34.4b:
  %.r34.4 = srem i64 %.r34.3, 1009
  store i64 %.r34.4, ptr %.s.long..new.Wyve$Int64
  br label %.L36
.L36:
  %.r36.0 = load i64, ptr %.s.i64.v.count
  %.d36.1 = load ptr, ptr %.ptr.v
  %.z36.1 = load i64, ptr %.len.v
  %.r36.1 = add i64 %.z36.1, 0
  %.r36.2 = icmp uge i64 %.r36.0, %.r36.1
  br i1 %.r36.2, label %.L38, label %.L39
.L38:
  %.d38.0 = load ptr, ptr %.ptr.v
  %.z38.0 = load i64, ptr %.len.v
  %.r38.0 = add i64 %.z38.0, 0
  %.w38.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r38.0, i64 2)
  %.o38.1 = extractvalue {i64, i1} %.w38.1, 1
  br i1 %.o38.1, label %.trap, label %.go38.1
.go38.1:
  %.r38.1 = extractvalue {i64, i1} %.w38.1, 0
  %.w38.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r38.1, i64 8)
  %.o38.2 = extractvalue {i64, i1} %.w38.2, 1
  br i1 %.o38.2, label %.trap, label %.go38.2
.go38.2:
  %.r38.2 = extractvalue {i64, i1} %.w38.2, 0
  store i64 %.r38.2, ptr %.s.i64.v.length
  br label %.L40
.L40:
  %.n40.0 = load i64, ptr %.s.i64.v.length
  %.o40.0 = icmp uge i64 %.n40.0, 4611686018427387904
  br i1 %.o40.0, label %.trap, label %.go40.0
.go40.0:
  %.h40.0 = load i64, ptr %.len.v
  %.u40.0 = icmp ugt i64 %.h40.0, %.n40.0
  br i1 %.u40.0, label %.trap, label %.go40.0u
.go40.0u:
  %.f40.0 = load ptr, ptr %.ptr.v
  %.w40.0 = icmp eq ptr %.f40.0, null
  br i1 %.w40.0, label %.trap, label %.go40.0w
.go40.0w:
  %.w40.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n40.0, i64 8)
  %.o40.0y = extractvalue {i64, i1} %.w40.0y, 1
  br i1 %.o40.0y, label %.trap, label %.go40.0y
.go40.0y:
  %.y40.0 = extractvalue {i64, i1} %.w40.0y, 0
  %.g40.0 = mul i64 %.h40.0, 8
  %.d40.0 = call ptr @wyve_pool_stretch(ptr %.f40.0, i64 %.g40.0, i64 %.y40.0, i1 true)
  store ptr %.d40.0, ptr %.ptr.v
  store i64 %.n40.0, ptr %.len.v
  br label %.L41
.L41:
  %.r41.0 = load i64, ptr %.s.i64.v.count
  %.r41.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d41.2 = load ptr, ptr %.ptr.v
  %.z41.2 = load i64, ptr %.len.v
  %.o41.2 = icmp uge i64 %.r41.0, %.z41.2
  br i1 %.o41.2, label %.trap, label %.go41.2
.go41.2:
  %.p41.2 = getelementptr inbounds i64, ptr %.d41.2, i64 %.r41.0
  store i64 %.r41.1, ptr %.p41.2, align 8
  br label %.L37
.L39:
  %.r39.0 = load i64, ptr %.s.i64.v.count
  %.r39.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d39.2 = load ptr, ptr %.ptr.v
  %.z39.2 = load i64, ptr %.len.v
  %.o39.2 = icmp uge i64 %.r39.0, %.z39.2
  br i1 %.o39.2, label %.trap, label %.go39.2
.go39.2:
  %.p39.2 = getelementptr inbounds i64, ptr %.d39.2, i64 %.r39.0
  store i64 %.r39.1, ptr %.p39.2, align 8
  br label %.L37
.L37:
  %.r37.0 = load i64, ptr %.s.i64.v.count
  %.w37.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r37.0, i64 1)
  %.o37.1 = extractvalue {i64, i1} %.w37.1, 1
  br i1 %.o37.1, label %.trap, label %.go37.1
.go37.1:
  %.r37.1 = extractvalue {i64, i1} %.w37.1, 0
  store i64 %.r37.1, ptr %.s.i64.v.count
  br label %.L42
.L42:
  %.r42.0 = load i64, ptr %.s.long.i
  %.w42.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r42.0, i64 1)
  %.o42.1 = extractvalue {i64, i1} %.w42.1, 1
  br i1 %.o42.1, label %.trap, label %.go42.1
.go42.1:
  %.r42.1 = extractvalue {i64, i1} %.w42.1, 0
  store i64 %.r42.1, ptr %.s.long.i
  br label %.L21, !llvm.loop !1
.L35:
  br label %.L21, !llvm.loop !2
.L22:
  br label %.L10
.L20:
  br label %.L10
.L18:
  br label %.L10
.L16:
  br label %.L10
.L14:
  br label %.L10
.L12:
  br label %.L10
.L10:
  %.r10.0 = load i64, ptr %.s.long.i
  %.r10.1 = load i64, ptr %.s.long.a
  %.r10.2 = load i64, ptr %.s.long.n
  %.w10.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r10.1, i64 %.r10.2)
  %.o10.3 = extractvalue {i64, i1} %.w10.3, 1
  br i1 %.o10.3, label %.trap, label %.go10.3
.go10.3:
  %.r10.3 = extractvalue {i64, i1} %.w10.3, 0
  %.r10.4 = icmp slt i64 %.r10.0, %.r10.3
  br i1 %.r10.4, label %.L43, label %.L44
.L43:
  %.r43.0 = load i64, ptr %.s.long.i
  %.r43.1 = icmp sge i64 %.r43.0, -72057594037927936
  br i1 %.r43.1, label %.L45, label %.L46
.L45:
  %.r45.0 = load i64, ptr %.s.long.a
  %.r45.1 = load i64, ptr %.s.long.n
  %.w45.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r45.0, i64 %.r45.1)
  %.o45.2 = extractvalue {i64, i1} %.w45.2, 1
  br i1 %.o45.2, label %.trap, label %.go45.2
.go45.2:
  %.r45.2 = extractvalue {i64, i1} %.w45.2, 0
  %.r45.3 = icmp sle i64 %.r45.2, 72057594037927936
  br i1 %.r45.3, label %.L47, label %.L48
.L47:
  %.r47.0 = load i64, ptr %.s.long.k
  %.r47.1 = icmp sge i64 %.r47.0, -72057594037927936
  br i1 %.r47.1, label %.L49, label %.L50
.L49:
  %.r49.0 = load i64, ptr %.s.long.k
  %.r49.1 = icmp sle i64 %.r49.0, 72057594037927936
  br i1 %.r49.1, label %.L51, label %.L52
.L51:
  %.r51.0 = load i64, ptr %.s.long.i
  %.r51.1 = load i64, ptr %.s.long.a
  %.r51.2 = load i64, ptr %.s.long.n
  %.w51.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r51.1, i64 %.r51.2)
  %.o51.3 = extractvalue {i64, i1} %.w51.3, 1
  br i1 %.o51.3, label %.trap, label %.go51.3
.go51.3:
  %.r51.3 = extractvalue {i64, i1} %.w51.3, 0
  %.r51.4 = icmp slt i64 %.r51.0, %.r51.3
  br i1 %.r51.4, label %.L53, label %.L7
.L53:
  %.r53.0 = load i64, ptr %.s.i64.v.count
  %.d53.1 = load ptr, ptr %.ptr.v
  %.z53.1 = load i64, ptr %.len.v
  %.r53.1 = add i64 %.z53.1, 0
  %.r53.2 = icmp ult i64 %.r53.0, %.r53.1
  br i1 %.r53.2, label %.L55, label %.L56
.L55:
  %.r55.0 = load i64, ptr %.s.long.a
  %.r55.1 = load i64, ptr %.s.long.n
  %.w55.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r55.0, i64 %.r55.1)
  %.o55.2 = extractvalue {i64, i1} %.w55.2, 1
  br i1 %.o55.2, label %.trap, label %.go55.2
.go55.2:
  %.r55.2 = extractvalue {i64, i1} %.w55.2, 0
  %.r55.3 = load i64, ptr %.s.long.i
  %.r55.4 = sub i64 %.r55.2, %.r55.3
  %.r55.5 = add i64 %.r55.4, 0
  %.d55.6 = load ptr, ptr %.ptr.v
  %.z55.6 = load i64, ptr %.len.v
  %.r55.6 = add i64 %.z55.6, 0
  %.r55.7 = load i64, ptr %.s.i64.v.count
  %.r55.8 = sub i64 %.r55.6, %.r55.7
  %.r55.9 = call i64 @llvm.umin.i64(i64 %.r55.5, i64 %.r55.8)
  store i64 %.r55.9, ptr %.s.i64..fill.turns
  br label %.L57
.L57:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L58
.L58:
  %.r58.0 = load i64, ptr %.s.i64..fill.turn
  %.r58.1 = load i64, ptr %.s.i64..fill.turns
  %.r58.2 = icmp ult i64 %.r58.0, %.r58.1
  br i1 %.r58.2, label %.L59, label %.L54
.L59:
  %.r59.0 = load i64, ptr %.s.long.i
  %.r59.1 = mul i64 %.r59.0, 31
  %.r59.2 = load i64, ptr %.s.long.k
  %.r59.3 = add i64 %.r59.1, %.r59.2
  %.z59.4 = icmp eq i64 1009, 0
  br i1 %.z59.4, label %.trap, label %.go59.4
.go59.4:
  %.m59.4 = icmp eq i64 %.r59.3, -9223372036854775808
  %.n59.4 = icmp eq i64 1009, -1
  %.o59.4 = and i1 %.m59.4, %.n59.4
  br i1 %.o59.4, label %.trap, label %.go59.4b
.go59.4b:
  %.r59.4 = srem i64 %.r59.3, 1009
  store i64 %.r59.4, ptr %.s.long..new.Wyve$Int64
  br label %.L60
.L60:
  %.r60.0 = load i64, ptr %.s.i64.v.count
  %.r60.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d60.2 = load ptr, ptr %.ptr.v
  %.z60.2 = load i64, ptr %.len.v
  %.p60.2 = getelementptr inbounds i64, ptr %.d60.2, i64 %.r60.0
  store i64 %.r60.1, ptr %.p60.2, align 8
  br label %.L61
.L61:
  %.r61.0 = load i64, ptr %.s.i64.v.count
  %.r61.1 = add i64 %.r61.0, 1
  store i64 %.r61.1, ptr %.s.i64.v.count
  br label %.L62
.L62:
  %.r62.0 = load i64, ptr %.s.long.i
  %.r62.1 = add i64 %.r62.0, 1
  store i64 %.r62.1, ptr %.s.long.i
  br label %.L63
.L63:
  %.r63.0 = load i64, ptr %.s.i64..fill.turn
  %.r63.1 = add i64 %.r63.0, 1
  store i64 %.r63.1, ptr %.s.i64..fill.turn
  br label %.L58, !llvm.loop !3
.L56:
  br label %.L54
.L54:
  %.r54.0 = load i64, ptr %.s.long.i
  %.r54.1 = load i64, ptr %.s.long.a
  %.r54.2 = load i64, ptr %.s.long.n
  %.w54.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r54.1, i64 %.r54.2)
  %.o54.3 = extractvalue {i64, i1} %.w54.3, 1
  br i1 %.o54.3, label %.trap, label %.go54.3
.go54.3:
  %.r54.3 = extractvalue {i64, i1} %.w54.3, 0
  %.r54.4 = icmp slt i64 %.r54.0, %.r54.3
  br i1 %.r54.4, label %.L64, label %.L65
.L64:
  %.r64.0 = load i64, ptr %.s.long.i
  %.w64.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r64.0, i64 31)
  %.o64.1 = extractvalue {i64, i1} %.w64.1, 1
  br i1 %.o64.1, label %.trap, label %.go64.1
.go64.1:
  %.r64.1 = extractvalue {i64, i1} %.w64.1, 0
  %.r64.2 = load i64, ptr %.s.long.k
  %.w64.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r64.1, i64 %.r64.2)
  %.o64.3 = extractvalue {i64, i1} %.w64.3, 1
  br i1 %.o64.3, label %.trap, label %.go64.3
.go64.3:
  %.r64.3 = extractvalue {i64, i1} %.w64.3, 0
  %.z64.4 = icmp eq i64 1009, 0
  br i1 %.z64.4, label %.trap, label %.go64.4
.go64.4:
  %.m64.4 = icmp eq i64 %.r64.3, -9223372036854775808
  %.n64.4 = icmp eq i64 1009, -1
  %.o64.4 = and i1 %.m64.4, %.n64.4
  br i1 %.o64.4, label %.trap, label %.go64.4b
.go64.4b:
  %.r64.4 = srem i64 %.r64.3, 1009
  store i64 %.r64.4, ptr %.s.long..new.Wyve$Int64
  br label %.L66
.L66:
  %.r66.0 = load i64, ptr %.s.i64.v.count
  %.d66.1 = load ptr, ptr %.ptr.v
  %.z66.1 = load i64, ptr %.len.v
  %.r66.1 = add i64 %.z66.1, 0
  %.r66.2 = icmp uge i64 %.r66.0, %.r66.1
  br i1 %.r66.2, label %.L68, label %.L69
.L68:
  %.d68.0 = load ptr, ptr %.ptr.v
  %.z68.0 = load i64, ptr %.len.v
  %.r68.0 = add i64 %.z68.0, 0
  %.w68.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r68.0, i64 2)
  %.o68.1 = extractvalue {i64, i1} %.w68.1, 1
  br i1 %.o68.1, label %.trap, label %.go68.1
.go68.1:
  %.r68.1 = extractvalue {i64, i1} %.w68.1, 0
  %.w68.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r68.1, i64 8)
  %.o68.2 = extractvalue {i64, i1} %.w68.2, 1
  br i1 %.o68.2, label %.trap, label %.go68.2
.go68.2:
  %.r68.2 = extractvalue {i64, i1} %.w68.2, 0
  store i64 %.r68.2, ptr %.s.i64.v.length
  br label %.L70
.L70:
  %.n70.0 = load i64, ptr %.s.i64.v.length
  %.o70.0 = icmp uge i64 %.n70.0, 4611686018427387904
  br i1 %.o70.0, label %.trap, label %.go70.0
.go70.0:
  %.h70.0 = load i64, ptr %.len.v
  %.u70.0 = icmp ugt i64 %.h70.0, %.n70.0
  br i1 %.u70.0, label %.trap, label %.go70.0u
.go70.0u:
  %.f70.0 = load ptr, ptr %.ptr.v
  %.w70.0 = icmp eq ptr %.f70.0, null
  br i1 %.w70.0, label %.trap, label %.go70.0w
.go70.0w:
  %.w70.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n70.0, i64 8)
  %.o70.0y = extractvalue {i64, i1} %.w70.0y, 1
  br i1 %.o70.0y, label %.trap, label %.go70.0y
.go70.0y:
  %.y70.0 = extractvalue {i64, i1} %.w70.0y, 0
  %.g70.0 = mul i64 %.h70.0, 8
  %.d70.0 = call ptr @wyve_pool_stretch(ptr %.f70.0, i64 %.g70.0, i64 %.y70.0, i1 true)
  store ptr %.d70.0, ptr %.ptr.v
  store i64 %.n70.0, ptr %.len.v
  br label %.L71
.L71:
  %.r71.0 = load i64, ptr %.s.i64.v.count
  %.r71.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d71.2 = load ptr, ptr %.ptr.v
  %.z71.2 = load i64, ptr %.len.v
  %.o71.2 = icmp uge i64 %.r71.0, %.z71.2
  br i1 %.o71.2, label %.trap, label %.go71.2
.go71.2:
  %.p71.2 = getelementptr inbounds i64, ptr %.d71.2, i64 %.r71.0
  store i64 %.r71.1, ptr %.p71.2, align 8
  br label %.L67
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
  br label %.L67
.L67:
  %.r67.0 = load i64, ptr %.s.i64.v.count
  %.w67.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r67.0, i64 1)
  %.o67.1 = extractvalue {i64, i1} %.w67.1, 1
  br i1 %.o67.1, label %.trap, label %.go67.1
.go67.1:
  %.r67.1 = extractvalue {i64, i1} %.w67.1, 0
  store i64 %.r67.1, ptr %.s.i64.v.count
  br label %.L72
.L72:
  %.r72.0 = load i64, ptr %.s.long.i
  %.w72.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r72.0, i64 1)
  %.o72.1 = extractvalue {i64, i1} %.w72.1, 1
  br i1 %.o72.1, label %.trap, label %.go72.1
.go72.1:
  %.r72.1 = extractvalue {i64, i1} %.w72.1, 0
  store i64 %.r72.1, ptr %.s.long.i
  br label %.L51, !llvm.loop !4
.L65:
  br label %.L51, !llvm.loop !5
.L52:
  br label %.L7
.L50:
  br label %.L7
.L48:
  br label %.L7
.L46:
  br label %.L7
.L44:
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
  br i1 %.r7.4, label %.L74, label %.L73
.L74:
  %.r74.0 = load i64, ptr %.s.long.i
  %.w74.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r74.0, i64 31)
  %.o74.1 = extractvalue {i64, i1} %.w74.1, 1
  br i1 %.o74.1, label %.trap, label %.go74.1
.go74.1:
  %.r74.1 = extractvalue {i64, i1} %.w74.1, 0
  %.r74.2 = load i64, ptr %.s.long.k
  %.w74.3 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r74.1, i64 %.r74.2)
  %.o74.3 = extractvalue {i64, i1} %.w74.3, 1
  br i1 %.o74.3, label %.trap, label %.go74.3
.go74.3:
  %.r74.3 = extractvalue {i64, i1} %.w74.3, 0
  %.z74.4 = icmp eq i64 1009, 0
  br i1 %.z74.4, label %.trap, label %.go74.4
.go74.4:
  %.m74.4 = icmp eq i64 %.r74.3, -9223372036854775808
  %.n74.4 = icmp eq i64 1009, -1
  %.o74.4 = and i1 %.m74.4, %.n74.4
  br i1 %.o74.4, label %.trap, label %.go74.4b
.go74.4b:
  %.r74.4 = srem i64 %.r74.3, 1009
  store i64 %.r74.4, ptr %.s.long..new.Wyve$Int64
  br label %.L75
.L75:
  %.r75.0 = load i64, ptr %.s.i64.v.count
  %.d75.1 = load ptr, ptr %.ptr.v
  %.z75.1 = load i64, ptr %.len.v
  %.r75.1 = add i64 %.z75.1, 0
  %.r75.2 = icmp uge i64 %.r75.0, %.r75.1
  br i1 %.r75.2, label %.L77, label %.L78
.L77:
  %.d77.0 = load ptr, ptr %.ptr.v
  %.z77.0 = load i64, ptr %.len.v
  %.r77.0 = add i64 %.z77.0, 0
  %.w77.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r77.0, i64 2)
  %.o77.1 = extractvalue {i64, i1} %.w77.1, 1
  br i1 %.o77.1, label %.trap, label %.go77.1
.go77.1:
  %.r77.1 = extractvalue {i64, i1} %.w77.1, 0
  %.w77.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r77.1, i64 8)
  %.o77.2 = extractvalue {i64, i1} %.w77.2, 1
  br i1 %.o77.2, label %.trap, label %.go77.2
.go77.2:
  %.r77.2 = extractvalue {i64, i1} %.w77.2, 0
  store i64 %.r77.2, ptr %.s.i64.v.length
  br label %.L79
.L79:
  %.n79.0 = load i64, ptr %.s.i64.v.length
  %.o79.0 = icmp uge i64 %.n79.0, 4611686018427387904
  br i1 %.o79.0, label %.trap, label %.go79.0
.go79.0:
  %.h79.0 = load i64, ptr %.len.v
  %.u79.0 = icmp ugt i64 %.h79.0, %.n79.0
  br i1 %.u79.0, label %.trap, label %.go79.0u
.go79.0u:
  %.f79.0 = load ptr, ptr %.ptr.v
  %.w79.0 = icmp eq ptr %.f79.0, null
  br i1 %.w79.0, label %.trap, label %.go79.0w
.go79.0w:
  %.w79.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n79.0, i64 8)
  %.o79.0y = extractvalue {i64, i1} %.w79.0y, 1
  br i1 %.o79.0y, label %.trap, label %.go79.0y
.go79.0y:
  %.y79.0 = extractvalue {i64, i1} %.w79.0y, 0
  %.g79.0 = mul i64 %.h79.0, 8
  %.d79.0 = call ptr @wyve_pool_stretch(ptr %.f79.0, i64 %.g79.0, i64 %.y79.0, i1 true)
  store ptr %.d79.0, ptr %.ptr.v
  store i64 %.n79.0, ptr %.len.v
  br label %.L80
.L80:
  %.r80.0 = load i64, ptr %.s.i64.v.count
  %.r80.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d80.2 = load ptr, ptr %.ptr.v
  %.z80.2 = load i64, ptr %.len.v
  %.o80.2 = icmp uge i64 %.r80.0, %.z80.2
  br i1 %.o80.2, label %.trap, label %.go80.2
.go80.2:
  %.p80.2 = getelementptr inbounds i64, ptr %.d80.2, i64 %.r80.0
  store i64 %.r80.1, ptr %.p80.2, align 8
  br label %.L76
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
  br label %.L76
.L76:
  %.r76.0 = load i64, ptr %.s.i64.v.count
  %.w76.1 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r76.0, i64 1)
  %.o76.1 = extractvalue {i64, i1} %.w76.1, 1
  br i1 %.o76.1, label %.trap, label %.go76.1
.go76.1:
  %.r76.1 = extractvalue {i64, i1} %.w76.1, 0
  store i64 %.r76.1, ptr %.s.i64.v.count
  br label %.L81
.L81:
  %.r81.0 = load i64, ptr %.s.long.i
  %.w81.1 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r81.0, i64 1)
  %.o81.1 = extractvalue {i64, i1} %.w81.1, 1
  br i1 %.o81.1, label %.trap, label %.go81.1
.go81.1:
  %.r81.1 = extractvalue {i64, i1} %.w81.1, 0
  store i64 %.r81.1, ptr %.s.long.i
  br label %.L7, !llvm.loop !6
.L73:
  %.r73.0 = load i64, ptr %.s.i64.v.count
  %.r73.1 = icmp ugt i64 %.r73.0, 0
  store i1 %.r73.1, ptr %.s.i1..c0.if
  br label %.L82
.L82:
  %.r82.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r82.0, label %.L84, label %.L85
.L84:
  %.r84.0 = load i64, ptr %.s.i64.v.count
  %.r84.1 = sub i64 %.r84.0, 1
  %.r84.2 = load i64, ptr %.s.i64.v.count
  %.r84.3 = sub i64 %.r84.2, 1
  %.r84.4 = load i64, ptr %.s.i64.v.count
  %.o84.5 = icmp ult i64 %.r84.4, 1
  br i1 %.o84.5, label %.trap, label %.go84.5
.go84.5:
  %.r84.5 = sub nuw i64 %.r84.4, 1
  %.o84.6 = icmp uge i64 %.r84.5, %.r84.2
  br i1 %.o84.6, label %.trap, label %.go84.6
.go84.6:
  %.r84.6 = sub nuw i64 %.r84.3, %.r84.5
  %.o84.7 = icmp uge i64 %.r84.6, %.r84.0
  br i1 %.o84.7, label %.trap, label %.go84.7
.go84.7:
  %.r84.7 = sub nuw i64 %.r84.1, %.r84.6
  %.d84.8 = load ptr, ptr %.ptr.v
  %.z84.8 = load i64, ptr %.len.v
  %.o84.8 = icmp uge i64 %.r84.7, %.z84.8
  br i1 %.o84.8, label %.trap, label %.go84.8
.go84.8:
  %.p84.8 = getelementptr inbounds i64, ptr %.d84.8, i64 %.r84.7
  %.r84.8 = load i64, ptr %.p84.8, align 8
  store i64 %.r84.8, ptr %.s.long..c0
  br label %.L83
.L85:
  store i64 0, ptr %.s.long..c0
  br label %.L83
.L83:
  %.r83.0 = load i64, ptr %.s.long..c0
  store i64 %.r83.0, ptr %.s.long..value
  br label %.L86
.L86:
  %.d86.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d86.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L87
.L87:
  %.r87.0 = load i64, ptr %.s.long..value
  ret i64 %.r87.0
.L88:
  %.d88.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d88.0)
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
  %.r10.0 = load i64, ptr %.s.i64..to.i
  %.r10.1 = load i64, ptr %.s.i64..at.i
  %.r10.2 = sub i64 %.r10.0, %.r10.1
  %.r10.3 = icmp ult i64 12, %.r10.2
  br i1 %.r10.3, label %.L12, label %.L13
.L12:
  %.r12.0 = load i64, ptr %.s.i64..at.i
  %.r12.1 = load i64, ptr %.s.i64..to.i
  %.r12.2 = icmp ult i64 %.r12.0, %.r12.1
  br i1 %.r12.2, label %.L14, label %.L15
.L14:
  %.r14.0 = load i64, ptr %.s.i64..to.i
  %.r14.1 = icmp ule i64 %.r14.0, 67108864
  br i1 %.r14.1, label %.L16, label %.L17
.L16:
  %.r16.0 = load i32, ptr %.s.i32.a
  %.r16.1 = icmp sge i32 %.r16.0, -67108864
  br i1 %.r16.1, label %.L18, label %.L19
.L18:
  %.r18.0 = load i32, ptr %.s.i32.a
  %.r18.1 = icmp sle i32 %.r18.0, 67108864
  br i1 %.r18.1, label %.L20, label %.L21
.L20:
  %.r20.0 = load i64, ptr %.s.i64..at.i
  %.r20.1 = load i64, ptr %.s.i64..to.i
  %.r20.2 = icmp ult i64 %.r20.0, %.r20.1
  br i1 %.r20.2, label %.L22, label %.L11
.L22:
  %.r22.0 = load i64, ptr %.s.i64.v.count
  %.d22.1 = load ptr, ptr %.ptr.v
  %.z22.1 = load i64, ptr %.len.v
  %.r22.1 = add i64 %.z22.1, 0
  %.r22.2 = icmp ult i64 %.r22.0, %.r22.1
  br i1 %.r22.2, label %.L24, label %.L25
.L24:
  %.r24.0 = load i64, ptr %.s.i64..to.i
  %.r24.1 = load i64, ptr %.s.i64..at.i
  %.r24.2 = sub i64 %.r24.0, %.r24.1
  %.d24.3 = load ptr, ptr %.ptr.v
  %.z24.3 = load i64, ptr %.len.v
  %.r24.3 = add i64 %.z24.3, 0
  %.r24.4 = load i64, ptr %.s.i64.v.count
  %.r24.5 = sub i64 %.r24.3, %.r24.4
  %.r24.6 = call i64 @llvm.umin.i64(i64 %.r24.2, i64 %.r24.5)
  store i64 %.r24.6, ptr %.s.i64..fill.turns
  br label %.L26
.L26:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64..fill.turn
  %.r27.1 = load i64, ptr %.s.i64..fill.turns
  %.r27.2 = icmp ult i64 %.r27.0, %.r27.1
  br i1 %.r27.2, label %.L28, label %.L23
.L28:
  %.r28.0 = load i32, ptr %.s.i32.a
  %.r28.1 = load i64, ptr %.s.i64..at.i
  %.o28.2 = icmp ugt i64 %.r28.1, 2147483647
  br i1 %.o28.2, label %.trap, label %.go28.2
.go28.2:
  %.r28.2 = trunc i64 %.r28.1 to i32
  %.r28.3 = add i32 %.r28.0, %.r28.2
  %.z28.4 = icmp eq i32 7, 0
  br i1 %.z28.4, label %.trap, label %.go28.4
.go28.4:
  %.m28.4 = icmp eq i32 %.r28.3, -2147483648
  %.n28.4 = icmp eq i32 7, -1
  %.o28.4 = and i1 %.m28.4, %.n28.4
  br i1 %.o28.4, label %.trap, label %.go28.4b
.go28.4b:
  %.r28.4 = srem i32 %.r28.3, 7
  store i32 %.r28.4, ptr %.s.i32..new.int
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.i64.v.count
  %.r29.1 = load i32, ptr %.s.i32..new.int
  %.d29.2 = load ptr, ptr %.ptr.v
  %.z29.2 = load i64, ptr %.len.v
  %.p29.2 = getelementptr inbounds i32, ptr %.d29.2, i64 %.r29.0
  store i32 %.r29.1, ptr %.p29.2, align 4
  br label %.L30
.L30:
  %.r30.0 = load i64, ptr %.s.i64.v.count
  %.r30.1 = add i64 %.r30.0, 1
  store i64 %.r30.1, ptr %.s.i64.v.count
  br label %.L31
.L31:
  %.r31.0 = load i64, ptr %.s.i64..at.i
  %.r31.1 = add i64 %.r31.0, 1
  store i64 %.r31.1, ptr %.s.i64..at.i
  br label %.L32
.L32:
  %.r32.0 = load i64, ptr %.s.i64..fill.turn
  %.r32.1 = add i64 %.r32.0, 1
  store i64 %.r32.1, ptr %.s.i64..fill.turn
  br label %.L27, !llvm.loop !15
.L25:
  br label %.L23
.L23:
  %.r23.0 = load i64, ptr %.s.i64..at.i
  %.r23.1 = load i64, ptr %.s.i64..to.i
  %.r23.2 = icmp ult i64 %.r23.0, %.r23.1
  br i1 %.r23.2, label %.L33, label %.L34
.L33:
  %.r33.0 = load i32, ptr %.s.i32.a
  %.r33.1 = load i64, ptr %.s.i64..at.i
  %.o33.2 = icmp ugt i64 %.r33.1, 2147483647
  br i1 %.o33.2, label %.trap, label %.go33.2
.go33.2:
  %.r33.2 = trunc i64 %.r33.1 to i32
  %.w33.3 = call {i32, i1} @llvm.sadd.with.overflow.i32(i32 %.r33.0, i32 %.r33.2)
  %.o33.3 = extractvalue {i32, i1} %.w33.3, 1
  br i1 %.o33.3, label %.trap, label %.go33.3
.go33.3:
  %.r33.3 = extractvalue {i32, i1} %.w33.3, 0
  %.z33.4 = icmp eq i32 7, 0
  br i1 %.z33.4, label %.trap, label %.go33.4
.go33.4:
  %.m33.4 = icmp eq i32 %.r33.3, -2147483648
  %.n33.4 = icmp eq i32 7, -1
  %.o33.4 = and i1 %.m33.4, %.n33.4
  br i1 %.o33.4, label %.trap, label %.go33.4b
.go33.4b:
  %.r33.4 = srem i32 %.r33.3, 7
  store i32 %.r33.4, ptr %.s.i32..new.int
  br label %.L35
.L35:
  %.a35.0 = load i64, ptr %.s.i64.v.count
  %.b35.0 = load i64, ptr %.s.i64..at.i
  %.c35.0 = icmp ule i64 %.a35.0, %.b35.0
  call void @llvm.assume(i1 %.c35.0)
  br label %.L36
.L36:
  %.r36.0 = load i64, ptr %.s.i64.v.count
  %.d36.1 = load ptr, ptr %.ptr.v
  %.z36.1 = load i64, ptr %.len.v
  %.r36.1 = add i64 %.z36.1, 0
  %.r36.2 = icmp uge i64 %.r36.0, %.r36.1
  br i1 %.r36.2, label %.L38, label %.L39
.L38:
  %.d38.0 = load ptr, ptr %.ptr.v
  %.z38.0 = load i64, ptr %.len.v
  %.r38.0 = add i64 %.z38.0, 0
  %.w38.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r38.0, i64 2)
  %.o38.1 = extractvalue {i64, i1} %.w38.1, 1
  br i1 %.o38.1, label %.trap, label %.go38.1
.go38.1:
  %.r38.1 = extractvalue {i64, i1} %.w38.1, 0
  %.w38.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r38.1, i64 8)
  %.o38.2 = extractvalue {i64, i1} %.w38.2, 1
  br i1 %.o38.2, label %.trap, label %.go38.2
.go38.2:
  %.r38.2 = extractvalue {i64, i1} %.w38.2, 0
  store i64 %.r38.2, ptr %.s.i64.v.length
  br label %.L40
.L40:
  %.n40.0 = load i64, ptr %.s.i64.v.length
  %.o40.0 = icmp uge i64 %.n40.0, 4611686018427387904
  br i1 %.o40.0, label %.trap, label %.go40.0
.go40.0:
  %.h40.0 = load i64, ptr %.len.v
  %.u40.0 = icmp ugt i64 %.h40.0, %.n40.0
  br i1 %.u40.0, label %.trap, label %.go40.0u
.go40.0u:
  %.f40.0 = load ptr, ptr %.ptr.v
  %.w40.0 = icmp eq ptr %.f40.0, null
  br i1 %.w40.0, label %.trap, label %.go40.0w
.go40.0w:
  %.w40.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n40.0, i64 4)
  %.o40.0y = extractvalue {i64, i1} %.w40.0y, 1
  br i1 %.o40.0y, label %.trap, label %.go40.0y
.go40.0y:
  %.y40.0 = extractvalue {i64, i1} %.w40.0y, 0
  %.g40.0 = mul i64 %.h40.0, 4
  %.d40.0 = call ptr @wyve_pool_stretch(ptr %.f40.0, i64 %.g40.0, i64 %.y40.0, i1 true)
  store ptr %.d40.0, ptr %.ptr.v
  store i64 %.n40.0, ptr %.len.v
  br label %.L41
.L41:
  %.r41.0 = load i64, ptr %.s.i64.v.count
  %.r41.1 = load i32, ptr %.s.i32..new.int
  %.d41.2 = load ptr, ptr %.ptr.v
  %.z41.2 = load i64, ptr %.len.v
  %.o41.2 = icmp uge i64 %.r41.0, %.z41.2
  br i1 %.o41.2, label %.trap, label %.go41.2
.go41.2:
  %.p41.2 = getelementptr inbounds i32, ptr %.d41.2, i64 %.r41.0
  store i32 %.r41.1, ptr %.p41.2, align 4
  br label %.L37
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
  br label %.L37
.L37:
  %.r37.0 = load i64, ptr %.s.i64.v.count
  %.r37.1 = add i64 %.r37.0, 1
  store i64 %.r37.1, ptr %.s.i64.v.count
  br label %.L42
.L42:
  %.r42.0 = load i64, ptr %.s.i64..at.i
  %.r42.1 = add i64 %.r42.0, 1
  store i64 %.r42.1, ptr %.s.i64..at.i
  br label %.L20, !llvm.loop !16
.L34:
  br label %.L20, !llvm.loop !17
.L21:
  br label %.L11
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
  br i1 %.r11.2, label %.L44, label %.L43
.L44:
  %.r44.0 = load i32, ptr %.s.i32.a
  %.r44.1 = load i64, ptr %.s.i64..at.i
  %.o44.2 = icmp ugt i64 %.r44.1, 2147483647
  br i1 %.o44.2, label %.trap, label %.go44.2
.go44.2:
  %.r44.2 = trunc i64 %.r44.1 to i32
  %.w44.3 = call {i32, i1} @llvm.sadd.with.overflow.i32(i32 %.r44.0, i32 %.r44.2)
  %.o44.3 = extractvalue {i32, i1} %.w44.3, 1
  br i1 %.o44.3, label %.trap, label %.go44.3
.go44.3:
  %.r44.3 = extractvalue {i32, i1} %.w44.3, 0
  %.z44.4 = icmp eq i32 7, 0
  br i1 %.z44.4, label %.trap, label %.go44.4
.go44.4:
  %.m44.4 = icmp eq i32 %.r44.3, -2147483648
  %.n44.4 = icmp eq i32 7, -1
  %.o44.4 = and i1 %.m44.4, %.n44.4
  br i1 %.o44.4, label %.trap, label %.go44.4b
.go44.4b:
  %.r44.4 = srem i32 %.r44.3, 7
  store i32 %.r44.4, ptr %.s.i32..new.int
  br label %.L45
.L45:
  %.a45.0 = load i64, ptr %.s.i64.v.count
  %.b45.0 = load i64, ptr %.s.i64..at.i
  %.c45.0 = icmp ule i64 %.a45.0, %.b45.0
  call void @llvm.assume(i1 %.c45.0)
  br label %.L46
.L46:
  %.r46.0 = load i64, ptr %.s.i64.v.count
  %.d46.1 = load ptr, ptr %.ptr.v
  %.z46.1 = load i64, ptr %.len.v
  %.r46.1 = add i64 %.z46.1, 0
  %.r46.2 = icmp uge i64 %.r46.0, %.r46.1
  br i1 %.r46.2, label %.L48, label %.L49
.L48:
  %.d48.0 = load ptr, ptr %.ptr.v
  %.z48.0 = load i64, ptr %.len.v
  %.r48.0 = add i64 %.z48.0, 0
  %.w48.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r48.0, i64 2)
  %.o48.1 = extractvalue {i64, i1} %.w48.1, 1
  br i1 %.o48.1, label %.trap, label %.go48.1
.go48.1:
  %.r48.1 = extractvalue {i64, i1} %.w48.1, 0
  %.w48.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r48.1, i64 8)
  %.o48.2 = extractvalue {i64, i1} %.w48.2, 1
  br i1 %.o48.2, label %.trap, label %.go48.2
.go48.2:
  %.r48.2 = extractvalue {i64, i1} %.w48.2, 0
  store i64 %.r48.2, ptr %.s.i64.v.length
  br label %.L50
.L50:
  %.n50.0 = load i64, ptr %.s.i64.v.length
  %.o50.0 = icmp uge i64 %.n50.0, 4611686018427387904
  br i1 %.o50.0, label %.trap, label %.go50.0
.go50.0:
  %.h50.0 = load i64, ptr %.len.v
  %.u50.0 = icmp ugt i64 %.h50.0, %.n50.0
  br i1 %.u50.0, label %.trap, label %.go50.0u
.go50.0u:
  %.f50.0 = load ptr, ptr %.ptr.v
  %.w50.0 = icmp eq ptr %.f50.0, null
  br i1 %.w50.0, label %.trap, label %.go50.0w
.go50.0w:
  %.w50.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n50.0, i64 4)
  %.o50.0y = extractvalue {i64, i1} %.w50.0y, 1
  br i1 %.o50.0y, label %.trap, label %.go50.0y
.go50.0y:
  %.y50.0 = extractvalue {i64, i1} %.w50.0y, 0
  %.g50.0 = mul i64 %.h50.0, 4
  %.d50.0 = call ptr @wyve_pool_stretch(ptr %.f50.0, i64 %.g50.0, i64 %.y50.0, i1 true)
  store ptr %.d50.0, ptr %.ptr.v
  store i64 %.n50.0, ptr %.len.v
  br label %.L51
.L51:
  %.r51.0 = load i64, ptr %.s.i64.v.count
  %.r51.1 = load i32, ptr %.s.i32..new.int
  %.d51.2 = load ptr, ptr %.ptr.v
  %.z51.2 = load i64, ptr %.len.v
  %.o51.2 = icmp uge i64 %.r51.0, %.z51.2
  br i1 %.o51.2, label %.trap, label %.go51.2
.go51.2:
  %.p51.2 = getelementptr inbounds i32, ptr %.d51.2, i64 %.r51.0
  store i32 %.r51.1, ptr %.p51.2, align 4
  br label %.L47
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
  br label %.L47
.L47:
  %.r47.0 = load i64, ptr %.s.i64.v.count
  %.r47.1 = add i64 %.r47.0, 1
  store i64 %.r47.1, ptr %.s.i64.v.count
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.i64..at.i
  %.r52.1 = add i64 %.r52.0, 1
  store i64 %.r52.1, ptr %.s.i64..at.i
  br label %.L11, !llvm.loop !18
.L43:
  %.r43.0 = load i64, ptr %.s.i64.v.count
  %.r43.1 = icmp ugt i64 %.r43.0, 0
  store i1 %.r43.1, ptr %.s.i1..c0.if
  br label %.L53
.L53:
  %.r53.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r53.0, label %.L55, label %.L56
.L55:
  %.r55.0 = load i64, ptr %.s.i64.v.count
  %.r55.1 = sub i64 %.r55.0, 1
  %.r55.2 = load i64, ptr %.s.i64.v.count
  %.r55.3 = sub i64 %.r55.2, 1
  %.r55.4 = load i64, ptr %.s.i64.v.count
  %.o55.5 = icmp ult i64 %.r55.4, 1
  br i1 %.o55.5, label %.trap, label %.go55.5
.go55.5:
  %.r55.5 = sub nuw i64 %.r55.4, 1
  %.o55.6 = icmp uge i64 %.r55.5, %.r55.2
  br i1 %.o55.6, label %.trap, label %.go55.6
.go55.6:
  %.r55.6 = sub nuw i64 %.r55.3, %.r55.5
  %.o55.7 = icmp uge i64 %.r55.6, %.r55.0
  br i1 %.o55.7, label %.trap, label %.go55.7
.go55.7:
  %.r55.7 = sub nuw i64 %.r55.1, %.r55.6
  %.d55.8 = load ptr, ptr %.ptr.v
  %.z55.8 = load i64, ptr %.len.v
  %.o55.8 = icmp uge i64 %.r55.7, %.z55.8
  br i1 %.o55.8, label %.trap, label %.go55.8
.go55.8:
  %.p55.8 = getelementptr inbounds i32, ptr %.d55.8, i64 %.r55.7
  %.r55.8 = load i32, ptr %.p55.8, align 4
  %.r55.9 = sext i32 %.r55.8 to i64
  store i64 %.r55.9, ptr %.s.long..c0
  br label %.L54
.L56:
  store i64 0, ptr %.s.long..c0
  br label %.L54
.L54:
  %.r54.0 = load i64, ptr %.s.long..c0
  store i64 %.r54.0, ptr %.s.long..value
  br label %.L57
.L57:
  %.d57.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d57.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L58
.L58:
  %.r58.0 = load i64, ptr %.s.long..value
  ret i64 %.r58.0
.L59:
  %.d59.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d59.0)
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
  %.r6.3 = icmp ult i64 12, %.r6.2
  br i1 %.r6.3, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.n
  %.r8.1 = load i64, ptr %.s.i64.i
  %.r8.2 = sub i64 %.r8.0, %.r8.1
  %.r8.3 = icmp ult i64 32, %.r8.2
  br i1 %.r8.3, label %.L11, label %.L12
.L11:
  %.r11.0 = load i64, ptr %.s.i64.i
  %.r11.1 = load i64, ptr %.s.i64.n
  %.r11.2 = icmp ult i64 %.r11.0, %.r11.1
  br i1 %.r11.2, label %.L13, label %.L14
.L13:
  %.r13.0 = load i64, ptr %.s.i64.n
  %.r13.1 = icmp ule i64 %.r13.0, 67108864
  br i1 %.r13.1, label %.L15, label %.L16
.L15:
  %.r15.0 = load i64, ptr %.s.i64.i
  %.r15.1 = load i64, ptr %.s.i64.n
  %.r15.2 = icmp ult i64 %.r15.0, %.r15.1
  br i1 %.r15.2, label %.L17, label %.L10
.L17:
  %.r17.0 = load i64, ptr %.s.i64.v.count
  %.d17.1 = load ptr, ptr %.ptr.v
  %.z17.1 = load i64, ptr %.len.v
  %.r17.1 = add i64 %.z17.1, 0
  %.r17.2 = icmp ult i64 %.r17.0, %.r17.1
  br i1 %.r17.2, label %.L19, label %.L20
.L19:
  %.r19.0 = load i64, ptr %.s.i64.n
  %.r19.1 = load i64, ptr %.s.i64.i
  %.r19.2 = sub i64 %.r19.0, %.r19.1
  %.d19.3 = load ptr, ptr %.ptr.v
  %.z19.3 = load i64, ptr %.len.v
  %.r19.3 = add i64 %.z19.3, 0
  %.r19.4 = load i64, ptr %.s.i64.v.count
  %.r19.5 = sub i64 %.r19.3, %.r19.4
  %.r19.6 = call i64 @llvm.umin.i64(i64 %.r19.2, i64 %.r19.5)
  store i64 %.r19.6, ptr %.s.i64..fill.turns
  br label %.L21
.L21:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L22
.L22:
  %.r22.0 = load i64, ptr %.s.i64..fill.turn
  %.r22.1 = load i64, ptr %.s.i64..fill.turns
  %.r22.2 = icmp ult i64 %.r22.0, %.r22.1
  br i1 %.r22.2, label %.L23, label %.L18
.L23:
  %.r23.0 = load i64, ptr %.s.i64.i
  %.r23.1 = select i1 true, i64 %.r23.0, i64 %.r23.0
  %.z23.2 = icmp eq i64 60, 0
  br i1 %.z23.2, label %.trap, label %.go23.2
.go23.2:
  %.r23.2 = call i64 @wyve_near_urem_short(i64 %.r23.1, i64 60)
  store i64 %.r23.2, ptr %.s.i64..new.Wyve$UInteger
  br label %.L24
.L24:
  %.r24.0 = load i64, ptr %.s.i64.v.count
  %.r24.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d24.2 = load ptr, ptr %.ptr.v
  %.z24.2 = load i64, ptr %.len.v
  %.p24.2 = getelementptr inbounds i64, ptr %.d24.2, i64 %.r24.0
  store i64 %.r24.1, ptr %.p24.2, align 8
  br label %.L25
.L25:
  %.r25.0 = load i64, ptr %.s.i64.v.count
  %.r25.1 = add i64 %.r25.0, 1
  store i64 %.r25.1, ptr %.s.i64.v.count
  br label %.L26
.L26:
  %.r26.0 = load i64, ptr %.s.i64.i
  %.r26.1 = add i64 %.r26.0, 1
  store i64 %.r26.1, ptr %.s.i64.i
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64..fill.turn
  %.r27.1 = add i64 %.r27.0, 1
  store i64 %.r27.1, ptr %.s.i64..fill.turn
  br label %.L22, !llvm.loop !27
.L20:
  br label %.L18
.L18:
  %.r18.0 = load i64, ptr %.s.i64.i
  %.r18.1 = load i64, ptr %.s.i64.n
  %.r18.2 = icmp ult i64 %.r18.0, %.r18.1
  br i1 %.r18.2, label %.L28, label %.L29
.L28:
  %.r28.0 = load i64, ptr %.s.i64.i
  %.z28.1 = icmp eq i64 60, 0
  br i1 %.z28.1, label %.trap, label %.go28.1
.go28.1:
  %.r28.1 = urem i64 %.r28.0, 60
  store i64 %.r28.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L30
.L30:
  %.a30.0 = load i64, ptr %.s.i64.v.count
  %.b30.0 = load i64, ptr %.s.i64.i
  %.c30.0 = icmp ule i64 %.a30.0, %.b30.0
  call void @llvm.assume(i1 %.c30.0)
  br label %.L31
.L31:
  %.r31.0 = load i64, ptr %.s.i64.v.count
  %.d31.1 = load ptr, ptr %.ptr.v
  %.z31.1 = load i64, ptr %.len.v
  %.r31.1 = add i64 %.z31.1, 0
  %.r31.2 = icmp uge i64 %.r31.0, %.r31.1
  br i1 %.r31.2, label %.L33, label %.L34
.L33:
  %.d33.0 = load ptr, ptr %.ptr.v
  %.z33.0 = load i64, ptr %.len.v
  %.r33.0 = add i64 %.z33.0, 0
  %.w33.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r33.0, i64 2)
  %.o33.1 = extractvalue {i64, i1} %.w33.1, 1
  br i1 %.o33.1, label %.trap, label %.go33.1
.go33.1:
  %.r33.1 = extractvalue {i64, i1} %.w33.1, 0
  %.w33.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r33.1, i64 8)
  %.o33.2 = extractvalue {i64, i1} %.w33.2, 1
  br i1 %.o33.2, label %.trap, label %.go33.2
.go33.2:
  %.r33.2 = extractvalue {i64, i1} %.w33.2, 0
  store i64 %.r33.2, ptr %.s.i64.v.length
  br label %.L35
.L35:
  %.n35.0 = load i64, ptr %.s.i64.v.length
  %.o35.0 = icmp uge i64 %.n35.0, 4611686018427387904
  br i1 %.o35.0, label %.trap, label %.go35.0
.go35.0:
  %.h35.0 = load i64, ptr %.len.v
  %.u35.0 = icmp ugt i64 %.h35.0, %.n35.0
  br i1 %.u35.0, label %.trap, label %.go35.0u
.go35.0u:
  %.f35.0 = load ptr, ptr %.ptr.v
  %.w35.0 = icmp eq ptr %.f35.0, null
  br i1 %.w35.0, label %.trap, label %.go35.0w
.go35.0w:
  %.w35.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n35.0, i64 8)
  %.o35.0y = extractvalue {i64, i1} %.w35.0y, 1
  br i1 %.o35.0y, label %.trap, label %.go35.0y
.go35.0y:
  %.y35.0 = extractvalue {i64, i1} %.w35.0y, 0
  %.g35.0 = mul i64 %.h35.0, 8
  %.d35.0 = call ptr @wyve_pool_stretch(ptr %.f35.0, i64 %.g35.0, i64 %.y35.0, i1 true)
  store ptr %.d35.0, ptr %.ptr.v
  store i64 %.n35.0, ptr %.len.v
  br label %.L36
.L36:
  %.r36.0 = load i64, ptr %.s.i64.v.count
  %.r36.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d36.2 = load ptr, ptr %.ptr.v
  %.z36.2 = load i64, ptr %.len.v
  %.o36.2 = icmp uge i64 %.r36.0, %.z36.2
  br i1 %.o36.2, label %.trap, label %.go36.2
.go36.2:
  %.p36.2 = getelementptr inbounds i64, ptr %.d36.2, i64 %.r36.0
  store i64 %.r36.1, ptr %.p36.2, align 8
  br label %.L32
.L34:
  %.r34.0 = load i64, ptr %.s.i64.v.count
  %.r34.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d34.2 = load ptr, ptr %.ptr.v
  %.z34.2 = load i64, ptr %.len.v
  %.o34.2 = icmp uge i64 %.r34.0, %.z34.2
  br i1 %.o34.2, label %.trap, label %.go34.2
.go34.2:
  %.p34.2 = getelementptr inbounds i64, ptr %.d34.2, i64 %.r34.0
  store i64 %.r34.1, ptr %.p34.2, align 8
  br label %.L32
.L32:
  %.r32.0 = load i64, ptr %.s.i64.v.count
  %.r32.1 = add i64 %.r32.0, 1
  store i64 %.r32.1, ptr %.s.i64.v.count
  br label %.L37
.L37:
  %.r37.0 = load i64, ptr %.s.i64.i
  %.r37.1 = add i64 %.r37.0, 1
  store i64 %.r37.1, ptr %.s.i64.i
  br label %.L15, !llvm.loop !28
.L29:
  br label %.L15, !llvm.loop !29
.L16:
  br label %.L10
.L14:
  br label %.L10
.L12:
  br label %.L10
.L10:
  %.r10.0 = load i64, ptr %.s.i64.i
  %.r10.1 = load i64, ptr %.s.i64.n
  %.r10.2 = icmp ult i64 %.r10.0, %.r10.1
  br i1 %.r10.2, label %.L38, label %.L39
.L38:
  %.r38.0 = load i64, ptr %.s.i64.n
  %.r38.1 = icmp ule i64 %.r38.0, 72057594037927936
  br i1 %.r38.1, label %.L40, label %.L41
.L40:
  %.r40.0 = load i64, ptr %.s.i64.i
  %.r40.1 = load i64, ptr %.s.i64.n
  %.r40.2 = icmp ult i64 %.r40.0, %.r40.1
  br i1 %.r40.2, label %.L42, label %.L7
.L42:
  %.r42.0 = load i64, ptr %.s.i64.v.count
  %.d42.1 = load ptr, ptr %.ptr.v
  %.z42.1 = load i64, ptr %.len.v
  %.r42.1 = add i64 %.z42.1, 0
  %.r42.2 = icmp ult i64 %.r42.0, %.r42.1
  br i1 %.r42.2, label %.L44, label %.L45
.L44:
  %.r44.0 = load i64, ptr %.s.i64.n
  %.r44.1 = load i64, ptr %.s.i64.i
  %.r44.2 = sub i64 %.r44.0, %.r44.1
  %.d44.3 = load ptr, ptr %.ptr.v
  %.z44.3 = load i64, ptr %.len.v
  %.r44.3 = add i64 %.z44.3, 0
  %.r44.4 = load i64, ptr %.s.i64.v.count
  %.r44.5 = sub i64 %.r44.3, %.r44.4
  %.r44.6 = call i64 @llvm.umin.i64(i64 %.r44.2, i64 %.r44.5)
  store i64 %.r44.6, ptr %.s.i64..fill.turns
  br label %.L46
.L46:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L47
.L47:
  %.r47.0 = load i64, ptr %.s.i64..fill.turn
  %.r47.1 = load i64, ptr %.s.i64..fill.turns
  %.r47.2 = icmp ult i64 %.r47.0, %.r47.1
  br i1 %.r47.2, label %.L48, label %.L43
.L48:
  %.r48.0 = load i64, ptr %.s.i64.i
  %.z48.1 = icmp eq i64 60, 0
  br i1 %.z48.1, label %.trap, label %.go48.1
.go48.1:
  %.r48.1 = urem i64 %.r48.0, 60
  store i64 %.r48.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L49
.L49:
  %.r49.0 = load i64, ptr %.s.i64.v.count
  %.r49.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d49.2 = load ptr, ptr %.ptr.v
  %.z49.2 = load i64, ptr %.len.v
  %.p49.2 = getelementptr inbounds i64, ptr %.d49.2, i64 %.r49.0
  store i64 %.r49.1, ptr %.p49.2, align 8
  br label %.L50
.L50:
  %.r50.0 = load i64, ptr %.s.i64.v.count
  %.r50.1 = add i64 %.r50.0, 1
  store i64 %.r50.1, ptr %.s.i64.v.count
  br label %.L51
.L51:
  %.r51.0 = load i64, ptr %.s.i64.i
  %.r51.1 = add i64 %.r51.0, 1
  store i64 %.r51.1, ptr %.s.i64.i
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.i64..fill.turn
  %.r52.1 = add i64 %.r52.0, 1
  store i64 %.r52.1, ptr %.s.i64..fill.turn
  br label %.L47, !llvm.loop !30
.L45:
  br label %.L43
.L43:
  %.r43.0 = load i64, ptr %.s.i64.i
  %.r43.1 = load i64, ptr %.s.i64.n
  %.r43.2 = icmp ult i64 %.r43.0, %.r43.1
  br i1 %.r43.2, label %.L53, label %.L54
.L53:
  %.r53.0 = load i64, ptr %.s.i64.i
  %.z53.1 = icmp eq i64 60, 0
  br i1 %.z53.1, label %.trap, label %.go53.1
.go53.1:
  %.r53.1 = urem i64 %.r53.0, 60
  store i64 %.r53.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L55
.L55:
  %.a55.0 = load i64, ptr %.s.i64.v.count
  %.b55.0 = load i64, ptr %.s.i64.i
  %.c55.0 = icmp ule i64 %.a55.0, %.b55.0
  call void @llvm.assume(i1 %.c55.0)
  br label %.L56
.L56:
  %.r56.0 = load i64, ptr %.s.i64.v.count
  %.d56.1 = load ptr, ptr %.ptr.v
  %.z56.1 = load i64, ptr %.len.v
  %.r56.1 = add i64 %.z56.1, 0
  %.r56.2 = icmp uge i64 %.r56.0, %.r56.1
  br i1 %.r56.2, label %.L58, label %.L59
.L58:
  %.d58.0 = load ptr, ptr %.ptr.v
  %.z58.0 = load i64, ptr %.len.v
  %.r58.0 = add i64 %.z58.0, 0
  %.w58.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r58.0, i64 2)
  %.o58.1 = extractvalue {i64, i1} %.w58.1, 1
  br i1 %.o58.1, label %.trap, label %.go58.1
.go58.1:
  %.r58.1 = extractvalue {i64, i1} %.w58.1, 0
  %.w58.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r58.1, i64 8)
  %.o58.2 = extractvalue {i64, i1} %.w58.2, 1
  br i1 %.o58.2, label %.trap, label %.go58.2
.go58.2:
  %.r58.2 = extractvalue {i64, i1} %.w58.2, 0
  store i64 %.r58.2, ptr %.s.i64.v.length
  br label %.L60
.L60:
  %.n60.0 = load i64, ptr %.s.i64.v.length
  %.o60.0 = icmp uge i64 %.n60.0, 4611686018427387904
  br i1 %.o60.0, label %.trap, label %.go60.0
.go60.0:
  %.h60.0 = load i64, ptr %.len.v
  %.u60.0 = icmp ugt i64 %.h60.0, %.n60.0
  br i1 %.u60.0, label %.trap, label %.go60.0u
.go60.0u:
  %.f60.0 = load ptr, ptr %.ptr.v
  %.w60.0 = icmp eq ptr %.f60.0, null
  br i1 %.w60.0, label %.trap, label %.go60.0w
.go60.0w:
  %.w60.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n60.0, i64 8)
  %.o60.0y = extractvalue {i64, i1} %.w60.0y, 1
  br i1 %.o60.0y, label %.trap, label %.go60.0y
.go60.0y:
  %.y60.0 = extractvalue {i64, i1} %.w60.0y, 0
  %.g60.0 = mul i64 %.h60.0, 8
  %.d60.0 = call ptr @wyve_pool_stretch(ptr %.f60.0, i64 %.g60.0, i64 %.y60.0, i1 true)
  store ptr %.d60.0, ptr %.ptr.v
  store i64 %.n60.0, ptr %.len.v
  br label %.L61
.L61:
  %.r61.0 = load i64, ptr %.s.i64.v.count
  %.r61.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d61.2 = load ptr, ptr %.ptr.v
  %.z61.2 = load i64, ptr %.len.v
  %.o61.2 = icmp uge i64 %.r61.0, %.z61.2
  br i1 %.o61.2, label %.trap, label %.go61.2
.go61.2:
  %.p61.2 = getelementptr inbounds i64, ptr %.d61.2, i64 %.r61.0
  store i64 %.r61.1, ptr %.p61.2, align 8
  br label %.L57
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
  br label %.L57
.L57:
  %.r57.0 = load i64, ptr %.s.i64.v.count
  %.r57.1 = add i64 %.r57.0, 1
  store i64 %.r57.1, ptr %.s.i64.v.count
  br label %.L62
.L62:
  %.r62.0 = load i64, ptr %.s.i64.i
  %.r62.1 = add i64 %.r62.0, 1
  store i64 %.r62.1, ptr %.s.i64.i
  br label %.L40, !llvm.loop !31
.L54:
  br label %.L40, !llvm.loop !32
.L41:
  br label %.L7
.L39:
  br label %.L7
.L9:
  br label %.L7
.L7:
  %.r7.0 = load i64, ptr %.s.i64.i
  %.r7.1 = load i64, ptr %.s.i64.n
  %.r7.2 = icmp ult i64 %.r7.0, %.r7.1
  br i1 %.r7.2, label %.L64, label %.L63
.L64:
  %.r64.0 = load i64, ptr %.s.i64.i
  %.z64.1 = icmp eq i64 60, 0
  br i1 %.z64.1, label %.trap, label %.go64.1
.go64.1:
  %.r64.1 = urem i64 %.r64.0, 60
  store i64 %.r64.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L65
.L65:
  %.a65.0 = load i64, ptr %.s.i64.v.count
  %.b65.0 = load i64, ptr %.s.i64.i
  %.c65.0 = icmp ule i64 %.a65.0, %.b65.0
  call void @llvm.assume(i1 %.c65.0)
  br label %.L66
.L66:
  %.r66.0 = load i64, ptr %.s.i64.v.count
  %.d66.1 = load ptr, ptr %.ptr.v
  %.z66.1 = load i64, ptr %.len.v
  %.r66.1 = add i64 %.z66.1, 0
  %.r66.2 = icmp uge i64 %.r66.0, %.r66.1
  br i1 %.r66.2, label %.L68, label %.L69
.L68:
  %.d68.0 = load ptr, ptr %.ptr.v
  %.z68.0 = load i64, ptr %.len.v
  %.r68.0 = add i64 %.z68.0, 0
  %.w68.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r68.0, i64 2)
  %.o68.1 = extractvalue {i64, i1} %.w68.1, 1
  br i1 %.o68.1, label %.trap, label %.go68.1
.go68.1:
  %.r68.1 = extractvalue {i64, i1} %.w68.1, 0
  %.w68.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r68.1, i64 8)
  %.o68.2 = extractvalue {i64, i1} %.w68.2, 1
  br i1 %.o68.2, label %.trap, label %.go68.2
.go68.2:
  %.r68.2 = extractvalue {i64, i1} %.w68.2, 0
  store i64 %.r68.2, ptr %.s.i64.v.length
  br label %.L70
.L70:
  %.n70.0 = load i64, ptr %.s.i64.v.length
  %.o70.0 = icmp uge i64 %.n70.0, 4611686018427387904
  br i1 %.o70.0, label %.trap, label %.go70.0
.go70.0:
  %.h70.0 = load i64, ptr %.len.v
  %.u70.0 = icmp ugt i64 %.h70.0, %.n70.0
  br i1 %.u70.0, label %.trap, label %.go70.0u
.go70.0u:
  %.f70.0 = load ptr, ptr %.ptr.v
  %.w70.0 = icmp eq ptr %.f70.0, null
  br i1 %.w70.0, label %.trap, label %.go70.0w
.go70.0w:
  %.w70.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n70.0, i64 8)
  %.o70.0y = extractvalue {i64, i1} %.w70.0y, 1
  br i1 %.o70.0y, label %.trap, label %.go70.0y
.go70.0y:
  %.y70.0 = extractvalue {i64, i1} %.w70.0y, 0
  %.g70.0 = mul i64 %.h70.0, 8
  %.d70.0 = call ptr @wyve_pool_stretch(ptr %.f70.0, i64 %.g70.0, i64 %.y70.0, i1 true)
  store ptr %.d70.0, ptr %.ptr.v
  store i64 %.n70.0, ptr %.len.v
  br label %.L71
.L71:
  %.r71.0 = load i64, ptr %.s.i64.v.count
  %.r71.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d71.2 = load ptr, ptr %.ptr.v
  %.z71.2 = load i64, ptr %.len.v
  %.o71.2 = icmp uge i64 %.r71.0, %.z71.2
  br i1 %.o71.2, label %.trap, label %.go71.2
.go71.2:
  %.p71.2 = getelementptr inbounds i64, ptr %.d71.2, i64 %.r71.0
  store i64 %.r71.1, ptr %.p71.2, align 8
  br label %.L67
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
  br label %.L67
.L67:
  %.r67.0 = load i64, ptr %.s.i64.v.count
  %.r67.1 = add i64 %.r67.0, 1
  store i64 %.r67.1, ptr %.s.i64.v.count
  br label %.L72
.L72:
  %.r72.0 = load i64, ptr %.s.i64.i
  %.r72.1 = add i64 %.r72.0, 1
  store i64 %.r72.1, ptr %.s.i64.i
  br label %.L7, !llvm.loop !33
.L63:
  %.r63.0 = load i64, ptr %.s.i64.v.count
  %.r63.1 = icmp ugt i64 %.r63.0, 0
  store i1 %.r63.1, ptr %.s.i1..c0.if
  br label %.L73
.L73:
  %.r73.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r73.0, label %.L75, label %.L76
.L75:
  %.r75.0 = load i64, ptr %.s.i64.v.count
  %.r75.1 = sub i64 %.r75.0, 1
  %.r75.2 = load i64, ptr %.s.i64.v.count
  %.r75.3 = sub i64 %.r75.2, 1
  %.r75.4 = load i64, ptr %.s.i64.v.count
  %.o75.5 = icmp ult i64 %.r75.4, 1
  br i1 %.o75.5, label %.trap, label %.go75.5
.go75.5:
  %.r75.5 = sub nuw i64 %.r75.4, 1
  %.o75.6 = icmp uge i64 %.r75.5, %.r75.2
  br i1 %.o75.6, label %.trap, label %.go75.6
.go75.6:
  %.r75.6 = sub nuw i64 %.r75.3, %.r75.5
  %.o75.7 = icmp uge i64 %.r75.6, %.r75.0
  br i1 %.o75.7, label %.trap, label %.go75.7
.go75.7:
  %.r75.7 = sub nuw i64 %.r75.1, %.r75.6
  %.d75.8 = load ptr, ptr %.ptr.v
  %.z75.8 = load i64, ptr %.len.v
  %.o75.8 = icmp uge i64 %.r75.7, %.z75.8
  br i1 %.o75.8, label %.trap, label %.go75.8
.go75.8:
  %.p75.8 = getelementptr inbounds i64, ptr %.d75.8, i64 %.r75.7
  %.r75.8 = load i64, ptr %.p75.8, align 8
  %.o75.9 = icmp slt i64 %.r75.8, 0
  br i1 %.o75.9, label %.trap, label %.go75.9
.go75.9:
  %.r75.9 = add i64 %.r75.8, 0
  store i64 %.r75.9, ptr %.s.long..c0
  br label %.L74
.L76:
  store i64 0, ptr %.s.long..c0
  br label %.L74
.L74:
  %.r74.0 = load i64, ptr %.s.long..c0
  store i64 %.r74.0, ptr %.s.long..value
  br label %.L77
.L77:
  %.d77.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d77.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L78
.L78:
  %.r78.0 = load i64, ptr %.s.long..value
  ret i64 %.r78.0
.L79:
  %.d79.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d79.0)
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
  %.r6.3 = icmp ult i64 12, %.r6.2
  br i1 %.r6.3, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.n
  %.r8.1 = load i64, ptr %.s.i64.i
  %.r8.2 = sub i64 %.r8.0, %.r8.1
  %.r8.3 = icmp ult i64 32, %.r8.2
  br i1 %.r8.3, label %.L11, label %.L12
.L11:
  %.r11.0 = load i64, ptr %.s.i64.i
  %.r11.1 = load i64, ptr %.s.i64.n
  %.r11.2 = icmp ult i64 %.r11.0, %.r11.1
  br i1 %.r11.2, label %.L13, label %.L14
.L13:
  %.r13.0 = load i64, ptr %.s.i64.n
  %.r13.1 = icmp ule i64 %.r13.0, 67108864
  br i1 %.r13.1, label %.L15, label %.L16
.L15:
  %.r15.0 = load i64, ptr %.s.i64.i
  %.r15.1 = load i64, ptr %.s.i64.n
  %.r15.2 = icmp ult i64 %.r15.0, %.r15.1
  br i1 %.r15.2, label %.L17, label %.L10
.L17:
  %.r17.0 = load i64, ptr %.s.i64.v.count
  %.d17.1 = load ptr, ptr %.ptr.v
  %.z17.1 = load i64, ptr %.len.v
  %.r17.1 = add i64 %.z17.1, 0
  %.r17.2 = icmp ult i64 %.r17.0, %.r17.1
  br i1 %.r17.2, label %.L19, label %.L20
.L19:
  %.r19.0 = load i64, ptr %.s.i64.n
  %.r19.1 = load i64, ptr %.s.i64.i
  %.r19.2 = sub i64 %.r19.0, %.r19.1
  %.d19.3 = load ptr, ptr %.ptr.v
  %.z19.3 = load i64, ptr %.len.v
  %.r19.3 = add i64 %.z19.3, 0
  %.r19.4 = load i64, ptr %.s.i64.v.count
  %.r19.5 = sub i64 %.r19.3, %.r19.4
  %.r19.6 = call i64 @llvm.umin.i64(i64 %.r19.2, i64 %.r19.5)
  store i64 %.r19.6, ptr %.s.i64..fill.turns
  br label %.L21
.L21:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L22
.L22:
  %.r22.0 = load i64, ptr %.s.i64..fill.turn
  %.r22.1 = load i64, ptr %.s.i64..fill.turns
  %.r22.2 = icmp ult i64 %.r22.0, %.r22.1
  br i1 %.r22.2, label %.L23, label %.L18
.L23:
  %.r23.0 = load i64, ptr %.s.i64.i
  %.r23.1 = select i1 true, i64 %.r23.0, i64 %.r23.0
  %.z23.2 = icmp eq i64 60, 0
  br i1 %.z23.2, label %.trap, label %.go23.2
.go23.2:
  %.r23.2 = call i64 @wyve_near_urem(i64 %.r23.1, i64 60)
  store i64 %.r23.2, ptr %.s.i64..new.Wyve$UInteger
  br label %.L24
.L24:
  %.r24.0 = load i64, ptr %.s.i64.v.count
  %.r24.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d24.2 = load ptr, ptr %.ptr.v
  %.z24.2 = load i64, ptr %.len.v
  %.p24.2 = getelementptr inbounds i64, ptr %.d24.2, i64 %.r24.0
  store i64 %.r24.1, ptr %.p24.2, align 8
  br label %.L25
.L25:
  %.r25.0 = load i64, ptr %.s.i64.v.count
  %.r25.1 = add i64 %.r25.0, 1
  store i64 %.r25.1, ptr %.s.i64.v.count
  br label %.L26
.L26:
  %.r26.0 = load i64, ptr %.s.i64.i
  %.r26.1 = add i64 %.r26.0, 1
  store i64 %.r26.1, ptr %.s.i64.i
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64..fill.turn
  %.r27.1 = add i64 %.r27.0, 1
  store i64 %.r27.1, ptr %.s.i64..fill.turn
  br label %.L22, !llvm.loop !27
.L20:
  br label %.L18
.L18:
  %.r18.0 = load i64, ptr %.s.i64.i
  %.r18.1 = load i64, ptr %.s.i64.n
  %.r18.2 = icmp ult i64 %.r18.0, %.r18.1
  br i1 %.r18.2, label %.L28, label %.L29
.L28:
  %.r28.0 = load i64, ptr %.s.i64.i
  %.z28.1 = icmp eq i64 60, 0
  br i1 %.z28.1, label %.trap, label %.go28.1
.go28.1:
  %.r28.1 = urem i64 %.r28.0, 60
  store i64 %.r28.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L30
.L30:
  %.a30.0 = load i64, ptr %.s.i64.v.count
  %.b30.0 = load i64, ptr %.s.i64.i
  %.c30.0 = icmp ule i64 %.a30.0, %.b30.0
  call void @llvm.assume(i1 %.c30.0)
  br label %.L31
.L31:
  %.r31.0 = load i64, ptr %.s.i64.v.count
  %.d31.1 = load ptr, ptr %.ptr.v
  %.z31.1 = load i64, ptr %.len.v
  %.r31.1 = add i64 %.z31.1, 0
  %.r31.2 = icmp uge i64 %.r31.0, %.r31.1
  br i1 %.r31.2, label %.L33, label %.L34
.L33:
  %.d33.0 = load ptr, ptr %.ptr.v
  %.z33.0 = load i64, ptr %.len.v
  %.r33.0 = add i64 %.z33.0, 0
  %.w33.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r33.0, i64 2)
  %.o33.1 = extractvalue {i64, i1} %.w33.1, 1
  br i1 %.o33.1, label %.trap, label %.go33.1
.go33.1:
  %.r33.1 = extractvalue {i64, i1} %.w33.1, 0
  %.w33.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r33.1, i64 8)
  %.o33.2 = extractvalue {i64, i1} %.w33.2, 1
  br i1 %.o33.2, label %.trap, label %.go33.2
.go33.2:
  %.r33.2 = extractvalue {i64, i1} %.w33.2, 0
  store i64 %.r33.2, ptr %.s.i64.v.length
  br label %.L35
.L35:
  %.n35.0 = load i64, ptr %.s.i64.v.length
  %.o35.0 = icmp uge i64 %.n35.0, 4611686018427387904
  br i1 %.o35.0, label %.trap, label %.go35.0
.go35.0:
  %.h35.0 = load i64, ptr %.len.v
  %.u35.0 = icmp ugt i64 %.h35.0, %.n35.0
  br i1 %.u35.0, label %.trap, label %.go35.0u
.go35.0u:
  %.f35.0 = load ptr, ptr %.ptr.v
  %.w35.0 = icmp eq ptr %.f35.0, null
  br i1 %.w35.0, label %.trap, label %.go35.0w
.go35.0w:
  %.w35.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n35.0, i64 8)
  %.o35.0y = extractvalue {i64, i1} %.w35.0y, 1
  br i1 %.o35.0y, label %.trap, label %.go35.0y
.go35.0y:
  %.y35.0 = extractvalue {i64, i1} %.w35.0y, 0
  %.g35.0 = mul i64 %.h35.0, 8
  %.d35.0 = call ptr @wyve_pool_stretch(ptr %.f35.0, i64 %.g35.0, i64 %.y35.0, i1 true)
  store ptr %.d35.0, ptr %.ptr.v
  store i64 %.n35.0, ptr %.len.v
  br label %.L36
.L36:
  %.r36.0 = load i64, ptr %.s.i64.v.count
  %.r36.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d36.2 = load ptr, ptr %.ptr.v
  %.z36.2 = load i64, ptr %.len.v
  %.o36.2 = icmp uge i64 %.r36.0, %.z36.2
  br i1 %.o36.2, label %.trap, label %.go36.2
.go36.2:
  %.p36.2 = getelementptr inbounds i64, ptr %.d36.2, i64 %.r36.0
  store i64 %.r36.1, ptr %.p36.2, align 8
  br label %.L32
.L34:
  %.r34.0 = load i64, ptr %.s.i64.v.count
  %.r34.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d34.2 = load ptr, ptr %.ptr.v
  %.z34.2 = load i64, ptr %.len.v
  %.o34.2 = icmp uge i64 %.r34.0, %.z34.2
  br i1 %.o34.2, label %.trap, label %.go34.2
.go34.2:
  %.p34.2 = getelementptr inbounds i64, ptr %.d34.2, i64 %.r34.0
  store i64 %.r34.1, ptr %.p34.2, align 8
  br label %.L32
.L32:
  %.r32.0 = load i64, ptr %.s.i64.v.count
  %.r32.1 = add i64 %.r32.0, 1
  store i64 %.r32.1, ptr %.s.i64.v.count
  br label %.L37
.L37:
  %.r37.0 = load i64, ptr %.s.i64.i
  %.r37.1 = add i64 %.r37.0, 1
  store i64 %.r37.1, ptr %.s.i64.i
  br label %.L15, !llvm.loop !28
.L29:
  br label %.L15, !llvm.loop !29
.L16:
  br label %.L10
.L14:
  br label %.L10
.L12:
  br label %.L10
.L10:
  %.r10.0 = load i64, ptr %.s.i64.i
  %.r10.1 = load i64, ptr %.s.i64.n
  %.r10.2 = icmp ult i64 %.r10.0, %.r10.1
  br i1 %.r10.2, label %.L38, label %.L39
.L38:
  %.r38.0 = load i64, ptr %.s.i64.n
  %.r38.1 = icmp ule i64 %.r38.0, 72057594037927936
  br i1 %.r38.1, label %.L40, label %.L41
.L40:
  %.r40.0 = load i64, ptr %.s.i64.i
  %.r40.1 = load i64, ptr %.s.i64.n
  %.r40.2 = icmp ult i64 %.r40.0, %.r40.1
  br i1 %.r40.2, label %.L42, label %.L7
.L42:
  %.r42.0 = load i64, ptr %.s.i64.v.count
  %.d42.1 = load ptr, ptr %.ptr.v
  %.z42.1 = load i64, ptr %.len.v
  %.r42.1 = add i64 %.z42.1, 0
  %.r42.2 = icmp ult i64 %.r42.0, %.r42.1
  br i1 %.r42.2, label %.L44, label %.L45
.L44:
  %.r44.0 = load i64, ptr %.s.i64.n
  %.r44.1 = load i64, ptr %.s.i64.i
  %.r44.2 = sub i64 %.r44.0, %.r44.1
  %.d44.3 = load ptr, ptr %.ptr.v
  %.z44.3 = load i64, ptr %.len.v
  %.r44.3 = add i64 %.z44.3, 0
  %.r44.4 = load i64, ptr %.s.i64.v.count
  %.r44.5 = sub i64 %.r44.3, %.r44.4
  %.r44.6 = call i64 @llvm.umin.i64(i64 %.r44.2, i64 %.r44.5)
  store i64 %.r44.6, ptr %.s.i64..fill.turns
  br label %.L46
.L46:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L47
.L47:
  %.r47.0 = load i64, ptr %.s.i64..fill.turn
  %.r47.1 = load i64, ptr %.s.i64..fill.turns
  %.r47.2 = icmp ult i64 %.r47.0, %.r47.1
  br i1 %.r47.2, label %.L48, label %.L43
.L48:
  %.r48.0 = load i64, ptr %.s.i64.i
  %.z48.1 = icmp eq i64 60, 0
  br i1 %.z48.1, label %.trap, label %.go48.1
.go48.1:
  %.r48.1 = urem i64 %.r48.0, 60
  store i64 %.r48.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L49
.L49:
  %.r49.0 = load i64, ptr %.s.i64.v.count
  %.r49.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d49.2 = load ptr, ptr %.ptr.v
  %.z49.2 = load i64, ptr %.len.v
  %.p49.2 = getelementptr inbounds i64, ptr %.d49.2, i64 %.r49.0
  store i64 %.r49.1, ptr %.p49.2, align 8
  br label %.L50
.L50:
  %.r50.0 = load i64, ptr %.s.i64.v.count
  %.r50.1 = add i64 %.r50.0, 1
  store i64 %.r50.1, ptr %.s.i64.v.count
  br label %.L51
.L51:
  %.r51.0 = load i64, ptr %.s.i64.i
  %.r51.1 = add i64 %.r51.0, 1
  store i64 %.r51.1, ptr %.s.i64.i
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.i64..fill.turn
  %.r52.1 = add i64 %.r52.0, 1
  store i64 %.r52.1, ptr %.s.i64..fill.turn
  br label %.L47, !llvm.loop !30
.L45:
  br label %.L43
.L43:
  %.r43.0 = load i64, ptr %.s.i64.i
  %.r43.1 = load i64, ptr %.s.i64.n
  %.r43.2 = icmp ult i64 %.r43.0, %.r43.1
  br i1 %.r43.2, label %.L53, label %.L54
.L53:
  %.r53.0 = load i64, ptr %.s.i64.i
  %.z53.1 = icmp eq i64 60, 0
  br i1 %.z53.1, label %.trap, label %.go53.1
.go53.1:
  %.r53.1 = urem i64 %.r53.0, 60
  store i64 %.r53.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L55
.L55:
  %.a55.0 = load i64, ptr %.s.i64.v.count
  %.b55.0 = load i64, ptr %.s.i64.i
  %.c55.0 = icmp ule i64 %.a55.0, %.b55.0
  call void @llvm.assume(i1 %.c55.0)
  br label %.L56
.L56:
  %.r56.0 = load i64, ptr %.s.i64.v.count
  %.d56.1 = load ptr, ptr %.ptr.v
  %.z56.1 = load i64, ptr %.len.v
  %.r56.1 = add i64 %.z56.1, 0
  %.r56.2 = icmp uge i64 %.r56.0, %.r56.1
  br i1 %.r56.2, label %.L58, label %.L59
.L58:
  %.d58.0 = load ptr, ptr %.ptr.v
  %.z58.0 = load i64, ptr %.len.v
  %.r58.0 = add i64 %.z58.0, 0
  %.w58.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r58.0, i64 2)
  %.o58.1 = extractvalue {i64, i1} %.w58.1, 1
  br i1 %.o58.1, label %.trap, label %.go58.1
.go58.1:
  %.r58.1 = extractvalue {i64, i1} %.w58.1, 0
  %.w58.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r58.1, i64 8)
  %.o58.2 = extractvalue {i64, i1} %.w58.2, 1
  br i1 %.o58.2, label %.trap, label %.go58.2
.go58.2:
  %.r58.2 = extractvalue {i64, i1} %.w58.2, 0
  store i64 %.r58.2, ptr %.s.i64.v.length
  br label %.L60
.L60:
  %.n60.0 = load i64, ptr %.s.i64.v.length
  %.o60.0 = icmp uge i64 %.n60.0, 4611686018427387904
  br i1 %.o60.0, label %.trap, label %.go60.0
.go60.0:
  %.h60.0 = load i64, ptr %.len.v
  %.u60.0 = icmp ugt i64 %.h60.0, %.n60.0
  br i1 %.u60.0, label %.trap, label %.go60.0u
.go60.0u:
  %.f60.0 = load ptr, ptr %.ptr.v
  %.w60.0 = icmp eq ptr %.f60.0, null
  br i1 %.w60.0, label %.trap, label %.go60.0w
.go60.0w:
  %.w60.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n60.0, i64 8)
  %.o60.0y = extractvalue {i64, i1} %.w60.0y, 1
  br i1 %.o60.0y, label %.trap, label %.go60.0y
.go60.0y:
  %.y60.0 = extractvalue {i64, i1} %.w60.0y, 0
  %.g60.0 = mul i64 %.h60.0, 8
  %.d60.0 = call ptr @wyve_pool_stretch(ptr %.f60.0, i64 %.g60.0, i64 %.y60.0, i1 true)
  store ptr %.d60.0, ptr %.ptr.v
  store i64 %.n60.0, ptr %.len.v
  br label %.L61
.L61:
  %.r61.0 = load i64, ptr %.s.i64.v.count
  %.r61.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d61.2 = load ptr, ptr %.ptr.v
  %.z61.2 = load i64, ptr %.len.v
  %.o61.2 = icmp uge i64 %.r61.0, %.z61.2
  br i1 %.o61.2, label %.trap, label %.go61.2
.go61.2:
  %.p61.2 = getelementptr inbounds i64, ptr %.d61.2, i64 %.r61.0
  store i64 %.r61.1, ptr %.p61.2, align 8
  br label %.L57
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
  br label %.L57
.L57:
  %.r57.0 = load i64, ptr %.s.i64.v.count
  %.r57.1 = add i64 %.r57.0, 1
  store i64 %.r57.1, ptr %.s.i64.v.count
  br label %.L62
.L62:
  %.r62.0 = load i64, ptr %.s.i64.i
  %.r62.1 = add i64 %.r62.0, 1
  store i64 %.r62.1, ptr %.s.i64.i
  br label %.L40, !llvm.loop !31
.L54:
  br label %.L40, !llvm.loop !32
.L41:
  br label %.L7
.L39:
  br label %.L7
.L9:
  br label %.L7
.L7:
  %.r7.0 = load i64, ptr %.s.i64.i
  %.r7.1 = load i64, ptr %.s.i64.n
  %.r7.2 = icmp ult i64 %.r7.0, %.r7.1
  br i1 %.r7.2, label %.L64, label %.L63
.L64:
  %.r64.0 = load i64, ptr %.s.i64.i
  %.z64.1 = icmp eq i64 60, 0
  br i1 %.z64.1, label %.trap, label %.go64.1
.go64.1:
  %.r64.1 = urem i64 %.r64.0, 60
  store i64 %.r64.1, ptr %.s.i64..new.Wyve$UInteger
  br label %.L65
.L65:
  %.a65.0 = load i64, ptr %.s.i64.v.count
  %.b65.0 = load i64, ptr %.s.i64.i
  %.c65.0 = icmp ule i64 %.a65.0, %.b65.0
  call void @llvm.assume(i1 %.c65.0)
  br label %.L66
.L66:
  %.r66.0 = load i64, ptr %.s.i64.v.count
  %.d66.1 = load ptr, ptr %.ptr.v
  %.z66.1 = load i64, ptr %.len.v
  %.r66.1 = add i64 %.z66.1, 0
  %.r66.2 = icmp uge i64 %.r66.0, %.r66.1
  br i1 %.r66.2, label %.L68, label %.L69
.L68:
  %.d68.0 = load ptr, ptr %.ptr.v
  %.z68.0 = load i64, ptr %.len.v
  %.r68.0 = add i64 %.z68.0, 0
  %.w68.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r68.0, i64 2)
  %.o68.1 = extractvalue {i64, i1} %.w68.1, 1
  br i1 %.o68.1, label %.trap, label %.go68.1
.go68.1:
  %.r68.1 = extractvalue {i64, i1} %.w68.1, 0
  %.w68.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r68.1, i64 8)
  %.o68.2 = extractvalue {i64, i1} %.w68.2, 1
  br i1 %.o68.2, label %.trap, label %.go68.2
.go68.2:
  %.r68.2 = extractvalue {i64, i1} %.w68.2, 0
  store i64 %.r68.2, ptr %.s.i64.v.length
  br label %.L70
.L70:
  %.n70.0 = load i64, ptr %.s.i64.v.length
  %.o70.0 = icmp uge i64 %.n70.0, 4611686018427387904
  br i1 %.o70.0, label %.trap, label %.go70.0
.go70.0:
  %.h70.0 = load i64, ptr %.len.v
  %.u70.0 = icmp ugt i64 %.h70.0, %.n70.0
  br i1 %.u70.0, label %.trap, label %.go70.0u
.go70.0u:
  %.f70.0 = load ptr, ptr %.ptr.v
  %.w70.0 = icmp eq ptr %.f70.0, null
  br i1 %.w70.0, label %.trap, label %.go70.0w
.go70.0w:
  %.w70.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n70.0, i64 8)
  %.o70.0y = extractvalue {i64, i1} %.w70.0y, 1
  br i1 %.o70.0y, label %.trap, label %.go70.0y
.go70.0y:
  %.y70.0 = extractvalue {i64, i1} %.w70.0y, 0
  %.g70.0 = mul i64 %.h70.0, 8
  %.d70.0 = call ptr @wyve_pool_stretch(ptr %.f70.0, i64 %.g70.0, i64 %.y70.0, i1 true)
  store ptr %.d70.0, ptr %.ptr.v
  store i64 %.n70.0, ptr %.len.v
  br label %.L71
.L71:
  %.r71.0 = load i64, ptr %.s.i64.v.count
  %.r71.1 = load i64, ptr %.s.i64..new.Wyve$UInteger
  %.d71.2 = load ptr, ptr %.ptr.v
  %.z71.2 = load i64, ptr %.len.v
  %.o71.2 = icmp uge i64 %.r71.0, %.z71.2
  br i1 %.o71.2, label %.trap, label %.go71.2
.go71.2:
  %.p71.2 = getelementptr inbounds i64, ptr %.d71.2, i64 %.r71.0
  store i64 %.r71.1, ptr %.p71.2, align 8
  br label %.L67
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
  br label %.L67
.L67:
  %.r67.0 = load i64, ptr %.s.i64.v.count
  %.r67.1 = add i64 %.r67.0, 1
  store i64 %.r67.1, ptr %.s.i64.v.count
  br label %.L72
.L72:
  %.r72.0 = load i64, ptr %.s.i64.i
  %.r72.1 = add i64 %.r72.0, 1
  store i64 %.r72.1, ptr %.s.i64.i
  br label %.L7, !llvm.loop !33
.L63:
  %.r63.0 = load i64, ptr %.s.i64.v.count
  %.r63.1 = icmp ugt i64 %.r63.0, 0
  store i1 %.r63.1, ptr %.s.i1..c0.if
  br label %.L73
.L73:
  %.r73.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r73.0, label %.L75, label %.L76
.L75:
  %.r75.0 = load i64, ptr %.s.i64.v.count
  %.r75.1 = sub i64 %.r75.0, 1
  %.r75.2 = load i64, ptr %.s.i64.v.count
  %.r75.3 = sub i64 %.r75.2, 1
  %.r75.4 = load i64, ptr %.s.i64.v.count
  %.o75.5 = icmp ult i64 %.r75.4, 1
  br i1 %.o75.5, label %.trap, label %.go75.5
.go75.5:
  %.r75.5 = sub nuw i64 %.r75.4, 1
  %.o75.6 = icmp uge i64 %.r75.5, %.r75.2
  br i1 %.o75.6, label %.trap, label %.go75.6
.go75.6:
  %.r75.6 = sub nuw i64 %.r75.3, %.r75.5
  %.o75.7 = icmp uge i64 %.r75.6, %.r75.0
  br i1 %.o75.7, label %.trap, label %.go75.7
.go75.7:
  %.r75.7 = sub nuw i64 %.r75.1, %.r75.6
  %.d75.8 = load ptr, ptr %.ptr.v
  %.z75.8 = load i64, ptr %.len.v
  %.o75.8 = icmp uge i64 %.r75.7, %.z75.8
  br i1 %.o75.8, label %.trap, label %.go75.8
.go75.8:
  %.p75.8 = getelementptr inbounds i64, ptr %.d75.8, i64 %.r75.7
  %.r75.8 = load i64, ptr %.p75.8, align 8
  %.o75.9 = icmp slt i64 %.r75.8, 0
  br i1 %.o75.9, label %.trap, label %.go75.9
.go75.9:
  %.r75.9 = add i64 %.r75.8, 0
  store i64 %.r75.9, ptr %.s.long..c0
  br label %.L74
.L76:
  store i64 0, ptr %.s.long..c0
  br label %.L74
.L74:
  %.r74.0 = load i64, ptr %.s.long..c0
  store i64 %.r74.0, ptr %.s.long..value
  br label %.L77
.L77:
  %.d77.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d77.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L78
.L78:
  %.r78.0 = load i64, ptr %.s.long..value
  ret i64 %.r78.0
.L79:
  %.d79.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d79.0)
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
  %.r6.0 = load i64, ptr %.s.i64.n
  %.r6.1 = load i64, ptr %.s.i64.i
  %.r6.2 = sub i64 %.r6.0, %.r6.1
  %.r6.3 = icmp ult i64 12, %.r6.2
  br i1 %.r6.3, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.i
  %.r8.1 = load i64, ptr %.s.i64.n
  %.r8.2 = icmp ult i64 %.r8.0, %.r8.1
  br i1 %.r8.2, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.i64.n
  %.r10.1 = add i64 %n, 0
  %.r10.2 = icmp ule i64 %.r10.0, %.r10.1
  br i1 %.r10.2, label %.L12, label %.L13
.L12:
  %.r12.0 = load i64, ptr %.s.i64.n
  %.r12.1 = icmp ule i64 %.r12.0, 72057594037927936
  br i1 %.r12.1, label %.L14, label %.L15
.L14:
  %.r14.0 = load i64, ptr %.s.i64.i
  %.r14.1 = load i64, ptr %.s.i64.n
  %.r14.2 = icmp ult i64 %.r14.0, %.r14.1
  br i1 %.r14.2, label %.L16, label %.L7
.L16:
  %.r16.0 = load i64, ptr %.s.i64.v.count
  %.d16.1 = load ptr, ptr %.ptr.v
  %.z16.1 = load i64, ptr %.len.v
  %.r16.1 = add i64 %.z16.1, 0
  %.r16.2 = icmp ult i64 %.r16.0, %.r16.1
  br i1 %.r16.2, label %.L18, label %.L19
.L18:
  %.r18.0 = load i64, ptr %.s.i64.n
  %.r18.1 = load i64, ptr %.s.i64.i
  %.r18.2 = sub i64 %.r18.0, %.r18.1
  %.d18.3 = load ptr, ptr %.ptr.v
  %.z18.3 = load i64, ptr %.len.v
  %.r18.3 = add i64 %.z18.3, 0
  %.r18.4 = load i64, ptr %.s.i64.v.count
  %.r18.5 = sub i64 %.r18.3, %.r18.4
  %.r18.6 = call i64 @llvm.umin.i64(i64 %.r18.2, i64 %.r18.5)
  store i64 %.r18.6, ptr %.s.i64..fill.turns
  br label %.L20
.L20:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.i64..fill.turn
  %.r21.1 = load i64, ptr %.s.i64..fill.turns
  %.r21.2 = icmp ult i64 %.r21.0, %.r21.1
  br i1 %.r21.2, label %.L22, label %.L17
.L22:
  %.r22.0 = load i64, ptr %.s.i64.i
  %.p22.1 = getelementptr inbounds i64, ptr %xs, i64 %.r22.0
  %.r22.1 = load i64, ptr %.p22.1, align 8, !noundef !{}
  %.z22.2 = icmp eq i64 1009, 0
  br i1 %.z22.2, label %.trap, label %.go22.2
.go22.2:
  %.m22.2 = icmp eq i64 %.r22.1, -9223372036854775808
  %.n22.2 = icmp eq i64 1009, -1
  %.o22.2 = and i1 %.m22.2, %.n22.2
  br i1 %.o22.2, label %.trap, label %.go22.2b
.go22.2b:
  %.r22.2 = srem i64 %.r22.1, 1009
  store i64 %.r22.2, ptr %.s.long..new.Wyve$Int64
  br label %.L23
.L23:
  %.r23.0 = load i64, ptr %.s.i64.v.count
  %.r23.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d23.2 = load ptr, ptr %.ptr.v
  %.z23.2 = load i64, ptr %.len.v
  %.p23.2 = getelementptr inbounds i64, ptr %.d23.2, i64 %.r23.0
  store i64 %.r23.1, ptr %.p23.2, align 8
  br label %.L24
.L24:
  %.r24.0 = load i64, ptr %.s.i64.v.count
  %.r24.1 = add i64 %.r24.0, 1
  store i64 %.r24.1, ptr %.s.i64.v.count
  br label %.L25
.L25:
  %.r25.0 = load i64, ptr %.s.i64.i
  %.r25.1 = add i64 %.r25.0, 1
  store i64 %.r25.1, ptr %.s.i64.i
  br label %.L26
.L26:
  %.r26.0 = load i64, ptr %.s.i64..fill.turn
  %.r26.1 = add i64 %.r26.0, 1
  store i64 %.r26.1, ptr %.s.i64..fill.turn
  br label %.L21, !llvm.loop !42
.L19:
  br label %.L17
.L17:
  %.r17.0 = load i64, ptr %.s.i64.i
  %.r17.1 = load i64, ptr %.s.i64.n
  %.r17.2 = icmp ult i64 %.r17.0, %.r17.1
  br i1 %.r17.2, label %.L27, label %.L28
.L27:
  %.a27.0 = load i64, ptr %.s.i64.i
  %.b27.0 = load i64, ptr %.s.i64.v.count
  %.c27.0 = icmp ule i64 %.a27.0, %.b27.0
  call void @llvm.assume(i1 %.c27.0)
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.i64.i
  %.o29.1 = icmp uge i64 %.r29.0, %n
  br i1 %.o29.1, label %.trap, label %.go29.1
.go29.1:
  %.p29.1 = getelementptr inbounds i64, ptr %xs, i64 %.r29.0
  %.r29.1 = load i64, ptr %.p29.1, align 8
  %.z29.2 = icmp eq i64 1009, 0
  br i1 %.z29.2, label %.trap, label %.go29.2
.go29.2:
  %.m29.2 = icmp eq i64 %.r29.1, -9223372036854775808
  %.n29.2 = icmp eq i64 1009, -1
  %.o29.2 = and i1 %.m29.2, %.n29.2
  br i1 %.o29.2, label %.trap, label %.go29.2b
.go29.2b:
  %.r29.2 = srem i64 %.r29.1, 1009
  store i64 %.r29.2, ptr %.s.long..new.Wyve$Int64
  br label %.L30
.L30:
  %.a30.0 = load i64, ptr %.s.i64.v.count
  %.b30.0 = load i64, ptr %.s.i64.i
  %.c30.0 = icmp ule i64 %.a30.0, %.b30.0
  call void @llvm.assume(i1 %.c30.0)
  br label %.L31
.L31:
  %.r31.0 = load i64, ptr %.s.i64.v.count
  %.d31.1 = load ptr, ptr %.ptr.v
  %.z31.1 = load i64, ptr %.len.v
  %.r31.1 = add i64 %.z31.1, 0
  %.r31.2 = icmp uge i64 %.r31.0, %.r31.1
  br i1 %.r31.2, label %.L33, label %.L34
.L33:
  %.d33.0 = load ptr, ptr %.ptr.v
  %.z33.0 = load i64, ptr %.len.v
  %.r33.0 = add i64 %.z33.0, 0
  %.w33.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r33.0, i64 2)
  %.o33.1 = extractvalue {i64, i1} %.w33.1, 1
  br i1 %.o33.1, label %.trap, label %.go33.1
.go33.1:
  %.r33.1 = extractvalue {i64, i1} %.w33.1, 0
  %.w33.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r33.1, i64 8)
  %.o33.2 = extractvalue {i64, i1} %.w33.2, 1
  br i1 %.o33.2, label %.trap, label %.go33.2
.go33.2:
  %.r33.2 = extractvalue {i64, i1} %.w33.2, 0
  store i64 %.r33.2, ptr %.s.i64.v.length
  br label %.L35
.L35:
  %.n35.0 = load i64, ptr %.s.i64.v.length
  %.o35.0 = icmp uge i64 %.n35.0, 4611686018427387904
  br i1 %.o35.0, label %.trap, label %.go35.0
.go35.0:
  %.h35.0 = load i64, ptr %.len.v
  %.u35.0 = icmp ugt i64 %.h35.0, %.n35.0
  br i1 %.u35.0, label %.trap, label %.go35.0u
.go35.0u:
  %.f35.0 = load ptr, ptr %.ptr.v
  %.w35.0 = icmp eq ptr %.f35.0, null
  br i1 %.w35.0, label %.trap, label %.go35.0w
.go35.0w:
  %.w35.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n35.0, i64 8)
  %.o35.0y = extractvalue {i64, i1} %.w35.0y, 1
  br i1 %.o35.0y, label %.trap, label %.go35.0y
.go35.0y:
  %.y35.0 = extractvalue {i64, i1} %.w35.0y, 0
  %.g35.0 = mul i64 %.h35.0, 8
  %.d35.0 = call ptr @wyve_pool_stretch(ptr %.f35.0, i64 %.g35.0, i64 %.y35.0, i1 true)
  store ptr %.d35.0, ptr %.ptr.v
  store i64 %.n35.0, ptr %.len.v
  br label %.L36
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
  br label %.L32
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
  br label %.L32
.L32:
  %.r32.0 = load i64, ptr %.s.i64.v.count
  %.r32.1 = add i64 %.r32.0, 1
  store i64 %.r32.1, ptr %.s.i64.v.count
  br label %.L37
.L37:
  %.r37.0 = load i64, ptr %.s.i64.i
  %.r37.1 = add i64 %.r37.0, 1
  store i64 %.r37.1, ptr %.s.i64.i
  br label %.L14, !llvm.loop !43
.L28:
  br label %.L14, !llvm.loop !44
.L15:
  br label %.L7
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
  br i1 %.r7.2, label %.L39, label %.L38
.L39:
  %.a39.0 = load i64, ptr %.s.i64.i
  %.b39.0 = load i64, ptr %.s.i64.v.count
  %.c39.0 = icmp ule i64 %.a39.0, %.b39.0
  call void @llvm.assume(i1 %.c39.0)
  br label %.L40
.L40:
  %.r40.0 = load i64, ptr %.s.i64.i
  %.o40.1 = icmp uge i64 %.r40.0, %n
  br i1 %.o40.1, label %.trap, label %.go40.1
.go40.1:
  %.p40.1 = getelementptr inbounds i64, ptr %xs, i64 %.r40.0
  %.r40.1 = load i64, ptr %.p40.1, align 8
  %.z40.2 = icmp eq i64 1009, 0
  br i1 %.z40.2, label %.trap, label %.go40.2
.go40.2:
  %.m40.2 = icmp eq i64 %.r40.1, -9223372036854775808
  %.n40.2 = icmp eq i64 1009, -1
  %.o40.2 = and i1 %.m40.2, %.n40.2
  br i1 %.o40.2, label %.trap, label %.go40.2b
.go40.2b:
  %.r40.2 = srem i64 %.r40.1, 1009
  store i64 %.r40.2, ptr %.s.long..new.Wyve$Int64
  br label %.L41
.L41:
  %.a41.0 = load i64, ptr %.s.i64.v.count
  %.b41.0 = load i64, ptr %.s.i64.i
  %.c41.0 = icmp ule i64 %.a41.0, %.b41.0
  call void @llvm.assume(i1 %.c41.0)
  br label %.L42
.L42:
  %.r42.0 = load i64, ptr %.s.i64.v.count
  %.d42.1 = load ptr, ptr %.ptr.v
  %.z42.1 = load i64, ptr %.len.v
  %.r42.1 = add i64 %.z42.1, 0
  %.r42.2 = icmp uge i64 %.r42.0, %.r42.1
  br i1 %.r42.2, label %.L44, label %.L45
.L44:
  %.d44.0 = load ptr, ptr %.ptr.v
  %.z44.0 = load i64, ptr %.len.v
  %.r44.0 = add i64 %.z44.0, 0
  %.w44.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r44.0, i64 2)
  %.o44.1 = extractvalue {i64, i1} %.w44.1, 1
  br i1 %.o44.1, label %.trap, label %.go44.1
.go44.1:
  %.r44.1 = extractvalue {i64, i1} %.w44.1, 0
  %.w44.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r44.1, i64 8)
  %.o44.2 = extractvalue {i64, i1} %.w44.2, 1
  br i1 %.o44.2, label %.trap, label %.go44.2
.go44.2:
  %.r44.2 = extractvalue {i64, i1} %.w44.2, 0
  store i64 %.r44.2, ptr %.s.i64.v.length
  br label %.L46
.L46:
  %.n46.0 = load i64, ptr %.s.i64.v.length
  %.o46.0 = icmp uge i64 %.n46.0, 4611686018427387904
  br i1 %.o46.0, label %.trap, label %.go46.0
.go46.0:
  %.h46.0 = load i64, ptr %.len.v
  %.u46.0 = icmp ugt i64 %.h46.0, %.n46.0
  br i1 %.u46.0, label %.trap, label %.go46.0u
.go46.0u:
  %.f46.0 = load ptr, ptr %.ptr.v
  %.w46.0 = icmp eq ptr %.f46.0, null
  br i1 %.w46.0, label %.trap, label %.go46.0w
.go46.0w:
  %.w46.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n46.0, i64 8)
  %.o46.0y = extractvalue {i64, i1} %.w46.0y, 1
  br i1 %.o46.0y, label %.trap, label %.go46.0y
.go46.0y:
  %.y46.0 = extractvalue {i64, i1} %.w46.0y, 0
  %.g46.0 = mul i64 %.h46.0, 8
  %.d46.0 = call ptr @wyve_pool_stretch(ptr %.f46.0, i64 %.g46.0, i64 %.y46.0, i1 true)
  store ptr %.d46.0, ptr %.ptr.v
  store i64 %.n46.0, ptr %.len.v
  br label %.L47
.L47:
  %.r47.0 = load i64, ptr %.s.i64.v.count
  %.r47.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d47.2 = load ptr, ptr %.ptr.v
  %.z47.2 = load i64, ptr %.len.v
  %.o47.2 = icmp uge i64 %.r47.0, %.z47.2
  br i1 %.o47.2, label %.trap, label %.go47.2
.go47.2:
  %.p47.2 = getelementptr inbounds i64, ptr %.d47.2, i64 %.r47.0
  store i64 %.r47.1, ptr %.p47.2, align 8
  br label %.L43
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
  br label %.L43
.L43:
  %.r43.0 = load i64, ptr %.s.i64.v.count
  %.r43.1 = add i64 %.r43.0, 1
  store i64 %.r43.1, ptr %.s.i64.v.count
  br label %.L48
.L48:
  %.r48.0 = load i64, ptr %.s.i64.i
  %.r48.1 = add i64 %.r48.0, 1
  store i64 %.r48.1, ptr %.s.i64.i
  br label %.L7, !llvm.loop !45
.L38:
  %.r38.0 = load i64, ptr %.s.i64.v.count
  %.r38.1 = icmp ugt i64 %.r38.0, 0
  store i1 %.r38.1, ptr %.s.i1..c0.if
  br label %.L49
.L49:
  %.r49.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r49.0, label %.L51, label %.L52
.L51:
  %.r51.0 = load i64, ptr %.s.i64.v.count
  %.r51.1 = sub i64 %.r51.0, 1
  %.r51.2 = load i64, ptr %.s.i64.v.count
  %.r51.3 = sub i64 %.r51.2, 1
  %.r51.4 = load i64, ptr %.s.i64.v.count
  %.o51.5 = icmp ult i64 %.r51.4, 1
  br i1 %.o51.5, label %.trap, label %.go51.5
.go51.5:
  %.r51.5 = sub nuw i64 %.r51.4, 1
  %.o51.6 = icmp uge i64 %.r51.5, %.r51.2
  br i1 %.o51.6, label %.trap, label %.go51.6
.go51.6:
  %.r51.6 = sub nuw i64 %.r51.3, %.r51.5
  %.o51.7 = icmp uge i64 %.r51.6, %.r51.0
  br i1 %.o51.7, label %.trap, label %.go51.7
.go51.7:
  %.r51.7 = sub nuw i64 %.r51.1, %.r51.6
  %.d51.8 = load ptr, ptr %.ptr.v
  %.z51.8 = load i64, ptr %.len.v
  %.o51.8 = icmp uge i64 %.r51.7, %.z51.8
  br i1 %.o51.8, label %.trap, label %.go51.8
.go51.8:
  %.p51.8 = getelementptr inbounds i64, ptr %.d51.8, i64 %.r51.7
  %.r51.8 = load i64, ptr %.p51.8, align 8
  store i64 %.r51.8, ptr %.s.long..c0
  br label %.L50
.L52:
  store i64 0, ptr %.s.long..c0
  br label %.L50
.L50:
  %.r50.0 = load i64, ptr %.s.long..c0
  store i64 %.r50.0, ptr %.s.long..value
  br label %.L53
.L53:
  %.d53.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d53.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L54
.L54:
  %.r54.0 = load i64, ptr %.s.long..value
  ret i64 %.r54.0
.L55:
  %.d55.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d55.0)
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
  %.r6.0 = load i64, ptr %.s.i64.n
  %.r6.1 = load i64, ptr %.s.i64.i
  %.r6.2 = sub i64 %.r6.0, %.r6.1
  %.r6.3 = icmp ult i64 12, %.r6.2
  br i1 %.r6.3, label %.L8, label %.L9
.L8:
  %.r8.0 = load i64, ptr %.s.i64.i
  %.r8.1 = load i64, ptr %.s.i64.n
  %.r8.2 = icmp ult i64 %.r8.0, %.r8.1
  br i1 %.r8.2, label %.L10, label %.L11
.L10:
  %.r10.0 = load i64, ptr %.s.i64.n
  %.r10.1 = add i64 %n, 0
  %.r10.2 = icmp ule i64 %.r10.0, %.r10.1
  br i1 %.r10.2, label %.L12, label %.L13
.L12:
  %.r12.0 = load i64, ptr %.s.i64.n
  %.r12.1 = icmp ule i64 %.r12.0, 72057594037927936
  br i1 %.r12.1, label %.L14, label %.L15
.L14:
  %.r14.0 = load i64, ptr %.s.i64.i
  %.r14.1 = load i64, ptr %.s.i64.n
  %.r14.2 = icmp ult i64 %.r14.0, %.r14.1
  br i1 %.r14.2, label %.L16, label %.L7
.L16:
  %.r16.0 = load i64, ptr %.s.i64.v.count
  %.d16.1 = load ptr, ptr %.ptr.v
  %.z16.1 = load i64, ptr %.len.v
  %.r16.1 = add i64 %.z16.1, 0
  %.r16.2 = icmp ult i64 %.r16.0, %.r16.1
  br i1 %.r16.2, label %.L18, label %.L19
.L18:
  %.r18.0 = load i64, ptr %.s.i64.n
  %.r18.1 = load i64, ptr %.s.i64.i
  %.r18.2 = sub i64 %.r18.0, %.r18.1
  %.d18.3 = load ptr, ptr %.ptr.v
  %.z18.3 = load i64, ptr %.len.v
  %.r18.3 = add i64 %.z18.3, 0
  %.r18.4 = load i64, ptr %.s.i64.v.count
  %.r18.5 = sub i64 %.r18.3, %.r18.4
  %.r18.6 = call i64 @llvm.umin.i64(i64 %.r18.2, i64 %.r18.5)
  store i64 %.r18.6, ptr %.s.i64..fill.turns
  br label %.L20
.L20:
  store i64 0, ptr %.s.i64..fill.turn
  br label %.L21
.L21:
  %.r21.0 = load i64, ptr %.s.i64..fill.turn
  %.r21.1 = load i64, ptr %.s.i64..fill.turns
  %.r21.2 = icmp ult i64 %.r21.0, %.r21.1
  br i1 %.r21.2, label %.L22, label %.L17
.L22:
  %.r22.0 = load i64, ptr %.s.i64.i
  %.p22.1 = getelementptr inbounds i32, ptr %xs, i64 %.r22.0
  %.r22.1 = load i32, ptr %.p22.1, align 4, !noundef !{}
  %.r22.2 = sext i32 %.r22.1 to i64
  %.z22.3 = icmp eq i64 100, 0
  br i1 %.z22.3, label %.trap, label %.go22.3
.go22.3:
  %.m22.3 = icmp eq i64 %.r22.2, -9223372036854775808
  %.n22.3 = icmp eq i64 100, -1
  %.o22.3 = and i1 %.m22.3, %.n22.3
  br i1 %.o22.3, label %.trap, label %.go22.3b
.go22.3b:
  %.r22.3 = srem i64 %.r22.2, 100
  store i64 %.r22.3, ptr %.s.long..new.Wyve$Int64
  br label %.L23
.L23:
  %.r23.0 = load i64, ptr %.s.i64.v.count
  %.r23.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d23.2 = load ptr, ptr %.ptr.v
  %.z23.2 = load i64, ptr %.len.v
  %.p23.2 = getelementptr inbounds i64, ptr %.d23.2, i64 %.r23.0
  store i64 %.r23.1, ptr %.p23.2, align 8
  br label %.L24
.L24:
  %.r24.0 = load i64, ptr %.s.i64.v.count
  %.r24.1 = add i64 %.r24.0, 1
  store i64 %.r24.1, ptr %.s.i64.v.count
  br label %.L25
.L25:
  %.r25.0 = load i64, ptr %.s.i64.i
  %.r25.1 = add i64 %.r25.0, 1
  store i64 %.r25.1, ptr %.s.i64.i
  br label %.L26
.L26:
  %.r26.0 = load i64, ptr %.s.i64..fill.turn
  %.r26.1 = add i64 %.r26.0, 1
  store i64 %.r26.1, ptr %.s.i64..fill.turn
  br label %.L21, !llvm.loop !54
.L19:
  br label %.L17
.L17:
  %.r17.0 = load i64, ptr %.s.i64.i
  %.r17.1 = load i64, ptr %.s.i64.n
  %.r17.2 = icmp ult i64 %.r17.0, %.r17.1
  br i1 %.r17.2, label %.L27, label %.L28
.L27:
  %.a27.0 = load i64, ptr %.s.i64.i
  %.b27.0 = load i64, ptr %.s.i64.v.count
  %.c27.0 = icmp ule i64 %.a27.0, %.b27.0
  call void @llvm.assume(i1 %.c27.0)
  br label %.L29
.L29:
  %.r29.0 = load i64, ptr %.s.i64.i
  %.o29.1 = icmp uge i64 %.r29.0, %n
  br i1 %.o29.1, label %.trap, label %.go29.1
.go29.1:
  %.p29.1 = getelementptr inbounds i32, ptr %xs, i64 %.r29.0
  %.r29.1 = load i32, ptr %.p29.1, align 4
  %.r29.2 = sext i32 %.r29.1 to i64
  %.z29.3 = icmp eq i64 100, 0
  br i1 %.z29.3, label %.trap, label %.go29.3
.go29.3:
  %.m29.3 = icmp eq i64 %.r29.2, -9223372036854775808
  %.n29.3 = icmp eq i64 100, -1
  %.o29.3 = and i1 %.m29.3, %.n29.3
  br i1 %.o29.3, label %.trap, label %.go29.3b
.go29.3b:
  %.r29.3 = srem i64 %.r29.2, 100
  store i64 %.r29.3, ptr %.s.long..new.Wyve$Int64
  br label %.L30
.L30:
  %.a30.0 = load i64, ptr %.s.i64.v.count
  %.b30.0 = load i64, ptr %.s.i64.i
  %.c30.0 = icmp ule i64 %.a30.0, %.b30.0
  call void @llvm.assume(i1 %.c30.0)
  br label %.L31
.L31:
  %.r31.0 = load i64, ptr %.s.i64.v.count
  %.d31.1 = load ptr, ptr %.ptr.v
  %.z31.1 = load i64, ptr %.len.v
  %.r31.1 = add i64 %.z31.1, 0
  %.r31.2 = icmp uge i64 %.r31.0, %.r31.1
  br i1 %.r31.2, label %.L33, label %.L34
.L33:
  %.d33.0 = load ptr, ptr %.ptr.v
  %.z33.0 = load i64, ptr %.len.v
  %.r33.0 = add i64 %.z33.0, 0
  %.w33.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r33.0, i64 2)
  %.o33.1 = extractvalue {i64, i1} %.w33.1, 1
  br i1 %.o33.1, label %.trap, label %.go33.1
.go33.1:
  %.r33.1 = extractvalue {i64, i1} %.w33.1, 0
  %.w33.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r33.1, i64 8)
  %.o33.2 = extractvalue {i64, i1} %.w33.2, 1
  br i1 %.o33.2, label %.trap, label %.go33.2
.go33.2:
  %.r33.2 = extractvalue {i64, i1} %.w33.2, 0
  store i64 %.r33.2, ptr %.s.i64.v.length
  br label %.L35
.L35:
  %.n35.0 = load i64, ptr %.s.i64.v.length
  %.o35.0 = icmp uge i64 %.n35.0, 4611686018427387904
  br i1 %.o35.0, label %.trap, label %.go35.0
.go35.0:
  %.h35.0 = load i64, ptr %.len.v
  %.u35.0 = icmp ugt i64 %.h35.0, %.n35.0
  br i1 %.u35.0, label %.trap, label %.go35.0u
.go35.0u:
  %.f35.0 = load ptr, ptr %.ptr.v
  %.w35.0 = icmp eq ptr %.f35.0, null
  br i1 %.w35.0, label %.trap, label %.go35.0w
.go35.0w:
  %.w35.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n35.0, i64 8)
  %.o35.0y = extractvalue {i64, i1} %.w35.0y, 1
  br i1 %.o35.0y, label %.trap, label %.go35.0y
.go35.0y:
  %.y35.0 = extractvalue {i64, i1} %.w35.0y, 0
  %.g35.0 = mul i64 %.h35.0, 8
  %.d35.0 = call ptr @wyve_pool_stretch(ptr %.f35.0, i64 %.g35.0, i64 %.y35.0, i1 true)
  store ptr %.d35.0, ptr %.ptr.v
  store i64 %.n35.0, ptr %.len.v
  br label %.L36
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
  br label %.L32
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
  br label %.L32
.L32:
  %.r32.0 = load i64, ptr %.s.i64.v.count
  %.r32.1 = add i64 %.r32.0, 1
  store i64 %.r32.1, ptr %.s.i64.v.count
  br label %.L37
.L37:
  %.r37.0 = load i64, ptr %.s.i64.i
  %.r37.1 = add i64 %.r37.0, 1
  store i64 %.r37.1, ptr %.s.i64.i
  br label %.L14, !llvm.loop !55
.L28:
  br label %.L14, !llvm.loop !56
.L15:
  br label %.L7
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
  br i1 %.r7.2, label %.L39, label %.L38
.L39:
  %.a39.0 = load i64, ptr %.s.i64.i
  %.b39.0 = load i64, ptr %.s.i64.v.count
  %.c39.0 = icmp ule i64 %.a39.0, %.b39.0
  call void @llvm.assume(i1 %.c39.0)
  br label %.L40
.L40:
  %.r40.0 = load i64, ptr %.s.i64.i
  %.o40.1 = icmp uge i64 %.r40.0, %n
  br i1 %.o40.1, label %.trap, label %.go40.1
.go40.1:
  %.p40.1 = getelementptr inbounds i32, ptr %xs, i64 %.r40.0
  %.r40.1 = load i32, ptr %.p40.1, align 4
  %.r40.2 = sext i32 %.r40.1 to i64
  %.z40.3 = icmp eq i64 100, 0
  br i1 %.z40.3, label %.trap, label %.go40.3
.go40.3:
  %.m40.3 = icmp eq i64 %.r40.2, -9223372036854775808
  %.n40.3 = icmp eq i64 100, -1
  %.o40.3 = and i1 %.m40.3, %.n40.3
  br i1 %.o40.3, label %.trap, label %.go40.3b
.go40.3b:
  %.r40.3 = srem i64 %.r40.2, 100
  store i64 %.r40.3, ptr %.s.long..new.Wyve$Int64
  br label %.L41
.L41:
  %.a41.0 = load i64, ptr %.s.i64.v.count
  %.b41.0 = load i64, ptr %.s.i64.i
  %.c41.0 = icmp ule i64 %.a41.0, %.b41.0
  call void @llvm.assume(i1 %.c41.0)
  br label %.L42
.L42:
  %.r42.0 = load i64, ptr %.s.i64.v.count
  %.d42.1 = load ptr, ptr %.ptr.v
  %.z42.1 = load i64, ptr %.len.v
  %.r42.1 = add i64 %.z42.1, 0
  %.r42.2 = icmp uge i64 %.r42.0, %.r42.1
  br i1 %.r42.2, label %.L44, label %.L45
.L44:
  %.d44.0 = load ptr, ptr %.ptr.v
  %.z44.0 = load i64, ptr %.len.v
  %.r44.0 = add i64 %.z44.0, 0
  %.w44.1 = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.r44.0, i64 2)
  %.o44.1 = extractvalue {i64, i1} %.w44.1, 1
  br i1 %.o44.1, label %.trap, label %.go44.1
.go44.1:
  %.r44.1 = extractvalue {i64, i1} %.w44.1, 0
  %.w44.2 = call {i64, i1} @llvm.uadd.with.overflow.i64(i64 %.r44.1, i64 8)
  %.o44.2 = extractvalue {i64, i1} %.w44.2, 1
  br i1 %.o44.2, label %.trap, label %.go44.2
.go44.2:
  %.r44.2 = extractvalue {i64, i1} %.w44.2, 0
  store i64 %.r44.2, ptr %.s.i64.v.length
  br label %.L46
.L46:
  %.n46.0 = load i64, ptr %.s.i64.v.length
  %.o46.0 = icmp uge i64 %.n46.0, 4611686018427387904
  br i1 %.o46.0, label %.trap, label %.go46.0
.go46.0:
  %.h46.0 = load i64, ptr %.len.v
  %.u46.0 = icmp ugt i64 %.h46.0, %.n46.0
  br i1 %.u46.0, label %.trap, label %.go46.0u
.go46.0u:
  %.f46.0 = load ptr, ptr %.ptr.v
  %.w46.0 = icmp eq ptr %.f46.0, null
  br i1 %.w46.0, label %.trap, label %.go46.0w
.go46.0w:
  %.w46.0y = call {i64, i1} @llvm.umul.with.overflow.i64(i64 %.n46.0, i64 8)
  %.o46.0y = extractvalue {i64, i1} %.w46.0y, 1
  br i1 %.o46.0y, label %.trap, label %.go46.0y
.go46.0y:
  %.y46.0 = extractvalue {i64, i1} %.w46.0y, 0
  %.g46.0 = mul i64 %.h46.0, 8
  %.d46.0 = call ptr @wyve_pool_stretch(ptr %.f46.0, i64 %.g46.0, i64 %.y46.0, i1 true)
  store ptr %.d46.0, ptr %.ptr.v
  store i64 %.n46.0, ptr %.len.v
  br label %.L47
.L47:
  %.r47.0 = load i64, ptr %.s.i64.v.count
  %.r47.1 = load i64, ptr %.s.long..new.Wyve$Int64
  %.d47.2 = load ptr, ptr %.ptr.v
  %.z47.2 = load i64, ptr %.len.v
  %.o47.2 = icmp uge i64 %.r47.0, %.z47.2
  br i1 %.o47.2, label %.trap, label %.go47.2
.go47.2:
  %.p47.2 = getelementptr inbounds i64, ptr %.d47.2, i64 %.r47.0
  store i64 %.r47.1, ptr %.p47.2, align 8
  br label %.L43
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
  br label %.L43
.L43:
  %.r43.0 = load i64, ptr %.s.i64.v.count
  %.r43.1 = add i64 %.r43.0, 1
  store i64 %.r43.1, ptr %.s.i64.v.count
  br label %.L48
.L48:
  %.r48.0 = load i64, ptr %.s.i64.i
  %.r48.1 = add i64 %.r48.0, 1
  store i64 %.r48.1, ptr %.s.i64.i
  br label %.L7, !llvm.loop !57
.L38:
  %.r38.0 = load i64, ptr %.s.i64.v.count
  %.r38.1 = icmp ugt i64 %.r38.0, 0
  store i1 %.r38.1, ptr %.s.i1..c0.if
  br label %.L49
.L49:
  %.r49.0 = load i1, ptr %.s.i1..c0.if
  br i1 %.r49.0, label %.L51, label %.L52
.L51:
  %.r51.0 = load i64, ptr %.s.i64.v.count
  %.r51.1 = sub i64 %.r51.0, 1
  %.r51.2 = load i64, ptr %.s.i64.v.count
  %.r51.3 = sub i64 %.r51.2, 1
  %.r51.4 = load i64, ptr %.s.i64.v.count
  %.o51.5 = icmp ult i64 %.r51.4, 1
  br i1 %.o51.5, label %.trap, label %.go51.5
.go51.5:
  %.r51.5 = sub nuw i64 %.r51.4, 1
  %.o51.6 = icmp uge i64 %.r51.5, %.r51.2
  br i1 %.o51.6, label %.trap, label %.go51.6
.go51.6:
  %.r51.6 = sub nuw i64 %.r51.3, %.r51.5
  %.o51.7 = icmp uge i64 %.r51.6, %.r51.0
  br i1 %.o51.7, label %.trap, label %.go51.7
.go51.7:
  %.r51.7 = sub nuw i64 %.r51.1, %.r51.6
  %.d51.8 = load ptr, ptr %.ptr.v
  %.z51.8 = load i64, ptr %.len.v
  %.o51.8 = icmp uge i64 %.r51.7, %.z51.8
  br i1 %.o51.8, label %.trap, label %.go51.8
.go51.8:
  %.p51.8 = getelementptr inbounds i64, ptr %.d51.8, i64 %.r51.7
  %.r51.8 = load i64, ptr %.p51.8, align 8
  store i64 %.r51.8, ptr %.s.long..c0
  br label %.L50
.L52:
  store i64 0, ptr %.s.long..c0
  br label %.L50
.L50:
  %.r50.0 = load i64, ptr %.s.long..c0
  store i64 %.r50.0, ptr %.s.long..value
  br label %.L53
.L53:
  %.d53.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d53.0)
  store i64 0, ptr %.len.v
  store ptr null, ptr %.ptr.v
  br label %.L54
.L54:
  %.r54.0 = load i64, ptr %.s.long..value
  ret i64 %.r54.0
.L55:
  %.d55.0 = load {ptr, ptr}, ptr %.mark.0
  call void @wyve_pool_close({ptr, ptr} %.d55.0)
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
