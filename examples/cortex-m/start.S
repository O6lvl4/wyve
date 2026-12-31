// The first instructions on a Cortex-M: the table that the processor starts from, the variables, and `main`. What `main` returns ends
// QEMU, and so does a check that failed, with 133, as in a shell. An interrupt goes to the method that has its number in `@interrupt`.
// The linker script of the board says where all of it is.
.syntax unified
.thumb

.section .vectors, "a"
.word stack_top
.word start
.word stopped
.word failed                // a check that failed, and whatever else goes wrong
.rept 10
.word stopped
.endr
.word switched              // what a program asks for itself, to go on with another stack
.word stopped
.rept 48                    // those of the devices, from 0 on
.word interrupted
.endr

.text
.thumb_func
.global start
start:
#ifdef __ARM_FP
    ldr r0, =0xE000ED88     // the unit for floats
    ldr r1, [r0]
    ldr r2, =(0xF << 20)
    orrs r1, r1, r2
    str r1, [r0]
    dsb
    isb
#endif
    ldr r0, =data_start     // variables that start as something come from the flash memory
    ldr r1, =data_end
    ldr r2, =data_from
    b 2f
1:  ldm r2!, {r3}
    stm r0!, {r3}
2:  cmp r0, r1
    blo 1b
    ldr r0, =bss_start      // and the others start as zeros
    ldr r1, =bss_end
    movs r3, #0
    b 4f
3:  stm r0!, {r3}
4:  cmp r0, r1
    blo 3b
    bl main

leave:
    // the call to the debugger that ends the program: SYS_EXIT_EXTENDED, with a reason and this number. On a board without a
    // debugger it stops here
    mov r4, r0
    ldr r0, =stack_top
    mov sp, r0
    ldr r1, =0x20026
    push {r1, r4}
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
    ldr r1, =wyve_interrupt
    bx r1

// for a program that has no interrupts
.weak wyve_interrupt
.weak switched
.weak failed
.global stopped
.thumb_func
wyve_interrupt:
.thumb_func
switched:
.thumb_func
failed:
    b stopped
