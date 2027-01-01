
; eight slots of a table for numbers, looked at together and without a jump: how many of them have to be looked at does not depend on the key,
; so no processor has to foresee it. The upper half of `w` says which bits of a slot are a number, and the lower half what the others
; have to be. Gives the number in the slot where they are that, and 2^32 more if the last of the eight is empty.
define internal i64 @wyve_eight(ptr nocapture readonly %s, i64 %w) nounwind alwaysinline {
  %v = load <8 x i32>, ptr %s, align 4
  %h1 = trunc i64 %w to i32
  %h2 = insertelement <8 x i32> poison, i32 %h1, i64 0
  %h3 = shufflevector <8 x i32> %h2, <8 x i32> poison, <8 x i32> zeroinitializer
  %u = lshr i64 %w, 32
  %l1 = trunc i64 %u to i32
  %l2 = insertelement <8 x i32> poison, i32 %l1, i64 0
  %l3 = shufflevector <8 x i32> %l2, <8 x i32> poison, <8 x i32> zeroinitializer
  %far = xor <8 x i32> %v, %h3
  ; with the same bits above, nothing but the number is left
  %same = icmp ule <8 x i32> %far, %l3
  %some = select <8 x i1> %same, <8 x i32> %far, <8 x i32> zeroinitializer
  %k = call i32 @llvm.vector.reduce.or.v8i32(<8 x i32> %some)
  %z = zext i32 %k to i64
  %lp = getelementptr inbounds i32, ptr %s, i64 7
  %last = load i32, ptr %lp, align 4
  %empty = icmp eq i32 %last, 0
  %end = select i1 %empty, i64 4294967296, i64 0
  %r = or i64 %z, %end
  ret i64 %r
}

; how many of the eight are taken
define internal i64 @wyve_eight_taken(ptr nocapture readonly %s) nounwind alwaysinline {
  %v = load <8 x i32>, ptr %s, align 4
  %taken = icmp ne <8 x i32> %v, zeroinitializer
  %ones = zext <8 x i1> %taken to <8 x i32>
  %c = call i32 @llvm.vector.reduce.add.v8i32(<8 x i32> %ones)
  %r = zext i32 %c to i64
  ret i64 %r
}
