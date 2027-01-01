
; CRC-32C of `n` bytes, on from another sum, by the instruction that an Arm has for it: 2^32 more than the sum, or 0 if this processor has none.
; It waits for the one before, so three parts of 8 KB are worked out side by side; `times` puts zeros behind a sum as if they had been read.
; What the sum is says `Data.wyv`.
define internal i64 @wyve_crc32c_sum(i32 %0, ptr nocapture readonly %1, i64 %2) nounwind "target-features"="+neon" {
  %4 = tail call i32 @wyve_arm_has(i32 7) nounwind
  %5 = icmp eq i32 %4, 0
  br i1 %5, label %10, label %6

6:
  %7 = tail call fastcc i32 @wyve_crc32c_all(i32 %0, ptr %1, i64 %2) nounwind
  %8 = zext i32 %7 to i64
  %9 = or disjoint i64 %8, 4294967296
  br label %10

10:
  %11 = phi i64 [ %9, %6 ], [ 0, %3 ]
  ret i64 %11
}

define internal fastcc i32 @wyve_crc32c_all(i32 %0, ptr nocapture readonly %1, i64 %2) nounwind noinline "target-features"="+crc,+neon" {
  %4 = icmp ugt i64 %2, 24575
  br i1 %4, label %5, label %11

5:
  %6 = phi i32 [ %50, %48 ], [ %0, %3 ]
  %7 = phi ptr [ %51, %48 ], [ %1, %3 ]
  %8 = phi i64 [ %52, %48 ], [ %2, %3 ]
  %9 = getelementptr inbounds i8, ptr %7, i64 8192
  %10 = getelementptr inbounds i8, ptr %7, i64 16384
  br label %54

11:
  %12 = phi i64 [ %2, %3 ], [ %52, %48 ]
  %13 = phi ptr [ %1, %3 ], [ %51, %48 ]
  %14 = phi i32 [ %0, %3 ], [ %50, %48 ]
  %15 = icmp ugt i64 %12, 7
  br i1 %15, label %75, label %70

16:
  %17 = phi i32 [ %30, %16 ], [ 0, %54 ]
  %18 = phi i32 [ %23, %16 ], [ 0, %54 ]
  %19 = phi i32 [ %29, %16 ], [ -1085975959, %54 ]
  %20 = phi i32 [ %24, %16 ], [ %65, %54 ]
  %21 = icmp slt i32 %20, 0
  %22 = select i1 %21, i32 %19, i32 0
  %23 = xor i32 %22, %18
  %24 = shl i32 %20, 1
  %25 = lshr i32 %19, 1
  %26 = and i32 %19, 1
  %27 = icmp eq i32 %26, 0
  %28 = select i1 %27, i32 0, i32 -2097792136
  %29 = xor i32 %28, %25
  %30 = add nuw nsw i32 %17, 1
  %31 = icmp eq i32 %30, 32
  br i1 %31, label %32, label %16

32:
  %33 = phi i32 [ %46, %32 ], [ 0, %16 ]
  %34 = phi i32 [ %39, %32 ], [ 0, %16 ]
  %35 = phi i32 [ %45, %32 ], [ 675681636, %16 ]
  %36 = phi i32 [ %40, %32 ], [ %66, %16 ]
  %37 = icmp slt i32 %36, 0
  %38 = select i1 %37, i32 %35, i32 0
  %39 = xor i32 %38, %34
  %40 = shl i32 %36, 1
  %41 = lshr i32 %35, 1
  %42 = and i32 %35, 1
  %43 = icmp eq i32 %42, 0
  %44 = select i1 %43, i32 0, i32 -2097792136
  %45 = xor i32 %44, %41
  %46 = add nuw nsw i32 %33, 1
  %47 = icmp eq i32 %46, 32
  br i1 %47, label %48, label %32

48:
  %49 = xor i32 %23, %67
  %50 = xor i32 %49, %39
  %51 = getelementptr inbounds i8, ptr %7, i64 24576
  %52 = add i64 %8, -24576
  %53 = icmp ugt i64 %52, 24575
  br i1 %53, label %5, label %11

54:
  %55 = phi i32 [ %6, %5 ], [ %65, %54 ]
  %56 = phi i64 [ 0, %5 ], [ %68, %54 ]
  %57 = phi i32 [ 0, %5 ], [ %67, %54 ]
  %58 = phi i32 [ 0, %5 ], [ %66, %54 ]
  %59 = getelementptr inbounds i8, ptr %7, i64 %56
  %60 = load i64, ptr %59, align 1
  %61 = getelementptr inbounds i8, ptr %9, i64 %56
  %62 = load i64, ptr %61, align 1
  %63 = getelementptr inbounds i8, ptr %10, i64 %56
  %64 = load i64, ptr %63, align 1
  %65 = tail call i32 @llvm.aarch64.crc32cx(i32 %55, i64 %60)
  %66 = tail call i32 @llvm.aarch64.crc32cx(i32 %58, i64 %62)
  %67 = tail call i32 @llvm.aarch64.crc32cx(i32 %57, i64 %64)
  %68 = add nuw nsw i64 %56, 8
  %69 = icmp ult i64 %56, 8184
  br i1 %69, label %54, label %16

70:
  %71 = phi i64 [ %12, %11 ], [ %82, %75 ]
  %72 = phi ptr [ %13, %11 ], [ %81, %75 ]
  %73 = phi i32 [ %14, %11 ], [ %80, %75 ]
  %74 = icmp eq i64 %71, 0
  br i1 %74, label %94, label %84

75:
  %76 = phi i32 [ %80, %75 ], [ %14, %11 ]
  %77 = phi ptr [ %81, %75 ], [ %13, %11 ]
  %78 = phi i64 [ %82, %75 ], [ %12, %11 ]
  %79 = load i64, ptr %77, align 1
  %80 = tail call i32 @llvm.aarch64.crc32cx(i32 %76, i64 %79)
  %81 = getelementptr inbounds i8, ptr %77, i64 8
  %82 = add nsw i64 %78, -8
  %83 = icmp ugt i64 %82, 7
  br i1 %83, label %75, label %70

84:
  %85 = phi i32 [ %91, %84 ], [ %73, %70 ]
  %86 = phi ptr [ %88, %84 ], [ %72, %70 ]
  %87 = phi i64 [ %92, %84 ], [ %71, %70 ]
  %88 = getelementptr inbounds i8, ptr %86, i64 1
  %89 = load i8, ptr %86, align 1
  %90 = zext i8 %89 to i32
  %91 = tail call i32 @llvm.aarch64.crc32cb(i32 %85, i32 %90)
  %92 = add nsw i64 %87, -1
  %93 = icmp eq i64 %92, 0
  br i1 %93, label %94, label %84

94:
  %95 = phi i32 [ %73, %70 ], [ %91, %84 ]
  ret i32 %95
}


declare i32 @llvm.aarch64.crc32cx(i32, i64) nounwind

declare i32 @llvm.aarch64.crc32cb(i32, i32) nounwind

; The sum at `c` goes on over `n` bytes. The result is how many were done: all, or 0.
define internal i64 @wyve_crc32c(ptr %c, i64 %one, ptr %p, i64 %n) nounwind {
  %had = load i32, ptr %c
  %r = call i64 @wyve_crc32c_sum(i32 %had, ptr %p, i64 %n)
  %none = icmp eq i64 %r, 0
  br i1 %none, label %out, label %put
put:
  %sum = trunc i64 %r to i32
  store i32 %sum, ptr %c
  ret i64 %n
out:
  ret i64 0
}
