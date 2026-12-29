// The first instructions: a stack, the unit for floats, and `main`. What `main` returns ends QEMU, and so does a check
// that failed, with 133, as in a shell. An interrupt goes to the method that has its number in `@interrupt`.
.section .text.start, "ax"
.global _start
_start:
    ldr x0, =stack_top
    mov sp, x0
    ldr x0, =vectors
    msr vbar_el1, x0
    mov x0, #(3 << 20)
    msr cpacr_el1, x0
    isb
    msr daifclr, #2         // take interrupts; none comes before the program asks for one
    bl main
leave:
    // the call to the debugger that ends the program: SYS_EXIT, with a reason and this number
    ldr x1, =0x20026
    sxtw x0, w0
    stp x1, x0, [sp, #-16]!
    mov x1, sp
    mov w0, #0x18
    hlt #0xf000
    b .

// Everything that the code below may have been in the middle of using is kept, and the next interrupt waits.
interrupted:
    sub sp, sp, #800
    stp x0, x1, [sp, #0]
    stp x2, x3, [sp, #16]
    stp x4, x5, [sp, #32]
    stp x6, x7, [sp, #48]
    stp x8, x9, [sp, #64]
    stp x10, x11, [sp, #80]
    stp x12, x13, [sp, #96]
    stp x14, x15, [sp, #112]
    stp x16, x17, [sp, #128]
    stp x18, x19, [sp, #144]
    stp x20, x21, [sp, #160]
    stp x22, x23, [sp, #176]
    stp x24, x25, [sp, #192]
    stp x26, x27, [sp, #208]
    stp x28, x29, [sp, #224]
    str x30, [sp, #240]
    stp q0, q1, [sp, #288]
    stp q2, q3, [sp, #320]
    stp q4, q5, [sp, #352]
    stp q6, q7, [sp, #384]
    stp q8, q9, [sp, #416]
    stp q10, q11, [sp, #448]
    stp q12, q13, [sp, #480]
    stp q14, q15, [sp, #512]
    stp q16, q17, [sp, #544]
    stp q18, q19, [sp, #576]
    stp q20, q21, [sp, #608]
    stp q22, q23, [sp, #640]
    stp q24, q25, [sp, #672]
    stp q26, q27, [sp, #704]
    stp q28, q29, [sp, #736]
    stp q30, q31, [sp, #768]
    mrs x0, elr_el1
    mrs x1, spsr_el1
    stp x0, x1, [sp, #256]
    mrs x0, fpcr
    mrs x1, fpsr
    stp x0, x1, [sp, #272]
    ldr x19, =0x08010000    // the GICv2 of this machine: which one it is, and at the end that it is done
    ldr w20, [x19, #0xC]
    and w0, w20, #0x3FF
    cmp w0, #1020           // from here on it is none
    b.hs 1f
    bl wyve_interrupt
    dsb sy                  // the device has heard that it is over before the next one can come
    str w20, [x19, #0x10]
1:  ldp x0, x1, [sp, #272]
    msr fpcr, x0
    msr fpsr, x1
    ldp x0, x1, [sp, #256]
    msr elr_el1, x0
    msr spsr_el1, x1
    ldp q0, q1, [sp, #288]
    ldp q2, q3, [sp, #320]
    ldp q4, q5, [sp, #352]
    ldp q6, q7, [sp, #384]
    ldp q8, q9, [sp, #416]
    ldp q10, q11, [sp, #448]
    ldp q12, q13, [sp, #480]
    ldp q14, q15, [sp, #512]
    ldp q16, q17, [sp, #544]
    ldp q18, q19, [sp, #576]
    ldp q20, q21, [sp, #608]
    ldp q22, q23, [sp, #640]
    ldp q24, q25, [sp, #672]
    ldp q26, q27, [sp, #704]
    ldp q28, q29, [sp, #736]
    ldp q30, q31, [sp, #768]
    ldr x30, [sp, #240]
    ldp x0, x1, [sp]
    ldp x2, x3, [sp, #16]
    ldp x4, x5, [sp, #32]
    ldp x6, x7, [sp, #48]
    ldp x8, x9, [sp, #64]
    ldp x10, x11, [sp, #80]
    ldp x12, x13, [sp, #96]
    ldp x14, x15, [sp, #112]
    ldp x16, x17, [sp, #128]
    ldp x18, x19, [sp, #144]
    ldp x20, x21, [sp, #160]
    ldp x22, x23, [sp, #176]
    ldp x24, x25, [sp, #192]
    ldp x26, x27, [sp, #208]
    ldp x28, x29, [sp, #224]
    add sp, sp, #800
    eret

.balign 2048
vectors:
.set n, 0
.rept 16
    .balign 128
    .if n == 5              // an interrupt in the program itself
    b interrupted
    .else
    mov w0, #133
    b leave
    .endif
    .set n, n + 1
.endr
