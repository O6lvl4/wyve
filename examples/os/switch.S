// From one stack to another, on a Cortex-M0 or M3. `main` has the stack it always had, and each worker one of its own. `main` asks for the
// exception PendSV to let a worker go on, and an interrupt asks for it to come back to `main`, whatever the worker is doing.
//
// Who goes on is not decided here but in `workers.wyv`: `[Turns next]` and `[Turns back]`.
.syntax unified
.thumb

.set WORKERS, 2
.set ROOM, 1024                 // bytes for the stack of each

.section .stacks, "aw", %nobits
.balign 8
stacks:
.space WORKERS * ROOM

.bss
.balign 4
current:
.space 4
saved:                          // how far the stack of each worker goes, from the first one on
.space 4 * (WORKERS + 1)

.text
.thumb_func
.global switched
switched:
    // the processor has put r0 to r3, r12, lr, pc and the flags on the stack that was in use. The rest is done here
    mov r0, lr
    movs r1, #4
    tst r0, r1
    bne from_worker

from_main:
    push {r4-r7, lr}
    mov r0, r8
    mov r1, r9
    mov r2, r10
    mov r3, r11
    push {r0-r3}
    sub sp, #4                  // a stack is even in 8 bytes where something is called
    bl Turns_next               // the number of the worker, from 1 on, and 256 more if it is to start afresh
    cmp r0, #0
    beq to_main
    uxtb r4, r0
    ldr r5, =current
    str r4, [r5]
    lsrs r0, r0, #8
    beq goes_on

    // afresh: as if it had been interrupted just before the first instruction of `[Workers run:number]`
    ldr r1, =stacks
    ldr r2, =ROOM
    muls r2, r4, r2
    adds r1, r1, r2
    subs r1, r1, #32
    str r4, [r1]
    ldr r2, =ended
    str r2, [r1, #20]
    ldr r2, =Workers_run_
    lsrs r2, r2, #1
    lsls r2, r2, #1
    str r2, [r1, #24]
    movs r2, #1
    lsls r2, r2, #24
    str r2, [r1, #28]
    b to_worker

goes_on:
    ldr r5, =saved
    lsls r4, r4, #2
    ldr r1, [r5, r4]
    adds r1, r1, #16
    ldm r1!, {r4-r7}
    mov r8, r4
    mov r9, r5
    mov r10, r6
    mov r11, r7
    subs r1, r1, #32
    ldm r1!, {r4-r7}
    adds r1, r1, #16
to_worker:
    msr psp, r1
    ldr r0, =0xFFFFFFFD         // back from the exception, with the other stack
    bx r0

from_worker:
    mrs r0, psp
    subs r0, r0, #32
    ldr r1, =current
    ldr r1, [r1]
    lsls r1, r1, #2
    ldr r2, =saved
    str r0, [r2, r1]
    stm r0!, {r4-r7}
    mov r4, r8
    mov r5, r9
    mov r6, r10
    mov r7, r11
    stm r0!, {r4-r7}
    bl Turns_back
to_main:
    add sp, #4
    pop {r0-r3}
    mov r8, r0
    mov r9, r1
    mov r10, r2
    mov r11, r3
    pop {r4-r7, pc}

// The work is done, and the kernel does not let this one go on again.
.thumb_func
ended:
    b ended
