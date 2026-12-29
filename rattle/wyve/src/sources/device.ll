;;;; Wyve$Registers_read8_

define weak_odr i64 @Wyve$Registers_read8_(i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  %v = load volatile i8, ptr %p, align 1
  %r = zext i8 %v to i64
  ret i64 %r
}

;;;; Wyve$Registers_write8_to_

define weak_odr void @Wyve$Registers_write8_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %large = icmp ugt i64 %value, 255
  br i1 %large, label %trap, label %fine
fine:
  %v = trunc i64 %value to i8
  %p = inttoptr i64 %address to ptr
  store volatile i8 %v, ptr %p, align 1
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

;;;; Wyve$Registers_read32_

define weak_odr i64 @Wyve$Registers_read32_(i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  %v = load volatile i32, ptr %p, align 4
  %r = zext i32 %v to i64
  ret i64 %r
}

;;;; Wyve$Registers_write32_to_

define weak_odr void @Wyve$Registers_write32_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %large = icmp ugt i64 %value, 4294967295
  br i1 %large, label %trap, label %fine
fine:
  %v = trunc i64 %value to i32
  %p = inttoptr i64 %address to ptr
  store volatile i32 %v, ptr %p, align 4
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

;;;; Wyve$Registers_read64_

define weak_odr i64 @Wyve$Registers_read64_(i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  %v = load volatile i64, ptr %p, align 8
  ret i64 %v
}

;;;; Wyve$Registers_write64_to_

define weak_odr void @Wyve$Registers_write64_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  store volatile i64 %value, ptr %p, align 8
  ret void
}
