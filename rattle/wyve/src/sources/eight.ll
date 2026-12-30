
; what `eight_of` says, without a jump: how many of the eight slots are looked at does not depend on the key, so no processor has to
; foresee it
define internal i64 @wyve_eight(ptr nocapture readonly %s, i64 %h) nounwind alwaysinline {
  %v = load <16 x i32>, ptr %s, align 8
  %n = shufflevector <16 x i32> %v, <16 x i32> poison, <8 x i32> <i32 0, i32 2, i32 4, i32 6, i32 8, i32 10, i32 12, i32 14>
  %g = shufflevector <16 x i32> %v, <16 x i32> poison, <8 x i32> <i32 1, i32 3, i32 5, i32 7, i32 9, i32 11, i32 13, i32 15>
  %h1 = trunc i64 %h to i32
  %h2 = insertelement <8 x i32> poison, i32 %h1, i64 0
  %h3 = shufflevector <8 x i32> %h2, <8 x i32> poison, <8 x i32> zeroinitializer
  %same = icmp eq <8 x i32> %g, %h3
  %mask = sext <8 x i1> %same to <8 x i32>
  %some = and <8 x i32> %n, %mask
  %k = call i32 @llvm.vector.reduce.or.v8i32(<8 x i32> %some)
  %w = zext i32 %k to i64
  %lp = getelementptr inbounds i64, ptr %s, i64 7
  %last = load i64, ptr %lp, align 8
  %empty = icmp eq i64 %last, 0
  %end = select i1 %empty, i64 4294967296, i64 0
  %r = or i64 %w, %end
  ret i64 %r
}

define internal i64 @wyve_eight_taken(ptr nocapture readonly %s) nounwind alwaysinline {
  %v = load <16 x i32>, ptr %s, align 8
  %n = shufflevector <16 x i32> %v, <16 x i32> poison, <8 x i32> <i32 0, i32 2, i32 4, i32 6, i32 8, i32 10, i32 12, i32 14>
  %taken = icmp ne <8 x i32> %n, zeroinitializer
  %ones = zext <8 x i1> %taken to <8 x i32>
  %c = call i32 @llvm.vector.reduce.add.v8i32(<8 x i32> %ones)
  %r = zext i32 %c to i64
  ret i64 %r
}
