;;;; Wyve$Memory_place

; one for all pieces that a program is compiled in
@wyve_shared = weak_odr hidden global [4096 x i8] zeroinitializer, align 128

define weak_odr i64 @Wyve$Memory_place() nounwind alwaysinline {
  ret i64 ptrtoint (ptr @wyve_shared to i64)
}

;;;; Wyve$Memory_hold

; with what ends it, as neither is there without the other
; One lock for all that is shared: so two threads that take two things in another order never wait for each other.
; A thread that has it already goes on, and only the outermost `@synchronized` gives it back.
@wyve_shared_lock = weak_odr hidden global [128 x i8] zeroinitializer, align 128
@wyve_shared_depth = weak_odr hidden thread_local global i64 0

define weak_odr i64 @Wyve$Memory_hold() nounwind {
  %depth = call ptr @llvm.threadlocal.address.p0(ptr @wyve_shared_depth)
  %was = load i64, ptr %depth
  %first = icmp eq i64 %was, 0
  br i1 %first, label %take, label %has
take:
  LOCK
  br label %has
has:
  %now = add i64 %was, 1
  store i64 %now, ptr %depth
  ret i64 %was
}

define weak_odr void @Wyve$Memory_release_(i64 %value) nounwind {
  %depth = call ptr @llvm.threadlocal.address.p0(ptr @wyve_shared_depth)
  store i64 %value, ptr %depth
  %last = icmp eq i64 %value, 0
  br i1 %last, label %give, label %done
give:
  UNLOCK
  br label %done
done:
  ret void
}
