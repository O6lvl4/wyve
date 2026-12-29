// The first instructions: a stack, the unit for floats, and `main`. What `main` returns ends QEMU, and so does a check
// that failed, with 133, as in a shell.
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

.balign 2048
vectors:
.rept 16
    .balign 128
    mov w0, #133
    b leave
.endr
