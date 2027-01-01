;;;; Wyve$Memory_hold

; what a RISC-V has in place of those in `shared.ll`, in the mode of a kernel: the second bit of `sstatus` lets interrupts in
define weak_odr i64 @Wyve$Memory_hold() nounwind alwaysinline {
  %was = call i64 asm sideeffect "csrrci $0, sstatus, 2", "=r,~{memory}"()
  ret i64 %was
}

;;;; Wyve$Memory_release_

define weak_odr void @Wyve$Memory_release_(i64 %value) nounwind alwaysinline {
  %in = and i64 %value, 2
  call void asm sideeffect "csrs sstatus, $0", "r,~{memory}"(i64 %in)
  ret void
}

;;;; Wyve$Processor_waitForInterrupt

; one that came just before is not noted anywhere, so who waits for a single one may sleep until the next
define weak_odr void @Wyve$Processor_waitForInterrupt() nounwind alwaysinline {
  call void asm sideeffect "wfi", "~{memory}"()
  ret void
}
