; Base64 by the instructions that an x86 has to look many bytes up in a table at once: bytes to letters, and letters to bytes.
; `t` has room for `m`. The result is how many of the `n` it did, 0 if this processor has none of them. What is left, and what to say to a letter
; that is none, is for `Data.wyv`.
define internal i64 @wyve_base64_to(ptr nocapture writeonly %0, i64 %1, ptr nocapture readonly %2, i64 %3) nounwind {
  %5 = lshr i64 %1, 2
  %6 = udiv i64 %3, 3
  %7 = icmp ult i64 %5, %6
  br i1 %7, label %34, label %8

8:
  %9 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,~{dirflag},~{fpsr},~{flags}"(i32 1) nounwind
  %10 = extractvalue { i32, i32, i32, i32 } %9, 2
  %11 = and i32 %10, 512
  %12 = icmp eq i32 %11, 0
  br i1 %12, label %34, label %13

13:
  %14 = and i32 %10, 402653184
  %15 = icmp eq i32 %14, 402653184
  br i1 %15, label %16, label %32

16:
  %17 = tail call { i32, i32 } asm "xgetbv", "={ax},={dx},{cx},~{dirflag},~{fpsr},~{flags}"(i32 0) nounwind
  %18 = extractvalue { i32, i32 } %17, 0
  %19 = and i32 %18, 6
  %20 = icmp eq i32 %19, 6
  br i1 %20, label %21, label %32

21:
  %22 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,~{dirflag},~{fpsr},~{flags}"(i32 0) nounwind
  %23 = extractvalue { i32, i32, i32, i32 } %22, 0
  %24 = icmp ult i32 %23, 7
  br i1 %24, label %32, label %25

25:
  %26 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,2,~{dirflag},~{fpsr},~{flags}"(i32 7, i32 0) nounwind
  %27 = extractvalue { i32, i32, i32, i32 } %26, 1
  %28 = and i32 %27, 32
  %29 = icmp eq i32 %28, 0
  br i1 %29, label %32, label %30

30:
  %31 = tail call fastcc i64 @wyve_base64_to_32(ptr %0, ptr %2, i64 %3) nounwind
  br label %34

32:
  %33 = tail call fastcc i64 @wyve_base64_to_16(ptr %0, ptr %2, i64 %3) nounwind
  br label %34

34:
  %35 = phi i64 [ 0, %4 ], [ %31, %30 ], [ %33, %32 ], [ 0, %8 ]
  ret i64 %35
}

define internal fastcc i64 @wyve_base64_to_32(ptr nocapture writeonly %0, ptr nocapture readonly %1, i64 %2) nounwind noinline "target-features"="+avx2" {
  %4 = icmp ugt i64 %2, 27
  br i1 %4, label %5, label %33

5:
  %6 = phi i64 [ %29, %5 ], [ 0, %3 ]
  %7 = phi i64 [ %30, %5 ], [ 0, %3 ]
  %8 = getelementptr inbounds i8, ptr %1, i64 %6
  %9 = load <2 x i64>, ptr %8, align 1
  %10 = getelementptr inbounds i8, ptr %8, i64 12
  %11 = load <2 x i64>, ptr %10, align 1
  %12 = shufflevector <2 x i64> %9, <2 x i64> %11, <4 x i32> <i32 0, i32 1, i32 2, i32 3>
  %13 = bitcast <4 x i64> %12 to <32 x i8>
  %14 = shufflevector <32 x i8> %13, <32 x i8> poison, <32 x i32> <i32 1, i32 0, i32 2, i32 1, i32 4, i32 3, i32 5, i32 4, i32 7, i32 6, i32 8, i32 7, i32 10, i32 9, i32 11, i32 10, i32 17, i32 16, i32 18, i32 17, i32 20, i32 19, i32 21, i32 20, i32 23, i32 22, i32 24, i32 23, i32 26, i32 25, i32 27, i32 26>
  %15 = bitcast <32 x i8> %14 to <16 x i16>
  %16 = and <16 x i16> %15, <i16 -1024, i16 4032, i16 -1024, i16 4032, i16 -1024, i16 4032, i16 -1024, i16 4032, i16 -1024, i16 4032, i16 -1024, i16 4032, i16 -1024, i16 4032, i16 -1024, i16 4032>
  %17 = tail call <16 x i16> @llvm.x86.avx2.pmulhu.w(<16 x i16> %16, <16 x i16> <i16 64, i16 1024, i16 64, i16 1024, i16 64, i16 1024, i16 64, i16 1024, i16 64, i16 1024, i16 64, i16 1024, i16 64, i16 1024, i16 64, i16 1024>)
  %18 = and <16 x i16> %15, <i16 1008, i16 63, i16 1008, i16 63, i16 1008, i16 63, i16 1008, i16 63, i16 1008, i16 63, i16 1008, i16 63, i16 1008, i16 63, i16 1008, i16 63>
  %19 = shl <16 x i16> %18, <i16 4, i16 8, i16 4, i16 8, i16 4, i16 8, i16 4, i16 8, i16 4, i16 8, i16 4, i16 8, i16 4, i16 8, i16 4, i16 8>
  %20 = or <16 x i16> %19, %17
  %21 = bitcast <16 x i16> %20 to <32 x i8>
  %22 = tail call <32 x i8> @llvm.usub.sat.v32i8(<32 x i8> %21, <32 x i8> <i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51>)
  %23 = icmp sgt <32 x i8> %21, <i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25>
  %24 = zext <32 x i1> %23 to <32 x i8>
  %25 = add nuw <32 x i8> %22, %24
  %26 = getelementptr inbounds i8, ptr %0, i64 %7
  %27 = tail call <32 x i8> @llvm.x86.avx2.pshuf.b(<32 x i8> <i8 65, i8 71, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -19, i8 -16, i8 0, i8 0, i8 65, i8 71, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -19, i8 -16, i8 0, i8 0>, <32 x i8> %25)
  %28 = add <32 x i8> %27, %21
  store <32 x i8> %28, ptr %26, align 1
  %29 = add i64 %6, 24
  %30 = add i64 %7, 32
  %31 = sub i64 %2, %29
  %32 = icmp ugt i64 %31, 27
  br i1 %32, label %5, label %33

33:
  %34 = phi i64 [ 0, %3 ], [ %29, %5 ]
  ret i64 %34
}

define internal fastcc i64 @wyve_base64_to_16(ptr nocapture writeonly %0, ptr nocapture readonly %1, i64 %2) nounwind noinline "target-features"="+ssse3" {
  %4 = icmp ugt i64 %2, 15
  br i1 %4, label %5, label %29

5:
  %6 = phi i64 [ %25, %5 ], [ 0, %3 ]
  %7 = phi i64 [ %26, %5 ], [ 0, %3 ]
  %8 = getelementptr inbounds i8, ptr %1, i64 %6
  %9 = load <16 x i8>, ptr %8, align 1
  %10 = shufflevector <16 x i8> %9, <16 x i8> poison, <16 x i32> <i32 1, i32 0, i32 2, i32 1, i32 4, i32 3, i32 5, i32 4, i32 7, i32 6, i32 8, i32 7, i32 10, i32 9, i32 11, i32 10>
  %11 = bitcast <16 x i8> %10 to <8 x i16>
  %12 = and <8 x i16> %11, <i16 -1024, i16 4032, i16 -1024, i16 4032, i16 -1024, i16 4032, i16 -1024, i16 4032>
  %13 = tail call <8 x i16> @llvm.x86.sse2.pmulhu.w(<8 x i16> %12, <8 x i16> <i16 64, i16 1024, i16 64, i16 1024, i16 64, i16 1024, i16 64, i16 1024>)
  %14 = and <8 x i16> %11, <i16 1008, i16 63, i16 1008, i16 63, i16 1008, i16 63, i16 1008, i16 63>
  %15 = shl <8 x i16> %14, <i16 4, i16 8, i16 4, i16 8, i16 4, i16 8, i16 4, i16 8>
  %16 = or <8 x i16> %15, %13
  %17 = bitcast <8 x i16> %16 to <16 x i8>
  %18 = tail call <16 x i8> @llvm.usub.sat.v16i8(<16 x i8> %17, <16 x i8> <i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51, i8 51>)
  %19 = icmp sgt <16 x i8> %17, <i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25, i8 25>
  %20 = zext <16 x i1> %19 to <16 x i8>
  %21 = add nuw <16 x i8> %18, %20
  %22 = getelementptr inbounds i8, ptr %0, i64 %7
  %23 = tail call <16 x i8> @llvm.x86.ssse3.pshuf.b.128(<16 x i8> <i8 65, i8 71, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -4, i8 -19, i8 -16, i8 0, i8 0>, <16 x i8> %21)
  %24 = add <16 x i8> %23, %17
  store <16 x i8> %24, ptr %22, align 1
  %25 = add nuw i64 %6, 12
  %26 = add i64 %7, 16
  %27 = sub i64 %2, %25
  %28 = icmp ugt i64 %27, 15
  br i1 %28, label %5, label %29

29:
  %30 = phi i64 [ 0, %3 ], [ %25, %5 ]
  ret i64 %30
}

define internal i64 @wyve_base64_from(ptr nocapture writeonly %0, i64 %1, ptr nocapture readonly %2, i64 %3) nounwind {
  %5 = udiv i64 %1, 3
  %6 = lshr i64 %3, 2
  %7 = icmp ult i64 %5, %6
  br i1 %7, label %34, label %8

8:
  %9 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,~{dirflag},~{fpsr},~{flags}"(i32 1) nounwind
  %10 = extractvalue { i32, i32, i32, i32 } %9, 2
  %11 = and i32 %10, 512
  %12 = icmp eq i32 %11, 0
  br i1 %12, label %34, label %13

13:
  %14 = and i32 %10, 402653184
  %15 = icmp eq i32 %14, 402653184
  br i1 %15, label %16, label %32

16:
  %17 = tail call { i32, i32 } asm "xgetbv", "={ax},={dx},{cx},~{dirflag},~{fpsr},~{flags}"(i32 0) nounwind
  %18 = extractvalue { i32, i32 } %17, 0
  %19 = and i32 %18, 6
  %20 = icmp eq i32 %19, 6
  br i1 %20, label %21, label %32

21:
  %22 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,~{dirflag},~{fpsr},~{flags}"(i32 0) nounwind
  %23 = extractvalue { i32, i32, i32, i32 } %22, 0
  %24 = icmp ult i32 %23, 7
  br i1 %24, label %32, label %25

25:
  %26 = tail call { i32, i32, i32, i32 } asm "  xchgq  %rbx,${1:q}\0A  cpuid\0A  xchgq  %rbx,${1:q}", "={ax},=r,={cx},={dx},0,2,~{dirflag},~{fpsr},~{flags}"(i32 7, i32 0) nounwind
  %27 = extractvalue { i32, i32, i32, i32 } %26, 1
  %28 = and i32 %27, 32
  %29 = icmp eq i32 %28, 0
  br i1 %29, label %32, label %30

30:
  %31 = tail call fastcc i64 @wyve_base64_from_32(ptr %0, ptr %2, i64 %3) nounwind
  br label %34

32:
  %33 = tail call fastcc i64 @wyve_base64_from_16(ptr %0, ptr %2, i64 %3) nounwind
  br label %34

34:
  %35 = phi i64 [ 0, %4 ], [ %31, %30 ], [ %33, %32 ], [ 0, %8 ]
  ret i64 %35
}

define internal fastcc i64 @wyve_base64_from_32(ptr nocapture writeonly %0, ptr nocapture readonly %1, i64 %2) nounwind noinline "target-features"="+avx2" {
  %4 = icmp ugt i64 %2, 43
  br i1 %4, label %5, label %39

5:
  %6 = phi i64 [ %35, %22 ], [ 0, %3 ]
  %7 = phi i64 [ %36, %22 ], [ 0, %3 ]
  %8 = getelementptr inbounds i8, ptr %1, i64 %6
  %9 = load <4 x i64>, ptr %8, align 1
  %10 = bitcast <4 x i64> %9 to <8 x i32>
  %11 = lshr <8 x i32> %10, <i32 4, i32 4, i32 4, i32 4, i32 4, i32 4, i32 4, i32 4>
  %12 = bitcast <4 x i64> %9 to <32 x i8>
  %13 = and <32 x i8> %12, <i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47>
  %14 = tail call <32 x i8> @llvm.x86.avx2.pshuf.b(<32 x i8> <i8 21, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 19, i8 26, i8 27, i8 27, i8 27, i8 26, i8 21, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 19, i8 26, i8 27, i8 27, i8 27, i8 26>, <32 x i8> %13)
  %15 = bitcast <32 x i8> %14 to <4 x i64>
  %16 = bitcast <8 x i32> %11 to <32 x i8>
  %17 = and <32 x i8> %16, <i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15>
  %18 = tail call <32 x i8> @llvm.x86.avx2.pshuf.b(<32 x i8> <i8 16, i8 16, i8 1, i8 2, i8 4, i8 8, i8 4, i8 8, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16, i8 1, i8 2, i8 4, i8 8, i8 4, i8 8, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16>, <32 x i8> %17)
  %19 = bitcast <32 x i8> %18 to <4 x i64>
  %20 = tail call i32 @llvm.x86.avx.ptestz.256(<4 x i64> %15, <4 x i64> %19)
  %21 = icmp eq i32 %20, 0
  br i1 %21, label %39, label %22

22:
  %23 = icmp eq <32 x i8> %12, <i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47>
  %24 = sext <32 x i1> %23 to <32 x i8>
  %25 = add nsw <32 x i8> %17, %24
  %26 = tail call <32 x i8> @llvm.x86.avx2.pshuf.b(<32 x i8> <i8 0, i8 16, i8 19, i8 4, i8 -65, i8 -65, i8 -71, i8 -71, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0, i8 16, i8 19, i8 4, i8 -65, i8 -65, i8 -71, i8 -71, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0>, <32 x i8> %25)
  %27 = add <32 x i8> %26, %12
  %28 = tail call <16 x i16> @llvm.x86.avx2.pmadd.ub.sw(<32 x i8> %27, <32 x i8> <i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1>)
  %29 = tail call <8 x i32> @llvm.x86.avx2.pmadd.wd(<16 x i16> %28, <16 x i16> <i16 4096, i16 1, i16 4096, i16 1, i16 4096, i16 1, i16 4096, i16 1, i16 4096, i16 1, i16 4096, i16 1, i16 4096, i16 1, i16 4096, i16 1>)
  %30 = bitcast <8 x i32> %29 to <32 x i8>
  %31 = shufflevector <32 x i8> %30, <32 x i8> <i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 0, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison>, <32 x i32> <i32 2, i32 1, i32 0, i32 6, i32 5, i32 4, i32 10, i32 9, i32 8, i32 14, i32 13, i32 12, i32 poison, i32 poison, i32 poison, i32 poison, i32 18, i32 17, i32 16, i32 22, i32 21, i32 20, i32 26, i32 25, i32 24, i32 30, i32 29, i32 28, i32 48, i32 48, i32 48, i32 48>
  %32 = bitcast <32 x i8> %31 to <8 x i32>
  %33 = shufflevector <8 x i32> %32, <8 x i32> poison, <8 x i32> <i32 0, i32 1, i32 2, i32 4, i32 5, i32 6, i32 7, i32 7>
  %34 = getelementptr inbounds i8, ptr %0, i64 %7
  store <8 x i32> %33, ptr %34, align 1
  %35 = add i64 %6, 32
  %36 = add nuw i64 %7, 24
  %37 = sub i64 %2, %35
  %38 = icmp ugt i64 %37, 43
  br i1 %38, label %5, label %39

39:
  %40 = phi i64 [ 0, %3 ], [ %6, %5 ], [ %35, %22 ]
  ret i64 %40
}

define internal fastcc i64 @wyve_base64_from_16(ptr nocapture writeonly %0, ptr nocapture readonly %1, i64 %2) nounwind noinline "target-features"="+ssse3" {
  %4 = icmp ugt i64 %2, 23
  br i1 %4, label %5, label %37

5:
  %6 = phi i64 [ %33, %22 ], [ 0, %3 ]
  %7 = phi i64 [ %34, %22 ], [ 0, %3 ]
  %8 = getelementptr inbounds i8, ptr %1, i64 %6
  %9 = load <2 x i64>, ptr %8, align 1
  %10 = bitcast <2 x i64> %9 to <4 x i32>
  %11 = lshr <4 x i32> %10, <i32 4, i32 4, i32 4, i32 4>
  %12 = bitcast <2 x i64> %9 to <16 x i8>
  %13 = and <16 x i8> %12, <i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47>
  %14 = tail call <16 x i8> @llvm.x86.ssse3.pshuf.b.128(<16 x i8> <i8 21, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 17, i8 19, i8 26, i8 27, i8 27, i8 27, i8 26>, <16 x i8> %13)
  %15 = bitcast <4 x i32> %11 to <16 x i8>
  %16 = and <16 x i8> %15, <i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15, i8 47, i8 47, i8 47, i8 15>
  %17 = tail call <16 x i8> @llvm.x86.ssse3.pshuf.b.128(<16 x i8> <i8 16, i8 16, i8 1, i8 2, i8 4, i8 8, i8 4, i8 8, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16, i8 16>, <16 x i8> %16)
  %18 = and <16 x i8> %17, %14
  %19 = icmp ne <16 x i8> %18, zeroinitializer
  %20 = bitcast <16 x i1> %19 to i16
  %21 = icmp eq i16 %20, 0
  br i1 %21, label %22, label %37

22:
  %23 = icmp eq <16 x i8> %12, <i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47, i8 47>
  %24 = sext <16 x i1> %23 to <16 x i8>
  %25 = add nsw <16 x i8> %16, %24
  %26 = tail call <16 x i8> @llvm.x86.ssse3.pshuf.b.128(<16 x i8> <i8 0, i8 16, i8 19, i8 4, i8 -65, i8 -65, i8 -71, i8 -71, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0, i8 0>, <16 x i8> %25)
  %27 = add <16 x i8> %26, %12
  %28 = tail call <8 x i16> @llvm.x86.ssse3.pmadd.ub.sw.128(<16 x i8> %27, <16 x i8> <i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1, i8 64, i8 1>)
  %29 = tail call <4 x i32> @llvm.x86.sse2.pmadd.wd(<8 x i16> %28, <8 x i16> <i16 4096, i16 1, i16 4096, i16 1, i16 4096, i16 1, i16 4096, i16 1>)
  %30 = getelementptr inbounds i8, ptr %0, i64 %7
  %31 = bitcast <4 x i32> %29 to <16 x i8>
  %32 = shufflevector <16 x i8> %31, <16 x i8> <i8 0, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison, i8 poison>, <16 x i32> <i32 2, i32 1, i32 0, i32 6, i32 5, i32 4, i32 10, i32 9, i32 8, i32 14, i32 13, i32 12, i32 16, i32 16, i32 16, i32 16>
  store <16 x i8> %32, ptr %30, align 1
  %33 = add i64 %6, 16
  %34 = add nuw i64 %7, 12
  %35 = sub i64 %2, %33
  %36 = icmp ugt i64 %35, 23
  br i1 %36, label %5, label %37

37:
  %38 = phi i64 [ 0, %3 ], [ %6, %5 ], [ %33, %22 ]
  ret i64 %38
}

declare <32 x i8> @llvm.x86.avx2.pshuf.b(<32 x i8>, <32 x i8>) nounwind

declare <16 x i16> @llvm.x86.avx2.pmulhu.w(<16 x i16>, <16 x i16>) nounwind

declare <32 x i8> @llvm.usub.sat.v32i8(<32 x i8>, <32 x i8>) nounwind

declare <16 x i8> @llvm.x86.ssse3.pshuf.b.128(<16 x i8>, <16 x i8>) nounwind

declare <8 x i16> @llvm.x86.sse2.pmulhu.w(<8 x i16>, <8 x i16>) nounwind

declare <16 x i8> @llvm.usub.sat.v16i8(<16 x i8>, <16 x i8>) nounwind

declare i32 @llvm.x86.avx.ptestz.256(<4 x i64>, <4 x i64>) nounwind

declare <8 x i32> @llvm.x86.avx2.pmadd.wd(<16 x i16>, <16 x i16>) nounwind

declare <16 x i16> @llvm.x86.avx2.pmadd.ub.sw(<32 x i8>, <32 x i8>) nounwind

declare <4 x i32> @llvm.x86.sse2.pmadd.wd(<8 x i16>, <8 x i16>) nounwind

declare <8 x i16> @llvm.x86.ssse3.pmadd.ub.sw.128(<16 x i8>, <16 x i8>) nounwind
