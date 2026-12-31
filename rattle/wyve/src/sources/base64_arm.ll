; Base64 by the instructions that an Arm has to look many bytes up in a table at once: bytes to letters, and letters to bytes.
; `t` has room for `m`. The result is how many of the `n` it did, 0 if this processor has none of them. What is left, and what to say to a letter
; that is none, is for `Data.wyv`.
@wyve_base64_letters = internal constant [64 x i8] c"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", align 1
@wyve_base64_low = internal constant [64 x i8] c"\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF\FF>\FF\FF\FF?456789:;<=\FF\FF\FF\FF\FF\FF", align 1
@wyve_base64_high = internal constant [64 x i8] c"\FF\00\01\02\03\04\05\06\07\08\09\0A\0B\0C\0D\0E\0F\10\11\12\13\14\15\16\17\18\19\FF\FF\FF\FF\FF\FF\1A\1B\1C\1D\1E\1F !\22#$%&'()*+,-./0123\FF\FF\FF\FF\FF", align 1

define internal i64 @wyve_base64_to(ptr nocapture %0, i64 %1, ptr %2, i64 %3) nounwind {
  %5 = lshr i64 %1, 2
  %6 = udiv i64 %3, 3
  %7 = icmp ult i64 %5, %6
  br i1 %7, label %40, label %8

8:
  %9 = tail call { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } @llvm.aarch64.neon.ld1x4.v16i8.p0(ptr nonnull @wyve_base64_letters)
  %10 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %9, 0
  %11 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %9, 1
  %12 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %9, 2
  %13 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %9, 3
  %14 = icmp ugt i64 %3, 47
  br i1 %14, label %15, label %40

15:
  %16 = phi i64 [ %36, %15 ], [ 0, %8 ]
  %17 = phi i64 [ %37, %15 ], [ 0, %8 ]
  %18 = getelementptr inbounds i8, ptr %2, i64 %16
  %19 = tail call { <16 x i8>, <16 x i8>, <16 x i8> } @llvm.aarch64.neon.ld3.v16i8.p0(ptr %18)
  %20 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8> } %19, 0
  %21 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8> } %19, 1
  %22 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8> } %19, 2
  %23 = lshr <16 x i8> %20, <i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2>
  %24 = tail call <16 x i8> @llvm.aarch64.neon.tbl4.v16i8(<16 x i8> %10, <16 x i8> %11, <16 x i8> %12, <16 x i8> %13, <16 x i8> %23)
  %25 = lshr <16 x i8> %21, <i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4>
  %26 = tail call <16 x i8> @llvm.aarch64.neon.vsli.v16i8(<16 x i8> %25, <16 x i8> %20, i32 4)
  %27 = and <16 x i8> %26, <i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63>
  %28 = tail call <16 x i8> @llvm.aarch64.neon.tbl4.v16i8(<16 x i8> %10, <16 x i8> %11, <16 x i8> %12, <16 x i8> %13, <16 x i8> %27)
  %29 = lshr <16 x i8> %22, <i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6>
  %30 = tail call <16 x i8> @llvm.aarch64.neon.vsli.v16i8(<16 x i8> %29, <16 x i8> %21, i32 2)
  %31 = and <16 x i8> %30, <i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63>
  %32 = tail call <16 x i8> @llvm.aarch64.neon.tbl4.v16i8(<16 x i8> %10, <16 x i8> %11, <16 x i8> %12, <16 x i8> %13, <16 x i8> %31)
  %33 = and <16 x i8> %22, <i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63, i8 63>
  %34 = tail call <16 x i8> @llvm.aarch64.neon.tbl4.v16i8(<16 x i8> %10, <16 x i8> %11, <16 x i8> %12, <16 x i8> %13, <16 x i8> %33)
  %35 = getelementptr inbounds i8, ptr %0, i64 %17
  tail call void @llvm.aarch64.neon.st4.v16i8.p0(<16 x i8> %24, <16 x i8> %28, <16 x i8> %32, <16 x i8> %34, ptr %35)
  %36 = add i64 %16, 48
  %37 = add i64 %17, 64
  %38 = sub i64 %3, %36
  %39 = icmp ugt i64 %38, 47
  br i1 %39, label %15, label %40

40:
  %41 = phi i64 [ 0, %4 ], [ 0, %8 ], [ %36, %15 ]
  ret i64 %41
}

declare { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } @llvm.aarch64.neon.ld1x4.v16i8.p0(ptr) nounwind

declare { <16 x i8>, <16 x i8>, <16 x i8> } @llvm.aarch64.neon.ld3.v16i8.p0(ptr) nounwind

declare <16 x i8> @llvm.aarch64.neon.vsli.v16i8(<16 x i8>, <16 x i8>, i32) nounwind

declare void @llvm.aarch64.neon.st4.v16i8.p0(<16 x i8>, <16 x i8>, <16 x i8>, <16 x i8>, ptr nocapture) nounwind

define internal i64 @wyve_base64_from(ptr nocapture %0, i64 %1, ptr %2, i64 %3) nounwind {
  %5 = udiv i64 %1, 3
  %6 = lshr i64 %3, 2
  %7 = icmp ult i64 %5, %6
  br i1 %7, label %69, label %8

8:
  %9 = tail call { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } @llvm.aarch64.neon.ld1x4.v16i8.p0(ptr nonnull @wyve_base64_low)
  %10 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %9, 0
  %11 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %9, 1
  %12 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %9, 2
  %13 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %9, 3
  %14 = tail call { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } @llvm.aarch64.neon.ld1x4.v16i8.p0(ptr nonnull @wyve_base64_high)
  %15 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %14, 0
  %16 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %14, 1
  %17 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %14, 2
  %18 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %14, 3
  %19 = icmp ugt i64 %3, 63
  br i1 %19, label %20, label %69

20:
  %21 = phi i64 [ %65, %55 ], [ 0, %8 ]
  %22 = phi i64 [ %66, %55 ], [ 0, %8 ]
  %23 = getelementptr inbounds i8, ptr %2, i64 %21
  %24 = tail call { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } @llvm.aarch64.neon.ld4.v16i8.p0(ptr %23)
  %25 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %24, 0
  %26 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %24, 1
  %27 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %24, 2
  %28 = extractvalue { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } %24, 3
  %29 = tail call <16 x i8> @llvm.aarch64.neon.tbl4.v16i8(<16 x i8> %10, <16 x i8> %11, <16 x i8> %12, <16 x i8> %13, <16 x i8> %25)
  %30 = xor <16 x i8> %25, <i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64>
  %31 = tail call <16 x i8> @llvm.aarch64.neon.tbx4.v16i8(<16 x i8> %29, <16 x i8> %15, <16 x i8> %16, <16 x i8> %17, <16 x i8> %18, <16 x i8> %30)
  %32 = and <16 x i8> %25, <i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128>
  %33 = or <16 x i8> %31, %32
  %34 = tail call <16 x i8> @llvm.aarch64.neon.tbl4.v16i8(<16 x i8> %10, <16 x i8> %11, <16 x i8> %12, <16 x i8> %13, <16 x i8> %26)
  %35 = xor <16 x i8> %26, <i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64>
  %36 = tail call <16 x i8> @llvm.aarch64.neon.tbx4.v16i8(<16 x i8> %34, <16 x i8> %15, <16 x i8> %16, <16 x i8> %17, <16 x i8> %18, <16 x i8> %35)
  %37 = and <16 x i8> %26, <i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128>
  %38 = or <16 x i8> %36, %37
  %39 = tail call <16 x i8> @llvm.aarch64.neon.tbl4.v16i8(<16 x i8> %10, <16 x i8> %11, <16 x i8> %12, <16 x i8> %13, <16 x i8> %27)
  %40 = xor <16 x i8> %27, <i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64>
  %41 = tail call <16 x i8> @llvm.aarch64.neon.tbx4.v16i8(<16 x i8> %39, <16 x i8> %15, <16 x i8> %16, <16 x i8> %17, <16 x i8> %18, <16 x i8> %40)
  %42 = and <16 x i8> %27, <i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128>
  %43 = or <16 x i8> %41, %42
  %44 = tail call <16 x i8> @llvm.aarch64.neon.tbl4.v16i8(<16 x i8> %10, <16 x i8> %11, <16 x i8> %12, <16 x i8> %13, <16 x i8> %28)
  %45 = xor <16 x i8> %28, <i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64, i8 64>
  %46 = tail call <16 x i8> @llvm.aarch64.neon.tbx4.v16i8(<16 x i8> %44, <16 x i8> %15, <16 x i8> %16, <16 x i8> %17, <16 x i8> %18, <16 x i8> %45)
  %47 = and <16 x i8> %28, <i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128, i8 -128>
  %48 = or <16 x i8> %46, %47
  %49 = or <16 x i8> %33, %38
  %50 = or <16 x i8> %49, %43
  %51 = or <16 x i8> %50, %48
  %52 = tail call i32 @llvm.aarch64.neon.umaxv.i32.v16i8(<16 x i8> %51)
  %53 = and i32 %52, 192
  %54 = icmp eq i32 %53, 0
  br i1 %54, label %55, label %69

55:
  %56 = shl <16 x i8> %31, <i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2>
  %57 = lshr <16 x i8> %38, <i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4>
  %58 = or <16 x i8> %57, %56
  %59 = shl <16 x i8> %36, <i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4, i8 4>
  %60 = lshr <16 x i8> %43, <i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2, i8 2>
  %61 = or <16 x i8> %60, %59
  %62 = shl <16 x i8> %41, <i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6, i8 6>
  %63 = or <16 x i8> %48, %62
  %64 = getelementptr inbounds i8, ptr %0, i64 %22
  tail call void @llvm.aarch64.neon.st3.v16i8.p0(<16 x i8> %58, <16 x i8> %61, <16 x i8> %63, ptr %64)
  %65 = add i64 %21, 64
  %66 = add nuw i64 %22, 48
  %67 = sub i64 %3, %65
  %68 = icmp ugt i64 %67, 63
  br i1 %68, label %20, label %69

69:
  %70 = phi i64 [ 0, %4 ], [ 0, %8 ], [ %65, %55 ], [ %21, %20 ]
  ret i64 %70
}

declare { <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8> } @llvm.aarch64.neon.ld4.v16i8.p0(ptr) nounwind

declare void @llvm.aarch64.neon.st3.v16i8.p0(<16 x i8>, <16 x i8>, <16 x i8>, ptr nocapture) nounwind

declare <16 x i8> @llvm.aarch64.neon.tbl4.v16i8(<16 x i8>, <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8>) nounwind

declare <16 x i8> @llvm.aarch64.neon.tbx4.v16i8(<16 x i8>, <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8>, <16 x i8>) nounwind

declare i32 @llvm.aarch64.neon.umaxv.i32.v16i8(<16 x i8>) nounwind
