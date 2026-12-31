// The first instructions on QEMU's `virt` machine: from the mode of the machine to the one of a kernel, with a stack, and then `main`. What
// `main` returns ends QEMU, and so does a check that failed, with 133, as in a shell.
.section .text.start, "ax"
.global _start
_start:
    csrr t0, mhartid        // one processor goes on, and the others sleep
    bnez t0, sleeps
    la sp, stack_top
    la t0, stopped
    csrw stvec, t0
    li t0, 0xffff           // what goes wrong is for the kernel
    csrw medeleg, t0
    li t0, -1               // which may use all memory
    csrw pmpaddr0, t0
    li t0, 0xf
    csrw pmpcfg0, t0
    li t0, 3 << 11
    csrc mstatus, t0
    li t0, 1 << 11 | 1 << 13    // the kernel comes next, with floats
    csrs mstatus, t0
    la t0, kernel
    csrw mepc, t0
    mret
kernel:
    call main
leave:
    // the device that ends QEMU: 0x5555 for 0, and else 0x3333 and the number above
    li t1, 0x100000
    beqz a0, 1f
    slli a0, a0, 16
    li t0, 0x3333
    or t0, t0, a0
    sw t0, 0(t1)
    j sleeps                // QEMU takes a moment to end, and the next number would count
1:  li t0, 0x5555
    sw t0, 0(t1)
sleeps:
    wfi
    j sleeps
.balign 4
stopped:
    li a0, 133
    j leave
