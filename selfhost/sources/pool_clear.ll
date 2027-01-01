  ; from 16 to 64 bytes, which most are, without a call: two stores that may lie over each other
  %small = add i64 %up, -16
  %few = icmp ult i64 %small, 49
  br i1 %few, label %little, label %much
little:
  %tail = getelementptr i8, ptr %next, i64 -16
  store <2 x i64> zeroinitializer, ptr %cur, align 16
  store <2 x i64> zeroinitializer, ptr %tail, align 16
  %more.than = icmp ugt i64 %up, 32
  br i1 %more.than, label %middle, label %clean
middle:
  %second = getelementptr i8, ptr %cur, i64 16
  %third = getelementptr i8, ptr %next, i64 -32
  store <2 x i64> zeroinitializer, ptr %second, align 16
  store <2 x i64> zeroinitializer, ptr %third, align 16
  br label %clean
much:
  call void @llvm.memset.p0.i64(ptr align 16 %cur, i8 0, i64 %up, i1 false)
  br label %clean
