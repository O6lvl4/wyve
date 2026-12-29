declare void @llvm.trap()
declare {i64, i1} @llvm.sadd.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.ssub.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.smul.with.overflow.i64(i64, i64)
define i64 @after(ptr %list.bytes, i64 %list.length) nounwind {
.entry:
  %.s.i64.list.length = alloca i64
  %.s.long.sum = alloca i64
  %.s.long.value = alloca i64
  %.s.i64.i = alloca i64
  %.s.i8.c = alloca i8
  store i64 %list.length, ptr %.s.i64.list.length
  store i64 0, ptr %.s.long.sum
  store i64 0, ptr %.s.long.value
  store i64 0, ptr %.s.i64.i
  store i8 0, ptr %.s.i8.c
  br label %.L0
.L1:
  br label %.trap
.L0:
  store i64 0, ptr %.s.long.sum
  br label %.L2
.L2:
  store i64 0, ptr %.s.long.value
  br label %.L3
.L3:
  store i64 0, ptr %.s.i64.i
  br label %.L5
.L5:
  %.r5.0 = load i64, ptr %.s.i64.i
  %.r5.1 = load i64, ptr %.s.i64.list.length
  %.r5.2 = icmp ult i64 %.r5.0, %.r5.1
  br i1 %.r5.2, label %.L6, label %.L4
.L6:
  %.r6.0 = load i64, ptr %.s.i64.list.length
  %.r6.1 = load i64, ptr %.s.i64.i
  %.r6.2 = sub i64 %.r6.0, %.r6.1
  %.r6.3 = icmp uge i64 %.r6.2, 8
  br i1 %.r6.3, label %.L7, label %.L8
.L7:
  %.r7.0 = load i64, ptr %.s.long.value
  %.r7.1 = add i64 %.r7.0, 68719476736
  %.o7.2 = icmp uge i64 37, 64
  br i1 %.o7.2, label %.trap, label %.go7.2
.go7.2:
  %.r7.2 = ashr i64 %.r7.1, 37
  %.r7.3 = icmp eq i64 %.r7.2, 0
  br i1 %.r7.3, label %.L9, label %.L10
.L9:
  %.r9.0 = load i64, ptr %.s.i64.i
  %.o9.1 = icmp uge i64 %.r9.0, %list.length
  br i1 %.o9.1, label %.trap, label %.go9.1
.go9.1:
  %.p9.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r9.0
  %.r9.1 = load i8, ptr %.p9.1, align 1
  store i8 %.r9.1, ptr %.s.i8.c
  br label %.L13
.L13:
  %.r13.0 = load i8, ptr %.s.i8.c
  %.r13.1 = icmp eq i8 %.r13.0, 44
  br i1 %.r13.1, label %.L14, label %.L15
.L14:
  %.r14.0 = load i64, ptr %.s.long.sum
  %.r14.1 = load i64, ptr %.s.long.value
  %.w14.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r14.0, i64 %.r14.1)
  %.o14.2 = extractvalue {i64, i1} %.w14.2, 1
  br i1 %.o14.2, label %.trap, label %.go14.2
.go14.2:
  %.r14.2 = extractvalue {i64, i1} %.w14.2, 0
  store i64 %.r14.2, ptr %.s.long.sum
  br label %.L16
.L16:
  store i64 0, ptr %.s.long.value
  br label %.L12
.L15:
  %.r15.0 = load i64, ptr %.s.long.value
  %.r15.1 = mul i64 %.r15.0, 10
  %.r15.2 = load i8, ptr %.s.i8.c
  %.r15.3 = zext i8 %.r15.2 to i64
  %.r15.4 = add i64 %.r15.1, %.r15.3
  %.r15.5 = sub i64 %.r15.4, 48
  store i64 %.r15.5, ptr %.s.long.value
  br label %.L12
.L12:
  %.r12.0 = load i64, ptr %.s.i64.i
  %.r12.1 = add i64 %.r12.0, 1
  store i64 %.r12.1, ptr %.s.i64.i
  br label %.L11
.L11:
  %.r11.0 = load i64, ptr %.s.i64.i
  %.r11.1 = load i64, ptr %.s.i64.list.length
  %.r11.2 = icmp ult i64 %.r11.0, %.r11.1
  br i1 %.r11.2, label %.L17, label %.L18
.L17:
  %.r17.0 = load i64, ptr %.s.i64.i
  %.o17.1 = icmp uge i64 %.r17.0, %list.length
  br i1 %.o17.1, label %.trap, label %.go17.1
.go17.1:
  %.p17.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r17.0
  %.r17.1 = load i8, ptr %.p17.1, align 1
  store i8 %.r17.1, ptr %.s.i8.c
  br label %.L21
.L21:
  %.r21.0 = load i8, ptr %.s.i8.c
  %.r21.1 = icmp eq i8 %.r21.0, 44
  br i1 %.r21.1, label %.L22, label %.L23
.L22:
  %.r22.0 = load i64, ptr %.s.long.sum
  %.r22.1 = load i64, ptr %.s.long.value
  %.w22.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r22.0, i64 %.r22.1)
  %.o22.2 = extractvalue {i64, i1} %.w22.2, 1
  br i1 %.o22.2, label %.trap, label %.go22.2
.go22.2:
  %.r22.2 = extractvalue {i64, i1} %.w22.2, 0
  store i64 %.r22.2, ptr %.s.long.sum
  br label %.L24
.L24:
  store i64 0, ptr %.s.long.value
  br label %.L20
.L23:
  %.r23.0 = load i64, ptr %.s.long.value
  %.r23.1 = mul i64 %.r23.0, 10
  %.r23.2 = load i8, ptr %.s.i8.c
  %.r23.3 = zext i8 %.r23.2 to i64
  %.r23.4 = add i64 %.r23.1, %.r23.3
  %.r23.5 = sub i64 %.r23.4, 48
  store i64 %.r23.5, ptr %.s.long.value
  br label %.L20
.L20:
  %.r20.0 = load i64, ptr %.s.i64.i
  %.r20.1 = add i64 %.r20.0, 1
  store i64 %.r20.1, ptr %.s.i64.i
  br label %.L19
.L19:
  %.r19.0 = load i64, ptr %.s.i64.i
  %.r19.1 = load i64, ptr %.s.i64.list.length
  %.r19.2 = icmp ult i64 %.r19.0, %.r19.1
  br i1 %.r19.2, label %.L25, label %.L26
.L25:
  %.r25.0 = load i64, ptr %.s.i64.i
  %.o25.1 = icmp uge i64 %.r25.0, %list.length
  br i1 %.o25.1, label %.trap, label %.go25.1
.go25.1:
  %.p25.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r25.0
  %.r25.1 = load i8, ptr %.p25.1, align 1
  store i8 %.r25.1, ptr %.s.i8.c
  br label %.L29
.L29:
  %.r29.0 = load i8, ptr %.s.i8.c
  %.r29.1 = icmp eq i8 %.r29.0, 44
  br i1 %.r29.1, label %.L30, label %.L31
.L30:
  %.r30.0 = load i64, ptr %.s.long.sum
  %.r30.1 = load i64, ptr %.s.long.value
  %.w30.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r30.0, i64 %.r30.1)
  %.o30.2 = extractvalue {i64, i1} %.w30.2, 1
  br i1 %.o30.2, label %.trap, label %.go30.2
.go30.2:
  %.r30.2 = extractvalue {i64, i1} %.w30.2, 0
  store i64 %.r30.2, ptr %.s.long.sum
  br label %.L32
.L32:
  store i64 0, ptr %.s.long.value
  br label %.L28
.L31:
  %.r31.0 = load i64, ptr %.s.long.value
  %.r31.1 = mul i64 %.r31.0, 10
  %.r31.2 = load i8, ptr %.s.i8.c
  %.r31.3 = zext i8 %.r31.2 to i64
  %.r31.4 = add i64 %.r31.1, %.r31.3
  %.r31.5 = sub i64 %.r31.4, 48
  store i64 %.r31.5, ptr %.s.long.value
  br label %.L28
.L28:
  %.r28.0 = load i64, ptr %.s.i64.i
  %.r28.1 = add i64 %.r28.0, 1
  store i64 %.r28.1, ptr %.s.i64.i
  br label %.L27
.L27:
  %.r27.0 = load i64, ptr %.s.i64.i
  %.r27.1 = load i64, ptr %.s.i64.list.length
  %.r27.2 = icmp ult i64 %.r27.0, %.r27.1
  br i1 %.r27.2, label %.L33, label %.L34
.L33:
  %.r33.0 = load i64, ptr %.s.i64.i
  %.o33.1 = icmp uge i64 %.r33.0, %list.length
  br i1 %.o33.1, label %.trap, label %.go33.1
.go33.1:
  %.p33.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r33.0
  %.r33.1 = load i8, ptr %.p33.1, align 1
  store i8 %.r33.1, ptr %.s.i8.c
  br label %.L37
.L37:
  %.r37.0 = load i8, ptr %.s.i8.c
  %.r37.1 = icmp eq i8 %.r37.0, 44
  br i1 %.r37.1, label %.L38, label %.L39
.L38:
  %.r38.0 = load i64, ptr %.s.long.sum
  %.r38.1 = load i64, ptr %.s.long.value
  %.w38.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r38.0, i64 %.r38.1)
  %.o38.2 = extractvalue {i64, i1} %.w38.2, 1
  br i1 %.o38.2, label %.trap, label %.go38.2
.go38.2:
  %.r38.2 = extractvalue {i64, i1} %.w38.2, 0
  store i64 %.r38.2, ptr %.s.long.sum
  br label %.L40
.L40:
  store i64 0, ptr %.s.long.value
  br label %.L36
.L39:
  %.r39.0 = load i64, ptr %.s.long.value
  %.r39.1 = mul i64 %.r39.0, 10
  %.r39.2 = load i8, ptr %.s.i8.c
  %.r39.3 = zext i8 %.r39.2 to i64
  %.r39.4 = add i64 %.r39.1, %.r39.3
  %.r39.5 = sub i64 %.r39.4, 48
  store i64 %.r39.5, ptr %.s.long.value
  br label %.L36
.L36:
  %.r36.0 = load i64, ptr %.s.i64.i
  %.r36.1 = add i64 %.r36.0, 1
  store i64 %.r36.1, ptr %.s.i64.i
  br label %.L35
.L35:
  %.r35.0 = load i64, ptr %.s.i64.i
  %.r35.1 = load i64, ptr %.s.i64.list.length
  %.r35.2 = icmp ult i64 %.r35.0, %.r35.1
  br i1 %.r35.2, label %.L41, label %.L42
.L41:
  %.r41.0 = load i64, ptr %.s.i64.i
  %.o41.1 = icmp uge i64 %.r41.0, %list.length
  br i1 %.o41.1, label %.trap, label %.go41.1
.go41.1:
  %.p41.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r41.0
  %.r41.1 = load i8, ptr %.p41.1, align 1
  store i8 %.r41.1, ptr %.s.i8.c
  br label %.L45
.L45:
  %.r45.0 = load i8, ptr %.s.i8.c
  %.r45.1 = icmp eq i8 %.r45.0, 44
  br i1 %.r45.1, label %.L46, label %.L47
.L46:
  %.r46.0 = load i64, ptr %.s.long.sum
  %.r46.1 = load i64, ptr %.s.long.value
  %.w46.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r46.0, i64 %.r46.1)
  %.o46.2 = extractvalue {i64, i1} %.w46.2, 1
  br i1 %.o46.2, label %.trap, label %.go46.2
.go46.2:
  %.r46.2 = extractvalue {i64, i1} %.w46.2, 0
  store i64 %.r46.2, ptr %.s.long.sum
  br label %.L48
.L48:
  store i64 0, ptr %.s.long.value
  br label %.L44
.L47:
  %.r47.0 = load i64, ptr %.s.long.value
  %.r47.1 = mul i64 %.r47.0, 10
  %.r47.2 = load i8, ptr %.s.i8.c
  %.r47.3 = zext i8 %.r47.2 to i64
  %.r47.4 = add i64 %.r47.1, %.r47.3
  %.r47.5 = sub i64 %.r47.4, 48
  store i64 %.r47.5, ptr %.s.long.value
  br label %.L44
.L44:
  %.r44.0 = load i64, ptr %.s.i64.i
  %.r44.1 = add i64 %.r44.0, 1
  store i64 %.r44.1, ptr %.s.i64.i
  br label %.L43
.L43:
  %.r43.0 = load i64, ptr %.s.i64.i
  %.r43.1 = load i64, ptr %.s.i64.list.length
  %.r43.2 = icmp ult i64 %.r43.0, %.r43.1
  br i1 %.r43.2, label %.L49, label %.L50
.L49:
  %.r49.0 = load i64, ptr %.s.i64.i
  %.o49.1 = icmp uge i64 %.r49.0, %list.length
  br i1 %.o49.1, label %.trap, label %.go49.1
.go49.1:
  %.p49.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r49.0
  %.r49.1 = load i8, ptr %.p49.1, align 1
  store i8 %.r49.1, ptr %.s.i8.c
  br label %.L53
.L53:
  %.r53.0 = load i8, ptr %.s.i8.c
  %.r53.1 = icmp eq i8 %.r53.0, 44
  br i1 %.r53.1, label %.L54, label %.L55
.L54:
  %.r54.0 = load i64, ptr %.s.long.sum
  %.r54.1 = load i64, ptr %.s.long.value
  %.w54.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r54.0, i64 %.r54.1)
  %.o54.2 = extractvalue {i64, i1} %.w54.2, 1
  br i1 %.o54.2, label %.trap, label %.go54.2
.go54.2:
  %.r54.2 = extractvalue {i64, i1} %.w54.2, 0
  store i64 %.r54.2, ptr %.s.long.sum
  br label %.L56
.L56:
  store i64 0, ptr %.s.long.value
  br label %.L52
.L55:
  %.r55.0 = load i64, ptr %.s.long.value
  %.r55.1 = mul i64 %.r55.0, 10
  %.r55.2 = load i8, ptr %.s.i8.c
  %.r55.3 = zext i8 %.r55.2 to i64
  %.r55.4 = add i64 %.r55.1, %.r55.3
  %.r55.5 = sub i64 %.r55.4, 48
  store i64 %.r55.5, ptr %.s.long.value
  br label %.L52
.L52:
  %.r52.0 = load i64, ptr %.s.i64.i
  %.r52.1 = add i64 %.r52.0, 1
  store i64 %.r52.1, ptr %.s.i64.i
  br label %.L51
.L51:
  %.r51.0 = load i64, ptr %.s.i64.i
  %.r51.1 = load i64, ptr %.s.i64.list.length
  %.r51.2 = icmp ult i64 %.r51.0, %.r51.1
  br i1 %.r51.2, label %.L57, label %.L58
.L57:
  %.r57.0 = load i64, ptr %.s.i64.i
  %.o57.1 = icmp uge i64 %.r57.0, %list.length
  br i1 %.o57.1, label %.trap, label %.go57.1
.go57.1:
  %.p57.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r57.0
  %.r57.1 = load i8, ptr %.p57.1, align 1
  store i8 %.r57.1, ptr %.s.i8.c
  br label %.L61
.L61:
  %.r61.0 = load i8, ptr %.s.i8.c
  %.r61.1 = icmp eq i8 %.r61.0, 44
  br i1 %.r61.1, label %.L62, label %.L63
.L62:
  %.r62.0 = load i64, ptr %.s.long.sum
  %.r62.1 = load i64, ptr %.s.long.value
  %.w62.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r62.0, i64 %.r62.1)
  %.o62.2 = extractvalue {i64, i1} %.w62.2, 1
  br i1 %.o62.2, label %.trap, label %.go62.2
.go62.2:
  %.r62.2 = extractvalue {i64, i1} %.w62.2, 0
  store i64 %.r62.2, ptr %.s.long.sum
  br label %.L64
.L64:
  store i64 0, ptr %.s.long.value
  br label %.L60
.L63:
  %.r63.0 = load i64, ptr %.s.long.value
  %.r63.1 = mul i64 %.r63.0, 10
  %.r63.2 = load i8, ptr %.s.i8.c
  %.r63.3 = zext i8 %.r63.2 to i64
  %.r63.4 = add i64 %.r63.1, %.r63.3
  %.r63.5 = sub i64 %.r63.4, 48
  store i64 %.r63.5, ptr %.s.long.value
  br label %.L60
.L60:
  %.r60.0 = load i64, ptr %.s.i64.i
  %.r60.1 = add i64 %.r60.0, 1
  store i64 %.r60.1, ptr %.s.i64.i
  br label %.L59
.L59:
  %.r59.0 = load i64, ptr %.s.i64.i
  %.r59.1 = load i64, ptr %.s.i64.list.length
  %.r59.2 = icmp ult i64 %.r59.0, %.r59.1
  br i1 %.r59.2, label %.L65, label %.L66
.L65:
  %.r65.0 = load i64, ptr %.s.i64.i
  %.o65.1 = icmp uge i64 %.r65.0, %list.length
  br i1 %.o65.1, label %.trap, label %.go65.1
.go65.1:
  %.p65.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r65.0
  %.r65.1 = load i8, ptr %.p65.1, align 1
  store i8 %.r65.1, ptr %.s.i8.c
  br label %.L68
.L68:
  %.r68.0 = load i8, ptr %.s.i8.c
  %.r68.1 = icmp eq i8 %.r68.0, 44
  br i1 %.r68.1, label %.L69, label %.L70
.L69:
  %.r69.0 = load i64, ptr %.s.long.sum
  %.r69.1 = load i64, ptr %.s.long.value
  %.w69.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r69.0, i64 %.r69.1)
  %.o69.2 = extractvalue {i64, i1} %.w69.2, 1
  br i1 %.o69.2, label %.trap, label %.go69.2
.go69.2:
  %.r69.2 = extractvalue {i64, i1} %.w69.2, 0
  store i64 %.r69.2, ptr %.s.long.sum
  br label %.L71
.L71:
  store i64 0, ptr %.s.long.value
  br label %.L67
.L70:
  %.r70.0 = load i64, ptr %.s.long.value
  %.r70.1 = mul i64 %.r70.0, 10
  %.r70.2 = load i8, ptr %.s.i8.c
  %.r70.3 = zext i8 %.r70.2 to i64
  %.r70.4 = add i64 %.r70.1, %.r70.3
  %.r70.5 = sub i64 %.r70.4, 48
  store i64 %.r70.5, ptr %.s.long.value
  br label %.L67
.L67:
  %.r67.0 = load i64, ptr %.s.i64.i
  %.r67.1 = add i64 %.r67.0, 1
  store i64 %.r67.1, ptr %.s.i64.i
  br label %.L5, !llvm.loop !24
.L66:
  br label %.L5, !llvm.loop !25
.L58:
  br label %.L5, !llvm.loop !26
.L50:
  br label %.L5, !llvm.loop !27
.L42:
  br label %.L5, !llvm.loop !28
.L34:
  br label %.L5, !llvm.loop !29
.L26:
  br label %.L5, !llvm.loop !30
.L18:
  br label %.L5, !llvm.loop !31
.L10:
  %.r10.0 = load i64, ptr %.s.i64.i
  %.o10.1 = icmp uge i64 %.r10.0, %list.length
  br i1 %.o10.1, label %.trap, label %.go10.1
.go10.1:
  %.p10.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r10.0
  %.r10.1 = load i8, ptr %.p10.1, align 1
  store i8 %.r10.1, ptr %.s.i8.c
  br label %.L73
.L73:
  %.r73.0 = load i8, ptr %.s.i8.c
  %.r73.1 = icmp eq i8 %.r73.0, 44
  br i1 %.r73.1, label %.L74, label %.L75
.L74:
  %.r74.0 = load i64, ptr %.s.long.sum
  %.r74.1 = load i64, ptr %.s.long.value
  %.w74.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r74.0, i64 %.r74.1)
  %.o74.2 = extractvalue {i64, i1} %.w74.2, 1
  br i1 %.o74.2, label %.trap, label %.go74.2
.go74.2:
  %.r74.2 = extractvalue {i64, i1} %.w74.2, 0
  store i64 %.r74.2, ptr %.s.long.sum
  br label %.L76
.L76:
  store i64 0, ptr %.s.long.value
  br label %.L72
.L75:
  %.r75.0 = load i64, ptr %.s.long.value
  %.o75.1 = icmp uge i64 48, 64
  br i1 %.o75.1, label %.trap, label %.go75.1
.go75.1:
  %.r75.1 = ashr i64 %.r75.0, 48
  %.r75.2 = icmp eq i64 %.r75.1, 0
  br i1 %.r75.2, label %.L77, label %.L78, !prof !38
.L77:
  %.r77.0 = load i64, ptr %.s.long.value
  %.r77.1 = mul i64 %.r77.0, 10
  %.r77.2 = load i8, ptr %.s.i8.c
  %.r77.3 = zext i8 %.r77.2 to i64
  %.r77.4 = add i64 %.r77.1, %.r77.3
  %.r77.5 = sub i64 %.r77.4, 48
  store i64 %.r77.5, ptr %.s.long.value
  br label %.L72
.L78:
  %.r78.0 = load i64, ptr %.s.long.value
  %.w78.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r78.0, i64 10)
  %.o78.1 = extractvalue {i64, i1} %.w78.1, 1
  br i1 %.o78.1, label %.trap, label %.go78.1
.go78.1:
  %.r78.1 = extractvalue {i64, i1} %.w78.1, 0
  %.r78.2 = load i8, ptr %.s.i8.c
  %.r78.3 = zext i8 %.r78.2 to i64
  %.w78.4 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r78.1, i64 %.r78.3)
  %.o78.4 = extractvalue {i64, i1} %.w78.4, 1
  br i1 %.o78.4, label %.trap, label %.go78.4
.go78.4:
  %.r78.4 = extractvalue {i64, i1} %.w78.4, 0
  %.w78.5 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %.r78.4, i64 48)
  %.o78.5 = extractvalue {i64, i1} %.w78.5, 1
  br i1 %.o78.5, label %.trap, label %.go78.5
.go78.5:
  %.r78.5 = extractvalue {i64, i1} %.w78.5, 0
  store i64 %.r78.5, ptr %.s.long.value
  br label %.L72
.L72:
  %.r72.0 = load i64, ptr %.s.i64.i
  %.r72.1 = add i64 %.r72.0, 1
  store i64 %.r72.1, ptr %.s.i64.i
  br label %.L5, !llvm.loop !32
.L8:
  %.r8.0 = load i64, ptr %.s.i64.i
  %.o8.1 = icmp uge i64 %.r8.0, %list.length
  br i1 %.o8.1, label %.trap, label %.go8.1
.go8.1:
  %.p8.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r8.0
  %.r8.1 = load i8, ptr %.p8.1, align 1
  store i8 %.r8.1, ptr %.s.i8.c
  br label %.L80
.L80:
  %.r80.0 = load i8, ptr %.s.i8.c
  %.r80.1 = icmp eq i8 %.r80.0, 44
  br i1 %.r80.1, label %.L81, label %.L82
.L81:
  %.r81.0 = load i64, ptr %.s.long.sum
  %.r81.1 = load i64, ptr %.s.long.value
  %.w81.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r81.0, i64 %.r81.1)
  %.o81.2 = extractvalue {i64, i1} %.w81.2, 1
  br i1 %.o81.2, label %.trap, label %.go81.2
.go81.2:
  %.r81.2 = extractvalue {i64, i1} %.w81.2, 0
  store i64 %.r81.2, ptr %.s.long.sum
  br label %.L83
.L83:
  store i64 0, ptr %.s.long.value
  br label %.L79
.L82:
  %.r82.0 = load i64, ptr %.s.long.value
  %.o82.1 = icmp uge i64 48, 64
  br i1 %.o82.1, label %.trap, label %.go82.1
.go82.1:
  %.r82.1 = ashr i64 %.r82.0, 48
  %.r82.2 = icmp eq i64 %.r82.1, 0
  br i1 %.r82.2, label %.L84, label %.L85, !prof !38
.L84:
  %.r84.0 = load i64, ptr %.s.long.value
  %.r84.1 = mul i64 %.r84.0, 10
  %.r84.2 = load i8, ptr %.s.i8.c
  %.r84.3 = zext i8 %.r84.2 to i64
  %.r84.4 = add i64 %.r84.1, %.r84.3
  %.r84.5 = sub i64 %.r84.4, 48
  store i64 %.r84.5, ptr %.s.long.value
  br label %.L79
.L85:
  %.r85.0 = load i64, ptr %.s.long.value
  %.w85.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r85.0, i64 10)
  %.o85.1 = extractvalue {i64, i1} %.w85.1, 1
  br i1 %.o85.1, label %.trap, label %.go85.1
.go85.1:
  %.r85.1 = extractvalue {i64, i1} %.w85.1, 0
  %.r85.2 = load i8, ptr %.s.i8.c
  %.r85.3 = zext i8 %.r85.2 to i64
  %.w85.4 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r85.1, i64 %.r85.3)
  %.o85.4 = extractvalue {i64, i1} %.w85.4, 1
  br i1 %.o85.4, label %.trap, label %.go85.4
.go85.4:
  %.r85.4 = extractvalue {i64, i1} %.w85.4, 0
  %.w85.5 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %.r85.4, i64 48)
  %.o85.5 = extractvalue {i64, i1} %.w85.5, 1
  br i1 %.o85.5, label %.trap, label %.go85.5
.go85.5:
  %.r85.5 = extractvalue {i64, i1} %.w85.5, 0
  store i64 %.r85.5, ptr %.s.long.value
  br label %.L79
.L79:
  %.r79.0 = load i64, ptr %.s.i64.i
  %.r79.1 = add i64 %.r79.0, 1
  store i64 %.r79.1, ptr %.s.i64.i
  br label %.L5, !llvm.loop !33
.L4:
  %.r4.0 = load i64, ptr %.s.long.sum
  %.r4.1 = load i64, ptr %.s.long.value
  %.w4.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r4.0, i64 %.r4.1)
  %.o4.2 = extractvalue {i64, i1} %.w4.2, 1
  br i1 %.o4.2, label %.trap, label %.go4.2
.go4.2:
  %.r4.2 = extractvalue {i64, i1} %.w4.2, 0
  ret i64 %.r4.2
.trap:
  call void @llvm.trap()
  unreachable
}
!0 = distinct !{!0, !1}
!1 = !{!"llvm.loop.vectorize.enable"}
!2 = distinct !{!2, !3, !4, !5}
!3 = !{!"llvm.loop.align", i32 32}
!4 = !{!"llvm.loop.vectorize.width", i32 1}
!5 = !{!"llvm.loop.interleave.count", i32 4}
!6 = !{!"llvm.loop.unroll.count", i32 2}
!7 = !{!"branch_weights", i32 1000, i32 1}
!8 = distinct !{!8, !9}
!9 = !{!"llvm.loop.align", i32 32}
!10 = !{!"llvm.loop.vectorize.width", i32 1}
!11 = !{!"llvm.loop.interleave.count", i32 4}
!12 = !{!"llvm.loop.unroll.count", i32 2}
!13 = !{!"branch_weights", i32 1000, i32 1}
!14 = distinct !{!14, !19}
!15 = distinct !{!15, !19}
!16 = distinct !{!16, !19}
!17 = distinct !{!17, !19}
!18 = distinct !{!18, !19}
!19 = !{!"llvm.loop.align", i32 32}
!20 = !{!"llvm.loop.vectorize.width", i32 1}
!21 = !{!"llvm.loop.interleave.count", i32 4}
!22 = !{!"llvm.loop.unroll.count", i32 2}
!23 = !{!"branch_weights", i32 1000, i32 1}
!24 = distinct !{!24, !34}
!25 = distinct !{!25, !34}
!26 = distinct !{!26, !34}
!27 = distinct !{!27, !34}
!28 = distinct !{!28, !34}
!29 = distinct !{!29, !34}
!30 = distinct !{!30, !34}
!31 = distinct !{!31, !34}
!32 = distinct !{!32, !34, !37}
!33 = distinct !{!33, !34, !37}
!34 = !{!"llvm.loop.align", i32 32}
!35 = !{!"llvm.loop.vectorize.width", i32 1}
!36 = !{!"llvm.loop.interleave.count", i32 4}
!37 = !{!"llvm.loop.unroll.count", i32 2}
!38 = !{!"branch_weights", i32 1000, i32 1}
!39 = distinct !{!39, !50}
!40 = distinct !{!40, !50}
!41 = distinct !{!41, !50}
!42 = distinct !{!42, !50}
!43 = distinct !{!43, !50}
!44 = distinct !{!44, !50}
!45 = distinct !{!45, !50}
!46 = distinct !{!46, !50}
!47 = distinct !{!47, !50}
!48 = distinct !{!48, !50}
!49 = distinct !{!49, !50}
!50 = !{!"llvm.loop.align", i32 32}
!51 = !{!"llvm.loop.vectorize.width", i32 1}
!52 = !{!"llvm.loop.interleave.count", i32 4}
!53 = !{!"llvm.loop.unroll.count", i32 2}
!54 = !{!"branch_weights", i32 1000, i32 1}
!55 = distinct !{!55, !57}
!56 = distinct !{!56, !57}
!57 = !{!"llvm.loop.align", i32 32}
!58 = !{!"llvm.loop.vectorize.width", i32 1}
!59 = !{!"llvm.loop.interleave.count", i32 4}
!60 = !{!"llvm.loop.unroll.count", i32 2}
!61 = !{!"branch_weights", i32 1000, i32 1}
!62 = distinct !{!62, !63}
!63 = !{!"llvm.loop.align", i32 32}
!64 = !{!"llvm.loop.vectorize.width", i32 1}
!65 = !{!"llvm.loop.interleave.count", i32 4}
!66 = !{!"llvm.loop.unroll.count", i32 2}
!67 = !{!"branch_weights", i32 1000, i32 1}
