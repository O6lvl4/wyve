define i64 @fib_5(i32 %n) nounwind {
.entry:
  %.s.i32.n = alloca i32
  %.s.long..c0 = alloca i64
  %.s.long..c1 = alloca i64
  store i32 %n, ptr %.s.i32.n
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..c1
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.r0.0 = load i32, ptr %.s.i32.n
  %.r0.1 = icmp slt i32 %.r0.0, 2
  br i1 %.r0.1, label %.L3, label %.L4
.L3:
  %.r3.0 = load i32, ptr %.s.i32.n
  %.r3.1 = sext i32 %.r3.0 to i64
  ret i64 %.r3.1
.L4:
  br label %.L2
.L2:
  %.r2.0 = load i32, ptr %.s.i32.n
  %.w2.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r2.0, i32 1)
  %.o2.1 = extractvalue {i32, i1} %.w2.1, 1
  br i1 %.o2.1, label %.trap, label %.go2.1
.go2.1:
  %.r2.1 = extractvalue {i32, i1} %.w2.1, 0
  %.v2 = call i64 @fib_5.again(i32 %.r2.1)
  store i64 %.v2, ptr %.s.long..c0
  br label %.L5
.L5:
  %.r5.0 = load i32, ptr %.s.i32.n
  %.w5.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r5.0, i32 2)
  %.o5.1 = extractvalue {i32, i1} %.w5.1, 1
  br i1 %.o5.1, label %.trap, label %.go5.1
.go5.1:
  %.r5.1 = extractvalue {i32, i1} %.w5.1, 0
  %.v5 = call i64 @fib_5.again(i32 %.r5.1)
  store i64 %.v5, ptr %.s.long..c1
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.long..c0
  %.r6.1 = load i64, ptr %.s.long..c1
  %.w6.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r6.0, i64 %.r6.1)
  %.o6.2 = extractvalue {i64, i1} %.w6.2, 1
  br i1 %.o6.2, label %.trap, label %.go6.2
.go6.2:
  %.r6.2 = extractvalue {i64, i1} %.w6.2, 0
  ret i64 %.r6.2
.trap:
  call void @llvm.trap()
  unreachable
}
define private i64 @fib_5.again(i32 %n) alwaysinline nounwind {
.entry:
  %.s.i32.n = alloca i32
  %.s.long..c0 = alloca i64
  %.s.long..c1 = alloca i64
  store i32 %n, ptr %.s.i32.n
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..c1
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.r0.0 = load i32, ptr %.s.i32.n
  %.r0.1 = icmp slt i32 %.r0.0, 2
  br i1 %.r0.1, label %.L3, label %.L4
.L3:
  %.r3.0 = load i32, ptr %.s.i32.n
  %.r3.1 = sext i32 %.r3.0 to i64
  ret i64 %.r3.1
.L4:
  br label %.L2
.L2:
  %.r2.0 = load i32, ptr %.s.i32.n
  %.w2.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r2.0, i32 1)
  %.o2.1 = extractvalue {i32, i1} %.w2.1, 1
  br i1 %.o2.1, label %.trap, label %.go2.1
.go2.1:
  %.r2.1 = extractvalue {i32, i1} %.w2.1, 0
  %.v2 = call i64 @fib_5.m1(i32 %.r2.1)
  store i64 %.v2, ptr %.s.long..c0
  br label %.L5
.L5:
  %.r5.0 = load i32, ptr %.s.i32.n
  %.w5.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r5.0, i32 2)
  %.o5.1 = extractvalue {i32, i1} %.w5.1, 1
  br i1 %.o5.1, label %.trap, label %.go5.1
.go5.1:
  %.r5.1 = extractvalue {i32, i1} %.w5.1, 0
  %.v5 = call i64 @fib_5.m1(i32 %.r5.1)
  store i64 %.v5, ptr %.s.long..c1
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.long..c0
  %.r6.1 = load i64, ptr %.s.long..c1
  %.w6.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r6.0, i64 %.r6.1)
  %.o6.2 = extractvalue {i64, i1} %.w6.2, 1
  br i1 %.o6.2, label %.trap, label %.go6.2
.go6.2:
  %.r6.2 = extractvalue {i64, i1} %.w6.2, 0
  ret i64 %.r6.2
.trap:
  call void @llvm.trap()
  unreachable
}
define private i64 @fib_5.m1(i32 %n) alwaysinline nounwind {
.entry:
  %.s.i32.n = alloca i32
  %.s.long..c0 = alloca i64
  %.s.long..c1 = alloca i64
  store i32 %n, ptr %.s.i32.n
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..c1
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.r0.0 = load i32, ptr %.s.i32.n
  %.r0.1 = icmp slt i32 %.r0.0, 2
  br i1 %.r0.1, label %.L3, label %.L4
.L3:
  %.r3.0 = load i32, ptr %.s.i32.n
  %.r3.1 = sext i32 %.r3.0 to i64
  ret i64 %.r3.1
.L4:
  br label %.L2
.L2:
  %.r2.0 = load i32, ptr %.s.i32.n
  %.w2.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r2.0, i32 1)
  %.o2.1 = extractvalue {i32, i1} %.w2.1, 1
  br i1 %.o2.1, label %.trap, label %.go2.1
.go2.1:
  %.r2.1 = extractvalue {i32, i1} %.w2.1, 0
  %.v2 = call i64 @fib_5.m2(i32 %.r2.1)
  store i64 %.v2, ptr %.s.long..c0
  br label %.L5
.L5:
  %.r5.0 = load i32, ptr %.s.i32.n
  %.w5.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r5.0, i32 2)
  %.o5.1 = extractvalue {i32, i1} %.w5.1, 1
  br i1 %.o5.1, label %.trap, label %.go5.1
.go5.1:
  %.r5.1 = extractvalue {i32, i1} %.w5.1, 0
  %.v5 = call i64 @fib_5.m2(i32 %.r5.1)
  store i64 %.v5, ptr %.s.long..c1
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.long..c0
  %.r6.1 = load i64, ptr %.s.long..c1
  %.w6.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r6.0, i64 %.r6.1)
  %.o6.2 = extractvalue {i64, i1} %.w6.2, 1
  br i1 %.o6.2, label %.trap, label %.go6.2
.go6.2:
  %.r6.2 = extractvalue {i64, i1} %.w6.2, 0
  ret i64 %.r6.2
.trap:
  call void @llvm.trap()
  unreachable
}
define private i64 @fib_5.m2(i32 %n) alwaysinline nounwind {
.entry:
  %.s.i32.n = alloca i32
  %.s.long..c0 = alloca i64
  %.s.long..c1 = alloca i64
  store i32 %n, ptr %.s.i32.n
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..c1
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.r0.0 = load i32, ptr %.s.i32.n
  %.r0.1 = icmp slt i32 %.r0.0, 2
  br i1 %.r0.1, label %.L3, label %.L4
.L3:
  %.r3.0 = load i32, ptr %.s.i32.n
  %.r3.1 = sext i32 %.r3.0 to i64
  ret i64 %.r3.1
.L4:
  br label %.L2
.L2:
  %.r2.0 = load i32, ptr %.s.i32.n
  %.w2.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r2.0, i32 1)
  %.o2.1 = extractvalue {i32, i1} %.w2.1, 1
  br i1 %.o2.1, label %.trap, label %.go2.1
.go2.1:
  %.r2.1 = extractvalue {i32, i1} %.w2.1, 0
  %.v2 = call i64 @fib_5.m3(i32 %.r2.1)
  store i64 %.v2, ptr %.s.long..c0
  br label %.L5
.L5:
  %.r5.0 = load i32, ptr %.s.i32.n
  %.w5.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r5.0, i32 2)
  %.o5.1 = extractvalue {i32, i1} %.w5.1, 1
  br i1 %.o5.1, label %.trap, label %.go5.1
.go5.1:
  %.r5.1 = extractvalue {i32, i1} %.w5.1, 0
  %.v5 = call i64 @fib_5.m3(i32 %.r5.1)
  store i64 %.v5, ptr %.s.long..c1
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.long..c0
  %.r6.1 = load i64, ptr %.s.long..c1
  %.w6.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r6.0, i64 %.r6.1)
  %.o6.2 = extractvalue {i64, i1} %.w6.2, 1
  br i1 %.o6.2, label %.trap, label %.go6.2
.go6.2:
  %.r6.2 = extractvalue {i64, i1} %.w6.2, 0
  ret i64 %.r6.2
.trap:
  call void @llvm.trap()
  unreachable
}
define private i64 @fib_5.m3(i32 %n) alwaysinline nounwind {
.entry:
  %.s.i32.n = alloca i32
  %.s.long..c0 = alloca i64
  %.s.long..c1 = alloca i64
  store i32 %n, ptr %.s.i32.n
  store i64 0, ptr %.s.long..c0
  store i64 0, ptr %.s.long..c1
  br label %.L0
.L1:
  br label %.trap
.L0:
  %.r0.0 = load i32, ptr %.s.i32.n
  %.r0.1 = icmp slt i32 %.r0.0, 2
  br i1 %.r0.1, label %.L3, label %.L4
.L3:
  %.r3.0 = load i32, ptr %.s.i32.n
  %.r3.1 = sext i32 %.r3.0 to i64
  ret i64 %.r3.1
.L4:
  br label %.L2
.L2:
  %.r2.0 = load i32, ptr %.s.i32.n
  %.w2.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r2.0, i32 1)
  %.o2.1 = extractvalue {i32, i1} %.w2.1, 1
  br i1 %.o2.1, label %.trap, label %.go2.1
.go2.1:
  %.r2.1 = extractvalue {i32, i1} %.w2.1, 0
  %.v2 = call i64 @fib_5(i32 %.r2.1)
  store i64 %.v2, ptr %.s.long..c0
  br label %.L5
.L5:
  %.r5.0 = load i32, ptr %.s.i32.n
  %.w5.1 = call {i32, i1} @llvm.ssub.with.overflow.i32(i32 %.r5.0, i32 2)
  %.o5.1 = extractvalue {i32, i1} %.w5.1, 1
  br i1 %.o5.1, label %.trap, label %.go5.1
.go5.1:
  %.r5.1 = extractvalue {i32, i1} %.w5.1, 0
  %.v5 = call i64 @fib_5(i32 %.r5.1)
  store i64 %.v5, ptr %.s.long..c1
  br label %.L6
.L6:
  %.r6.0 = load i64, ptr %.s.long..c0
  %.r6.1 = load i64, ptr %.s.long..c1
  %.w6.2 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %.r6.0, i64 %.r6.1)
  %.o6.2 = extractvalue {i64, i1} %.w6.2, 1
  br i1 %.o6.2, label %.trap, label %.go6.2
.go6.2:
  %.r6.2 = extractvalue {i64, i1} %.w6.2, 0
  ret i64 %.r6.2
.trap:
  call void @llvm.trap()
  unreachable
}

declare void @llvm.trap()
declare void @llvm.assume(i1)
declare noalias ptr @calloc(i64, i64)
declare void @free(ptr)
declare {i64, i1} @llvm.uadd.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.sadd.with.overflow.i64(i64, i64)
declare {i32, i1} @llvm.ssub.with.overflow.i32(i32, i32)
declare {i64, i1} @llvm.ssub.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.umul.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.smul.with.overflow.i64(i64, i64)
declare i64 @llvm.cttz.i64(i64, i1 immarg)
