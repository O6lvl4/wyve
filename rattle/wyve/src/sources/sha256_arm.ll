
; Blocks of 64 bytes for SHA-256, by the instructions that an Arm has for it. The result is how many were done: 0 if this processor has none.
; What is left is for `Checksums.wyv`, which says what the sum is.
define internal i64 @wyve_sha256(ptr nocapture %0, i64 %1, ptr nocapture readonly %2, i64 %3) nounwind "target-features"="+neon" {
  %5 = tail call i32 @wyve_arm_has(i32 6) nounwind
  %6 = icmp eq i32 %5, 0
  br i1 %6, label %9, label %7

7:
  %8 = lshr i64 %3, 6
  tail call fastcc void @wyve_sha256_blocks(ptr %0, ptr %2, i64 %8) nounwind
  br label %9

9:
  %10 = phi i64 [ %8, %7 ], [ 0, %4 ]
  ret i64 %10
}

define internal fastcc void @wyve_sha256_blocks(ptr nocapture %0, ptr nocapture readonly %1, i64 %2) nounwind noinline "target-features"="+neon,+sha2" {
  %4 = load <4 x i32>, ptr %0, align 4
  %5 = getelementptr inbounds i32, ptr %0, i64 4
  %6 = load <4 x i32>, ptr %5, align 4
  %7 = icmp eq i64 %2, 0
  br i1 %7, label %105, label %8

8:
  %9 = phi ptr [ %103, %8 ], [ %1, %3 ]
  %10 = phi i64 [ %102, %8 ], [ %2, %3 ]
  %11 = phi <4 x i32> [ %100, %8 ], [ %4, %3 ]
  %12 = phi <4 x i32> [ %101, %8 ], [ %6, %3 ]
  %13 = load <16 x i8>, ptr %9, align 1
  %14 = shufflevector <16 x i8> %13, <16 x i8> poison, <16 x i32> <i32 3, i32 2, i32 1, i32 0, i32 7, i32 6, i32 5, i32 4, i32 11, i32 10, i32 9, i32 8, i32 15, i32 14, i32 13, i32 12>
  %15 = bitcast <16 x i8> %14 to <4 x i32>
  %16 = getelementptr inbounds i8, ptr %9, i64 16
  %17 = load <16 x i8>, ptr %16, align 1
  %18 = shufflevector <16 x i8> %17, <16 x i8> poison, <16 x i32> <i32 3, i32 2, i32 1, i32 0, i32 7, i32 6, i32 5, i32 4, i32 11, i32 10, i32 9, i32 8, i32 15, i32 14, i32 13, i32 12>
  %19 = bitcast <16 x i8> %18 to <4 x i32>
  %20 = getelementptr inbounds i8, ptr %9, i64 32
  %21 = load <16 x i8>, ptr %20, align 1
  %22 = shufflevector <16 x i8> %21, <16 x i8> poison, <16 x i32> <i32 3, i32 2, i32 1, i32 0, i32 7, i32 6, i32 5, i32 4, i32 11, i32 10, i32 9, i32 8, i32 15, i32 14, i32 13, i32 12>
  %23 = bitcast <16 x i8> %22 to <4 x i32>
  %24 = getelementptr inbounds i8, ptr %9, i64 48
  %25 = load <16 x i8>, ptr %24, align 1
  %26 = shufflevector <16 x i8> %25, <16 x i8> poison, <16 x i32> <i32 3, i32 2, i32 1, i32 0, i32 7, i32 6, i32 5, i32 4, i32 11, i32 10, i32 9, i32 8, i32 15, i32 14, i32 13, i32 12>
  %27 = bitcast <16 x i8> %26 to <4 x i32>
  %28 = add <4 x i32> %15, <i32 1116352408, i32 1899447441, i32 -1245643825, i32 -373957723>
  %29 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %11, <4 x i32> %12, <4 x i32> %28)
  %30 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %12, <4 x i32> %11, <4 x i32> %28)
  %31 = add <4 x i32> %19, <i32 961987163, i32 1508970993, i32 -1841331548, i32 -1424204075>
  %32 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %29, <4 x i32> %30, <4 x i32> %31)
  %33 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %30, <4 x i32> %29, <4 x i32> %31)
  %34 = add <4 x i32> %23, <i32 -670586216, i32 310598401, i32 607225278, i32 1426881987>
  %35 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %32, <4 x i32> %33, <4 x i32> %34)
  %36 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %33, <4 x i32> %32, <4 x i32> %34)
  %37 = add <4 x i32> %27, <i32 1925078388, i32 -2132889090, i32 -1680079193, i32 -1046744716>
  %38 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %35, <4 x i32> %36, <4 x i32> %37)
  %39 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %36, <4 x i32> %35, <4 x i32> %37)
  %40 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %15, <4 x i32> %19)
  %41 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %40, <4 x i32> %23, <4 x i32> %27)
  %42 = add <4 x i32> %41, <i32 -459576895, i32 -272742522, i32 264347078, i32 604807628>
  %43 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %38, <4 x i32> %39, <4 x i32> %42)
  %44 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %39, <4 x i32> %38, <4 x i32> %42)
  %45 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %19, <4 x i32> %23)
  %46 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %45, <4 x i32> %27, <4 x i32> %41)
  %47 = add <4 x i32> %46, <i32 770255983, i32 1249150122, i32 1555081692, i32 1996064986>
  %48 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %43, <4 x i32> %44, <4 x i32> %47)
  %49 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %44, <4 x i32> %43, <4 x i32> %47)
  %50 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %23, <4 x i32> %27)
  %51 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %50, <4 x i32> %41, <4 x i32> %46)
  %52 = add <4 x i32> %51, <i32 -1740746414, i32 -1473132947, i32 -1341970488, i32 -1084653625>
  %53 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %48, <4 x i32> %49, <4 x i32> %52)
  %54 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %49, <4 x i32> %48, <4 x i32> %52)
  %55 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %27, <4 x i32> %41)
  %56 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %55, <4 x i32> %46, <4 x i32> %51)
  %57 = add <4 x i32> %56, <i32 -958395405, i32 -710438585, i32 113926993, i32 338241895>
  %58 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %53, <4 x i32> %54, <4 x i32> %57)
  %59 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %54, <4 x i32> %53, <4 x i32> %57)
  %60 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %41, <4 x i32> %46)
  %61 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %60, <4 x i32> %51, <4 x i32> %56)
  %62 = add <4 x i32> %61, <i32 666307205, i32 773529912, i32 1294757372, i32 1396182291>
  %63 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %58, <4 x i32> %59, <4 x i32> %62)
  %64 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %59, <4 x i32> %58, <4 x i32> %62)
  %65 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %46, <4 x i32> %51)
  %66 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %65, <4 x i32> %56, <4 x i32> %61)
  %67 = add <4 x i32> %66, <i32 1695183700, i32 1986661051, i32 -2117940946, i32 -1838011259>
  %68 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %63, <4 x i32> %64, <4 x i32> %67)
  %69 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %64, <4 x i32> %63, <4 x i32> %67)
  %70 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %51, <4 x i32> %56)
  %71 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %70, <4 x i32> %61, <4 x i32> %66)
  %72 = add <4 x i32> %71, <i32 -1564481375, i32 -1474664885, i32 -1035236496, i32 -949202525>
  %73 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %68, <4 x i32> %69, <4 x i32> %72)
  %74 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %69, <4 x i32> %68, <4 x i32> %72)
  %75 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %56, <4 x i32> %61)
  %76 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %75, <4 x i32> %66, <4 x i32> %71)
  %77 = add <4 x i32> %76, <i32 -778901479, i32 -694614492, i32 -200395387, i32 275423344>
  %78 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %73, <4 x i32> %74, <4 x i32> %77)
  %79 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %74, <4 x i32> %73, <4 x i32> %77)
  %80 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %61, <4 x i32> %66)
  %81 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %80, <4 x i32> %71, <4 x i32> %76)
  %82 = add <4 x i32> %81, <i32 430227734, i32 506948616, i32 659060556, i32 883997877>
  %83 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %78, <4 x i32> %79, <4 x i32> %82)
  %84 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %79, <4 x i32> %78, <4 x i32> %82)
  %85 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %66, <4 x i32> %71)
  %86 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %85, <4 x i32> %76, <4 x i32> %81)
  %87 = add <4 x i32> %86, <i32 958139571, i32 1322822218, i32 1537002063, i32 1747873779>
  %88 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %83, <4 x i32> %84, <4 x i32> %87)
  %89 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %84, <4 x i32> %83, <4 x i32> %87)
  %90 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %71, <4 x i32> %76)
  %91 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %90, <4 x i32> %81, <4 x i32> %86)
  %92 = add <4 x i32> %91, <i32 1955562222, i32 2024104815, i32 -2067236844, i32 -1933114872>
  %93 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %88, <4 x i32> %89, <4 x i32> %92)
  %94 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %89, <4 x i32> %88, <4 x i32> %92)
  %95 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32> %76, <4 x i32> %81)
  %96 = tail call <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32> %95, <4 x i32> %86, <4 x i32> %91)
  %97 = add <4 x i32> %96, <i32 -1866530822, i32 -1538233109, i32 -1090935817, i32 -965641998>
  %98 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32> %93, <4 x i32> %94, <4 x i32> %97)
  %99 = tail call <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32> %94, <4 x i32> %93, <4 x i32> %97)
  %100 = add <4 x i32> %98, %11
  %101 = add <4 x i32> %99, %12
  %102 = add nsw i64 %10, -1
  %103 = getelementptr inbounds i8, ptr %9, i64 64
  %104 = icmp eq i64 %102, 0
  br i1 %104, label %105, label %8

105:
  %106 = phi <4 x i32> [ %6, %3 ], [ %101, %8 ]
  %107 = phi <4 x i32> [ %4, %3 ], [ %100, %8 ]
  store <4 x i32> %107, ptr %0, align 4
  store <4 x i32> %106, ptr %5, align 4
  ret void
}


declare <4 x i32> @llvm.aarch64.crypto.sha256h(<4 x i32>, <4 x i32>, <4 x i32>) nounwind

declare <4 x i32> @llvm.aarch64.crypto.sha256h2(<4 x i32>, <4 x i32>, <4 x i32>) nounwind

declare <4 x i32> @llvm.aarch64.crypto.sha256su1(<4 x i32>, <4 x i32>, <4 x i32>) nounwind

declare <4 x i32> @llvm.aarch64.crypto.sha256su0(<4 x i32>, <4 x i32>) nounwind
