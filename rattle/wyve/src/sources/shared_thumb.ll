;;;; Wyve$Memory_hold

; what a Cortex-M has in place of those in `shared.ll`: there an interrupt waits by `primask`, and no step has 64 bits
define weak_odr i64 @Wyve$Memory_hold() nounwind alwaysinline {
  %was = call i32 asm sideeffect "mrs $0, primask\0Acpsid i", "=r,~{memory}"()
  %r = zext i32 %was to i64
  ret i64 %r
}

;;;; Wyve$Memory_release_

define weak_odr void @Wyve$Memory_release_(i64 %value) nounwind alwaysinline {
  %was = trunc i64 %value to i32
  call void asm sideeffect "msr primask, $0", "r,~{memory}"(i32 %was)
  ret void
}

;;;; Wyve$Processor_waitForInterrupt

; coming back from an interrupt counts as an event, so one that came just before is not missed
define weak_odr void @Wyve$Processor_waitForInterrupt() nounwind alwaysinline {
  call void asm sideeffect "wfe", "~{memory}"()
  ret void
}

;;;; Wyve$Memory_read64_

define weak_odr i64 @Wyve$Memory_read64_(i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  %was = call i32 asm sideeffect "mrs $0, primask\0Acpsid i", "=r,~{memory}"()
  %v = load volatile i64, ptr %p, align 8
  call void asm sideeffect "msr primask, $0", "r,~{memory}"(i32 %was)
  ret i64 %v
}

;;;; Wyve$Memory_write64_to_

define weak_odr void @Wyve$Memory_write64_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  %was = call i32 asm sideeffect "mrs $0, primask\0Acpsid i", "=r,~{memory}"()
  store volatile i64 %value, ptr %p, align 8
  call void asm sideeffect "msr primask, $0", "r,~{memory}"(i32 %was)
  ret void
}

;;;; Wyve$Memory_add64_to_

define weak_odr void @Wyve$Memory_add64_to_(i64 %value, i64 %address) nounwind alwaysinline {
  %p = inttoptr i64 %address to ptr
  %was = call i32 asm sideeffect "mrs $0, primask\0Acpsid i", "=r,~{memory}"()
  %old = load volatile i64, ptr %p, align 8
  %new = add i64 %old, %value
  store volatile i64 %new, ptr %p, align 8
  call void asm sideeffect "msr primask, $0", "r,~{memory}"(i32 %was)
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
  %p = inttoptr i64 %address to ptr
  %was = call i32 asm sideeffect "mrs $0, primask\0Acpsid i", "=r,~{memory}"()
  %old = load volatile i64, ptr %p, align 8
  %new = sub i64 %old, %value
  store volatile i64 %new, ptr %p, align 8
  call void asm sideeffect "msr primask, $0", "r,~{memory}"(i32 %was)
  %bad = icmp ult i64 %old, %value
  br i1 %bad, label %trap, label %done
done:
  ret void
trap:
  call void @llvm.trap()
  unreachable
}
