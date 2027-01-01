
; An array that its owner does not use any more, and that is put into the place for the arrays of structs: that place may grow over it, and then nothing
; is copied. `leave` says which one it is, from just before the call that puts it there until just after it.
define weak_odr hidden void @Wyve$Left_leave_count_(ptr %b, i64 %n) nounwind noinline {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_left)
  store ptr %b, ptr %s
  ret void
}
define weak_odr hidden void @Wyve$Left_none() nounwind noinline {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_left)
  store %wyve.left zeroinitializer, ptr %s
  ret void
}

; 0 if it has to be copied. Or else one more than what lies between the `count` elements of `text` and `xs`: then the next thing to do is to make `text` longer.
define weak_odr hidden i64 @Wyve$Left_behind_count_of_count_(ptr %text, i64 %count, ptr %xs, i64 %n) nounwind noinline {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool_left)
  %left = load ptr, ptr %s
  store ptr null, ptr %s
  %this = icmp eq ptr %left, %xs
  %some = icmp ne ptr %xs, null
  %is = and i1 %this, %some
  br i1 %is, label %last, label %no
last:
  ; only what was made last can become longer where it is
  %p = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %cur = load ptr, ptr %p
  %more = add i64 %n, 15
  %up = and i64 %more, -16
  %end = getelementptr i8, ptr %xs, i64 %up
  %ends = icmp eq ptr %end, %cur
  br i1 %ends, label %first, label %no
first:
  %s.base = getelementptr %wyve.left, ptr %s, i64 0, i32 1
  %s.end = getelementptr %wyve.left, ptr %s, i64 0, i32 2
  %none = icmp eq i64 %count, 0
  br i1 %none, label %instead, label %after
instead:
  ; nothing is there yet: it is the place from now on
  store ptr %xs, ptr %s.base
  store ptr %end, ptr %s.end
  ret i64 1
after:
  %newest = getelementptr %wyve.pool, ptr %p, i64 0, i32 2
  %chunk = load ptr, ptr %newest
  %c = ptrtoint ptr %chunk to i64
  %t = ptrtoint ptr %text to i64
  %x = ptrtoint ptr %xs to i64
  %in = icmp ugt i64 %t, %c
  %t.end = add i64 %t, %count
  %before = icmp ule i64 %t.end, %x
  %off = sub i64 %x, %t
  %low = and i64 %off, 15
  %even = icmp eq i64 %low, 0
  %near = icmp ult i64 %off, 4294967296
  %a = and i1 %in, %before
  %b = and i1 %a, %even
  %ok = and i1 %b, %near
  br i1 %ok, label %over, label %no
over:
  ; what lies between is copied too if all of it has to move one day: no more than a quarter of what is saved here
  %gap = sub i64 %x, %t.end
  %quarter = lshr i64 %n, 2
  %little = icmp ule i64 %gap, %quarter
  br i1 %little, label %grows, label %no
grows:
  store ptr %text, ptr %s.base
  store ptr %end, ptr %s.end
  %one = add i64 %gap, 1
  ret i64 %one
no:
  ret i64 0
}

define weak_odr hidden void @Wyve$Left_copy_to_count_(ptr %from, ptr %to, i64 %n) nounwind noinline {
  %same = icmp eq ptr %from, %to
  br i1 %same, label %done, label %copy
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %from, i64 %n, i1 false)
  br label %done
done:
  ret void
}
