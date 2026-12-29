;;;; Wyve$Memory_place

@wyve_shared = internal global [4096 x i8] zeroinitializer, align 16

define weak_odr i64 @Wyve$Memory_place() nounwind alwaysinline {
  ret i64 ptrtoint (ptr @wyve_shared to i64)
}

;;;; Wyve$Memory_hold

; the memory is named so that nothing is moved out of what is between the two
define weak_odr i64 @Wyve$Memory_hold() nounwind alwaysinline {
  %was = call i64 asm sideeffect "mrs $0, daif\0Amsr daifset, #2", "=r,~{memory}"()
  ret i64 %was
}

;;;; Wyve$Memory_release_

define weak_odr void @Wyve$Memory_release_(i64 %value) nounwind alwaysinline {
  call void asm sideeffect "msr daif, $0", "r,~{memory}"(i64 %value)
  ret void
}

;;;; Wyve$Processor_waitForInterrupt

declare void @llvm.aarch64.hint(i32)

; `wfe`, and not `wfi`: coming back from an interrupt counts as an event, so one that came just before is not missed
define weak_odr void @Wyve$Processor_waitForInterrupt() nounwind alwaysinline {
  call void @llvm.aarch64.hint(i32 2)
  ret void
}

;;;; Wyve$Memory_read8_

define weak_odr i64 @Wyve$Memory_read8_(i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  %v = load atomic i8, ptr %p seq_cst, align 1
  %r = zext i8 %v to i64
  ret i64 %r
}

;;;; Wyve$Memory_write8_to_

define weak_odr void @Wyve$Memory_write8_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %large = icmp ugt i64 %value, 255
  br i1 %large, label %trap, label %fine
fine:
  %v = trunc i64 %value to i8
  %p = inttoptr i64 %address to ptr
  store atomic i8 %v, ptr %p seq_cst, align 1
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

;;;; Wyve$Memory_add8_to_

define weak_odr void @Wyve$Memory_add8_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %large = icmp ugt i64 %value, 255
  br i1 %large, label %trap, label %fine
fine:
  %v = trunc i64 %value to i8
  %p = inttoptr i64 %address to ptr
  %old = atomicrmw add ptr %p, i8 %v seq_cst, align 1
  %new = add i8 %old, %v
  %bad = icmp ult i8 %new, %old
  br i1 %bad, label %trap, label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

;;;; Wyve$Memory_subtract8_from_

define weak_odr void @Wyve$Memory_subtract8_from_(i64 %value, i64 %address) nounwind alwaysinline {
  %large = icmp ugt i64 %value, 255
  br i1 %large, label %trap, label %fine
fine:
  %v = trunc i64 %value to i8
  %p = inttoptr i64 %address to ptr
  %old = atomicrmw sub ptr %p, i8 %v seq_cst, align 1
  %bad = icmp ult i8 %old, %v
  br i1 %bad, label %trap, label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

;;;; Wyve$Memory_read32_

define weak_odr i64 @Wyve$Memory_read32_(i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  %v = load atomic i32, ptr %p seq_cst, align 4
  %r = zext i32 %v to i64
  ret i64 %r
}

;;;; Wyve$Memory_write32_to_

define weak_odr void @Wyve$Memory_write32_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %large = icmp ugt i64 %value, 4294967295
  br i1 %large, label %trap, label %fine
fine:
  %v = trunc i64 %value to i32
  %p = inttoptr i64 %address to ptr
  store atomic i32 %v, ptr %p seq_cst, align 4
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

;;;; Wyve$Memory_add32_to_

define weak_odr void @Wyve$Memory_add32_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %large = icmp ugt i64 %value, 4294967295
  br i1 %large, label %trap, label %fine
fine:
  %v = trunc i64 %value to i32
  %p = inttoptr i64 %address to ptr
  %old = atomicrmw add ptr %p, i32 %v seq_cst, align 4
  %new = add i32 %old, %v
  %bad = icmp ult i32 %new, %old
  br i1 %bad, label %trap, label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

;;;; Wyve$Memory_subtract32_from_

define weak_odr void @Wyve$Memory_subtract32_from_(i64 %value, i64 %address) nounwind alwaysinline {
  %large = icmp ugt i64 %value, 4294967295
  br i1 %large, label %trap, label %fine
fine:
  %v = trunc i64 %value to i32
  %p = inttoptr i64 %address to ptr
  %old = atomicrmw sub ptr %p, i32 %v seq_cst, align 4
  %bad = icmp ult i32 %old, %v
  br i1 %bad, label %trap, label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

;;;; Wyve$Memory_read64_

define weak_odr i64 @Wyve$Memory_read64_(i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  %v = load atomic i64, ptr %p seq_cst, align 8
  ret i64 %v
}

;;;; Wyve$Memory_write64_to_

define weak_odr void @Wyve$Memory_write64_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %v = add i64 %value, 0
  br label %fine
fine:
  %p = inttoptr i64 %address to ptr
  store atomic i64 %v, ptr %p seq_cst, align 8
  ret void
}

;;;; Wyve$Memory_add64_to_

define weak_odr void @Wyve$Memory_add64_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %v = add i64 %value, 0
  br label %fine
fine:
  %p = inttoptr i64 %address to ptr
  %old = atomicrmw add ptr %p, i64 %v seq_cst, align 8
  %new = add i64 %old, %v
  %bad = icmp ult i64 %new, %old
  br i1 %bad, label %trap, label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}

;;;; Wyve$Memory_subtract64_from_

define weak_odr void @Wyve$Memory_subtract64_from_(i64 %value, i64 %address) nounwind alwaysinline {
  %v = add i64 %value, 0
  br label %fine
fine:
  %p = inttoptr i64 %address to ptr
  %old = atomicrmw sub ptr %p, i64 %v seq_cst, align 8
  %bad = icmp ult i64 %old, %v
  br i1 %bad, label %trap, label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}
