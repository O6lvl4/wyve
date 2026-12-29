declare void @llvm.trap()
declare {i64, i1} @llvm.sadd.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.ssub.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.smul.with.overflow.i64(i64, i64)
define i64 @before(ptr %list.bytes, i64 %list.length) nounwind {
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
  %.r6.0 = load i64, ptr %.s.i64.i
  %.o6.1 = icmp uge i64 %.r6.0, %list.length
  br i1 %.o6.1, label %.trap, label %.go6.1
.go6.1:
  %.p6.1 = getelementptr inbounds i8, ptr %list.bytes, i64 %.r6.0
  %.r6.1 = load i8, ptr %.p6.1, align 1
  store i8 %.r6.1, ptr %.s.i8.c
  br label %.L8
.L8:
  %.r8.0 = load i8, ptr %.s.i8.c
  %.r8.1 = icmp eq i8 %.r8.0, 44
  br i1 %.r8.1, label %.L9, label %.L10
.L9:
  %.r9.0 = load i64, ptr %.s.long.sum
  %.r9.1 = load i64, ptr %.s.long.value
  %.w9.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r9.0, i64 %.r9.1)
  %.o9.2 = extractvalue {i64, i1} %.w9.2, 1
  br i1 %.o9.2, label %.trap, label %.go9.2
.go9.2:
  %.r9.2 = extractvalue {i64, i1} %.w9.2, 0
  store i64 %.r9.2, ptr %.s.long.sum
  br label %.L11
.L11:
  store i64 0, ptr %.s.long.value
  br label %.L7
.L10:
  %.r10.0 = load i64, ptr %.s.long.value
  %.o10.1 = icmp uge i64 48, 64
  br i1 %.o10.1, label %.trap, label %.go10.1
.go10.1:
  %.r10.1 = ashr i64 %.r10.0, 48
  %.r10.2 = icmp eq i64 %.r10.1, 0
  br i1 %.r10.2, label %.L12, label %.L13, !prof !29
.L12:
  %.r12.0 = load i64, ptr %.s.long.value
  %.r12.1 = mul i64 %.r12.0, 10
  %.r12.2 = load i8, ptr %.s.i8.c
  %.r12.3 = zext i8 %.r12.2 to i64
  %.r12.4 = add i64 %.r12.1, %.r12.3
  %.r12.5 = sub i64 %.r12.4, 48
  store i64 %.r12.5, ptr %.s.long.value
  br label %.L7
.L13:
  %.r13.0 = load i64, ptr %.s.long.value
  %.w13.1 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %.r13.0, i64 10)
  %.o13.1 = extractvalue {i64, i1} %.w13.1, 1
  br i1 %.o13.1, label %.trap, label %.go13.1
.go13.1:
  %.r13.1 = extractvalue {i64, i1} %.w13.1, 0
  %.r13.2 = load i8, ptr %.s.i8.c
  %.r13.3 = zext i8 %.r13.2 to i64
  %.w13.4 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r13.1, i64 %.r13.3)
  %.o13.4 = extractvalue {i64, i1} %.w13.4, 1
  br i1 %.o13.4, label %.trap, label %.go13.4
.go13.4:
  %.r13.4 = extractvalue {i64, i1} %.w13.4, 0
  %.w13.5 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %.r13.4, i64 48)
  %.o13.5 = extractvalue {i64, i1} %.w13.5, 1
  br i1 %.o13.5, label %.trap, label %.go13.5
.go13.5:
  %.r13.5 = extractvalue {i64, i1} %.w13.5, 0
  store i64 %.r13.5, ptr %.s.long.value
  br label %.L7
.L7:
  %.r7.0 = load i64, ptr %.s.i64.i
  %.r7.1 = add i64 %.r7.0, 1
  store i64 %.r7.1, ptr %.s.i64.i
  br label %.L5, !llvm.loop !24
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
!24 = distinct !{!24, !25, !28}
!25 = !{!"llvm.loop.align", i32 32}
!26 = !{!"llvm.loop.vectorize.width", i32 1}
!27 = !{!"llvm.loop.interleave.count", i32 4}
!28 = !{!"llvm.loop.unroll.count", i32 2}
!29 = !{!"branch_weights", i32 1000, i32 1}
!30 = distinct !{!30, !41}
!31 = distinct !{!31, !41}
!32 = distinct !{!32, !41}
!33 = distinct !{!33, !41}
!34 = distinct !{!34, !41}
!35 = distinct !{!35, !41}
!36 = distinct !{!36, !41}
!37 = distinct !{!37, !41}
!38 = distinct !{!38, !41}
!39 = distinct !{!39, !41}
!40 = distinct !{!40, !41}
!41 = !{!"llvm.loop.align", i32 32}
!42 = !{!"llvm.loop.vectorize.width", i32 1}
!43 = !{!"llvm.loop.interleave.count", i32 4}
!44 = !{!"llvm.loop.unroll.count", i32 2}
!45 = !{!"branch_weights", i32 1000, i32 1}
!46 = distinct !{!46, !48}
!47 = distinct !{!47, !48}
!48 = !{!"llvm.loop.align", i32 32}
!49 = !{!"llvm.loop.vectorize.width", i32 1}
!50 = !{!"llvm.loop.interleave.count", i32 4}
!51 = !{!"llvm.loop.unroll.count", i32 2}
!52 = !{!"branch_weights", i32 1000, i32 1}
!53 = distinct !{!53, !54}
!54 = !{!"llvm.loop.align", i32 32}
!55 = !{!"llvm.loop.vectorize.width", i32 1}
!56 = !{!"llvm.loop.interleave.count", i32 4}
!57 = !{!"llvm.loop.unroll.count", i32 2}
!58 = !{!"branch_weights", i32 1000, i32 1}
