
; Blocks of 64 bytes for SHA-256, by the instructions that an x86 has for it. The result is how many were done: 0 if this processor has none.
; What is left is for `Checksums.wyv`, which says what the sum is.
@wyve_sha256_said = internal global i32 0, align 4

define internal i64 @wyve_sha256(ptr nocapture %0, i64 %1, ptr nocapture readonly %2, i64 %3) nounwind {
  %5 = load atomic i32, ptr @wyve_sha256_said monotonic, align 4
  %6 = icmp eq i32 %5, 0
  br i1 %6, label %7, label %11

7:
  %8 = tail call fastcc i32 @wyve_sha256_asks() nounwind
  %9 = icmp eq i32 %8, 0
  %10 = select i1 %9, i32 1, i32 2
  store atomic i32 %10, ptr @wyve_sha256_said monotonic, align 4
  br label %11

11:
  %12 = phi i32 [ %5, %4 ], [ %10, %7 ]
  %13 = icmp eq i32 %12, 2
  br i1 %13, label %14, label %16

14:
  %15 = lshr i64 %3, 6
  tail call fastcc void @wyve_sha256_blocks(ptr %0, ptr %2, i64 %15) nounwind
  br label %16

16:
  %17 = phi i64 [ %15, %14 ], [ 0, %11 ]
  ret i64 %17
}

define internal fastcc void @wyve_sha256_blocks(ptr nocapture %0, ptr nocapture readonly %1, i64 %2) nounwind noinline "target-features"="+sha,+sse4.1,+ssse3" {
  %4 = load <4 x i32>, ptr %0, align 1
  %5 = getelementptr inbounds i32, ptr %0, i64 4
  %6 = load <4 x i32>, ptr %5, align 1
  %7 = shufflevector <4 x i32> %4, <4 x i32> poison, <4 x i32> <i32 1, i32 0, i32 3, i32 2>
  %8 = shufflevector <4 x i32> %6, <4 x i32> poison, <4 x i32> <i32 3, i32 2, i32 1, i32 0>
  %9 = bitcast <4 x i32> %7 to <16 x i8>
  %10 = bitcast <4 x i32> %8 to <16 x i8>
  %11 = shufflevector <16 x i8> %10, <16 x i8> %9, <16 x i32> <i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19, i32 20, i32 21, i32 22, i32 23>
  %12 = bitcast <4 x i32> %8 to <8 x i16>
  %13 = bitcast <4 x i32> %7 to <8 x i16>
  %14 = shufflevector <8 x i16> %12, <8 x i16> %13, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 12, i32 13, i32 14, i32 15>
  %15 = bitcast <8 x i16> %14 to <4 x i32>
  %16 = bitcast <16 x i8> %11 to <4 x i32>
  %17 = icmp eq i64 %2, 0
  br i1 %17, label %178, label %18

18:
  %19 = phi ptr [ %176, %18 ], [ %1, %3 ]
  %20 = phi i64 [ %175, %18 ], [ %2, %3 ]
  %21 = phi <4 x i32> [ %173, %18 ], [ %16, %3 ]
  %22 = phi <4 x i32> [ %174, %18 ], [ %15, %3 ]
  %23 = load <16 x i8>, ptr %19, align 1
  %24 = shufflevector <16 x i8> %23, <16 x i8> poison, <16 x i32> <i32 3, i32 2, i32 1, i32 0, i32 7, i32 6, i32 5, i32 4, i32 11, i32 10, i32 9, i32 8, i32 15, i32 14, i32 13, i32 12>
  %25 = getelementptr inbounds i8, ptr %19, i64 16
  %26 = load <16 x i8>, ptr %25, align 1
  %27 = shufflevector <16 x i8> %26, <16 x i8> poison, <16 x i32> <i32 3, i32 2, i32 1, i32 0, i32 7, i32 6, i32 5, i32 4, i32 11, i32 10, i32 9, i32 8, i32 15, i32 14, i32 13, i32 12>
  %28 = getelementptr inbounds i8, ptr %19, i64 32
  %29 = load <16 x i8>, ptr %28, align 1
  %30 = shufflevector <16 x i8> %29, <16 x i8> poison, <16 x i32> <i32 3, i32 2, i32 1, i32 0, i32 7, i32 6, i32 5, i32 4, i32 11, i32 10, i32 9, i32 8, i32 15, i32 14, i32 13, i32 12>
  %31 = getelementptr inbounds i8, ptr %19, i64 48
  %32 = load <16 x i8>, ptr %31, align 1
  %33 = shufflevector <16 x i8> %32, <16 x i8> poison, <16 x i32> <i32 3, i32 2, i32 1, i32 0, i32 7, i32 6, i32 5, i32 4, i32 11, i32 10, i32 9, i32 8, i32 15, i32 14, i32 13, i32 12>
  %34 = bitcast <16 x i8> %24 to <4 x i32>
  %35 = add <4 x i32> %34, <i32 1116352408, i32 1899447441, i32 -1245643825, i32 -373957723>
  %36 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %22, <4 x i32> %21, <4 x i32> %35)
  %37 = shufflevector <4 x i32> %35, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %38 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %21, <4 x i32> %36, <4 x i32> %37)
  %39 = bitcast <16 x i8> %27 to <4 x i32>
  %40 = add <4 x i32> %39, <i32 961987163, i32 1508970993, i32 -1841331548, i32 -1424204075>
  %41 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %36, <4 x i32> %38, <4 x i32> %40)
  %42 = shufflevector <4 x i32> %40, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %43 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %38, <4 x i32> %41, <4 x i32> %42)
  %44 = bitcast <16 x i8> %30 to <4 x i32>
  %45 = add <4 x i32> %44, <i32 -670586216, i32 310598401, i32 607225278, i32 1426881987>
  %46 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %41, <4 x i32> %43, <4 x i32> %45)
  %47 = shufflevector <4 x i32> %45, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %48 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %43, <4 x i32> %46, <4 x i32> %47)
  %49 = bitcast <16 x i8> %33 to <4 x i32>
  %50 = add <4 x i32> %49, <i32 1925078388, i32 -2132889090, i32 -1680079193, i32 -1046744716>
  %51 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %46, <4 x i32> %48, <4 x i32> %50)
  %52 = shufflevector <4 x i32> %50, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %53 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %48, <4 x i32> %51, <4 x i32> %52)
  %54 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %34, <4 x i32> %39)
  %55 = shufflevector <16 x i8> %30, <16 x i8> %33, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %56 = bitcast <16 x i8> %55 to <4 x i32>
  %57 = add <4 x i32> %54, %56
  %58 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %57, <4 x i32> %49)
  %59 = add <4 x i32> %58, <i32 -459576895, i32 -272742522, i32 264347078, i32 604807628>
  %60 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %51, <4 x i32> %53, <4 x i32> %59)
  %61 = shufflevector <4 x i32> %59, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %62 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %53, <4 x i32> %60, <4 x i32> %61)
  %63 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %39, <4 x i32> %44)
  %64 = bitcast <4 x i32> %58 to <16 x i8>
  %65 = shufflevector <16 x i8> %33, <16 x i8> %64, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %66 = bitcast <16 x i8> %65 to <4 x i32>
  %67 = add <4 x i32> %63, %66
  %68 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %67, <4 x i32> %58)
  %69 = add <4 x i32> %68, <i32 770255983, i32 1249150122, i32 1555081692, i32 1996064986>
  %70 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %60, <4 x i32> %62, <4 x i32> %69)
  %71 = shufflevector <4 x i32> %69, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %72 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %62, <4 x i32> %70, <4 x i32> %71)
  %73 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %44, <4 x i32> %49)
  %74 = bitcast <4 x i32> %68 to <16 x i8>
  %75 = shufflevector <16 x i8> %64, <16 x i8> %74, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %76 = bitcast <16 x i8> %75 to <4 x i32>
  %77 = add <4 x i32> %73, %76
  %78 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %77, <4 x i32> %68)
  %79 = add <4 x i32> %78, <i32 -1740746414, i32 -1473132947, i32 -1341970488, i32 -1084653625>
  %80 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %70, <4 x i32> %72, <4 x i32> %79)
  %81 = shufflevector <4 x i32> %79, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %82 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %72, <4 x i32> %80, <4 x i32> %81)
  %83 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %49, <4 x i32> %58)
  %84 = bitcast <4 x i32> %78 to <16 x i8>
  %85 = shufflevector <16 x i8> %74, <16 x i8> %84, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %86 = bitcast <16 x i8> %85 to <4 x i32>
  %87 = add <4 x i32> %83, %86
  %88 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %87, <4 x i32> %78)
  %89 = add <4 x i32> %88, <i32 -958395405, i32 -710438585, i32 113926993, i32 338241895>
  %90 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %80, <4 x i32> %82, <4 x i32> %89)
  %91 = shufflevector <4 x i32> %89, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %92 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %82, <4 x i32> %90, <4 x i32> %91)
  %93 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %58, <4 x i32> %68)
  %94 = bitcast <4 x i32> %88 to <16 x i8>
  %95 = shufflevector <16 x i8> %84, <16 x i8> %94, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %96 = bitcast <16 x i8> %95 to <4 x i32>
  %97 = add <4 x i32> %93, %96
  %98 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %97, <4 x i32> %88)
  %99 = add <4 x i32> %98, <i32 666307205, i32 773529912, i32 1294757372, i32 1396182291>
  %100 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %90, <4 x i32> %92, <4 x i32> %99)
  %101 = shufflevector <4 x i32> %99, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %102 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %92, <4 x i32> %100, <4 x i32> %101)
  %103 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %68, <4 x i32> %78)
  %104 = bitcast <4 x i32> %98 to <16 x i8>
  %105 = shufflevector <16 x i8> %94, <16 x i8> %104, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %106 = bitcast <16 x i8> %105 to <4 x i32>
  %107 = add <4 x i32> %103, %106
  %108 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %107, <4 x i32> %98)
  %109 = add <4 x i32> %108, <i32 1695183700, i32 1986661051, i32 -2117940946, i32 -1838011259>
  %110 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %100, <4 x i32> %102, <4 x i32> %109)
  %111 = shufflevector <4 x i32> %109, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %112 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %102, <4 x i32> %110, <4 x i32> %111)
  %113 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %78, <4 x i32> %88)
  %114 = bitcast <4 x i32> %108 to <16 x i8>
  %115 = shufflevector <16 x i8> %104, <16 x i8> %114, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %116 = bitcast <16 x i8> %115 to <4 x i32>
  %117 = add <4 x i32> %113, %116
  %118 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %117, <4 x i32> %108)
  %119 = add <4 x i32> %118, <i32 -1564481375, i32 -1474664885, i32 -1035236496, i32 -949202525>
  %120 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %110, <4 x i32> %112, <4 x i32> %119)
  %121 = shufflevector <4 x i32> %119, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %122 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %112, <4 x i32> %120, <4 x i32> %121)
  %123 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %88, <4 x i32> %98)
  %124 = bitcast <4 x i32> %118 to <16 x i8>
  %125 = shufflevector <16 x i8> %114, <16 x i8> %124, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %126 = bitcast <16 x i8> %125 to <4 x i32>
  %127 = add <4 x i32> %123, %126
  %128 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %127, <4 x i32> %118)
  %129 = add <4 x i32> %128, <i32 -778901479, i32 -694614492, i32 -200395387, i32 275423344>
  %130 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %120, <4 x i32> %122, <4 x i32> %129)
  %131 = shufflevector <4 x i32> %129, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %132 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %122, <4 x i32> %130, <4 x i32> %131)
  %133 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %98, <4 x i32> %108)
  %134 = bitcast <4 x i32> %128 to <16 x i8>
  %135 = shufflevector <16 x i8> %124, <16 x i8> %134, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %136 = bitcast <16 x i8> %135 to <4 x i32>
  %137 = add <4 x i32> %133, %136
  %138 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %137, <4 x i32> %128)
  %139 = add <4 x i32> %138, <i32 430227734, i32 506948616, i32 659060556, i32 883997877>
  %140 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %130, <4 x i32> %132, <4 x i32> %139)
  %141 = shufflevector <4 x i32> %139, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %142 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %132, <4 x i32> %140, <4 x i32> %141)
  %143 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %108, <4 x i32> %118)
  %144 = bitcast <4 x i32> %138 to <16 x i8>
  %145 = shufflevector <16 x i8> %134, <16 x i8> %144, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %146 = bitcast <16 x i8> %145 to <4 x i32>
  %147 = add <4 x i32> %143, %146
  %148 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %147, <4 x i32> %138)
  %149 = add <4 x i32> %148, <i32 958139571, i32 1322822218, i32 1537002063, i32 1747873779>
  %150 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %140, <4 x i32> %142, <4 x i32> %149)
  %151 = shufflevector <4 x i32> %149, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %152 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %142, <4 x i32> %150, <4 x i32> %151)
  %153 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %118, <4 x i32> %128)
  %154 = bitcast <4 x i32> %148 to <16 x i8>
  %155 = shufflevector <16 x i8> %144, <16 x i8> %154, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %156 = bitcast <16 x i8> %155 to <4 x i32>
  %157 = add <4 x i32> %153, %156
  %158 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %157, <4 x i32> %148)
  %159 = add <4 x i32> %158, <i32 1955562222, i32 2024104815, i32 -2067236844, i32 -1933114872>
  %160 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %150, <4 x i32> %152, <4 x i32> %159)
  %161 = shufflevector <4 x i32> %159, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %162 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %152, <4 x i32> %160, <4 x i32> %161)
  %163 = tail call <4 x i32> @llvm.x86.sha256msg1(<4 x i32> %128, <4 x i32> %138)
  %164 = bitcast <4 x i32> %158 to <16 x i8>
  %165 = shufflevector <16 x i8> %154, <16 x i8> %164, <16 x i32> <i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19>
  %166 = bitcast <16 x i8> %165 to <4 x i32>
  %167 = add <4 x i32> %163, %166
  %168 = tail call <4 x i32> @llvm.x86.sha256msg2(<4 x i32> %167, <4 x i32> %158)
  %169 = add <4 x i32> %168, <i32 -1866530822, i32 -1538233109, i32 -1090935817, i32 -965641998>
  %170 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %160, <4 x i32> %162, <4 x i32> %169)
  %171 = shufflevector <4 x i32> %169, <4 x i32> poison, <4 x i32> <i32 2, i32 3, i32 0, i32 0>
  %172 = tail call <4 x i32> @llvm.x86.sha256rnds2(<4 x i32> %162, <4 x i32> %170, <4 x i32> %171)
  %173 = add <4 x i32> %172, %21
  %174 = add <4 x i32> %170, %22
  %175 = add nsw i64 %20, -1
  %176 = getelementptr inbounds i8, ptr %19, i64 64
  %177 = icmp eq i64 %175, 0
  br i1 %177, label %178, label %18

178:
  %179 = phi <4 x i32> [ %15, %3 ], [ %174, %18 ]
  %180 = phi <4 x i32> [ %16, %3 ], [ %173, %18 ]
  %181 = shufflevector <4 x i32> %180, <4 x i32> poison, <4 x i32> <i32 3, i32 2, i32 1, i32 0>
  %182 = shufflevector <4 x i32> %179, <4 x i32> poison, <4 x i32> <i32 1, i32 0, i32 3, i32 2>
  %183 = bitcast <4 x i32> %181 to <8 x i16>
  %184 = bitcast <4 x i32> %182 to <8 x i16>
  %185 = shufflevector <8 x i16> %183, <8 x i16> %184, <8 x i32> <i32 0, i32 1, i32 2, i32 3, i32 12, i32 13, i32 14, i32 15>
  store <8 x i16> %185, ptr %0, align 1
  %186 = bitcast <4 x i32> %182 to <16 x i8>
  %187 = bitcast <4 x i32> %181 to <16 x i8>
  %188 = shufflevector <16 x i8> %187, <16 x i8> %186, <16 x i32> <i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15, i32 16, i32 17, i32 18, i32 19, i32 20, i32 21, i32 22, i32 23>
  store <16 x i8> %188, ptr %5, align 1
  ret void
}

define internal fastcc i32 @wyve_sha256_asks() nounwind noinline {
  %1 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,~{dirflag},~{fpsr},~{flags}"(i32 1) nounwind
  %2 = extractvalue { i32, i32, i32, i32 } %1, 2
  %3 = and i32 %2, 1573376
  %4 = icmp eq i32 %3, 1573376
  br i1 %4, label %5, label %14

5:
  %6 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,~{dirflag},~{fpsr},~{flags}"(i32 0) nounwind
  %7 = extractvalue { i32, i32, i32, i32 } %6, 0
  %8 = icmp ult i32 %7, 7
  br i1 %8, label %14, label %9

9:
  %10 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,2,~{dirflag},~{fpsr},~{flags}"(i32 7, i32 0) nounwind
  %11 = extractvalue { i32, i32, i32, i32 } %10, 1
  %12 = lshr i32 %11, 29
  %13 = and i32 %12, 1
  br label %14

14:
  %15 = phi i32 [ %13, %9 ], [ 0, %0 ], [ 0, %5 ]
  ret i32 %15
}

declare <4 x i32> @llvm.x86.sha256rnds2(<4 x i32>, <4 x i32>, <4 x i32>) nounwind

declare <4 x i32> @llvm.x86.sha256msg2(<4 x i32>, <4 x i32>) nounwind

declare <4 x i32> @llvm.x86.sha256msg1(<4 x i32>, <4 x i32>) nounwind
