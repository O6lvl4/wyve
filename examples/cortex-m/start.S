// The first instructions on a Cortex-M4: the table that the processor starts from, the unit for floats, and `main`. What `main`
// returns ends QEMU, and so does a check that failed, with 133, as in a shell. An interrupt goes to the method that has its number
// in `@interrupt`.
.syntax unified
.cpu cortex-m4
.thumb

.section .vectors, "a"
.word stack_top
.word start
.rept 14                    // what goes wrong in the processor itself
.word stopped
.endr
.rept 32                    // the interrupts of the devices, from 0 on
.word interrupted
.endr

.text
.thumb_func
.global start
start:
    ldr r0, =0xE000ED88     // the unit for floats
    ldr r1, [r0]
    orr r1, r1, #(0xF << 20)
    str r1, [r0]
    dsb
    isb
    // QEMU has put the variables in their place. On a board they would be copied from the flash memory here
    bl main
leave:
    // the call to the debugger that ends the program: SYS_EXIT_EXTENDED, with a reason and this number
    push {r0, r1}
    ldr r1, =0x20026
    str r1, [sp]
    str r0, [sp, #4]
    mov r1, sp
    movs r0, #0x20
    bkpt 0xAB
    b .

.thumb_func
stopped:
    movs r0, #133
    b leave

// The processor has kept what a function may change, so the method is called like any other.
.thumb_func
interrupted:
    mrs r0, ipsr
    subs r0, r0, #16
    b wyve_interrupt
