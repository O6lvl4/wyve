/* What is the same on each board, after the `MEMORY` of one. `--defsym=stack_size=2048` asks for another stack. */
ENTRY(start)
stack_bytes = DEFINED(stack_size) ? stack_size : 3K;
SECTIONS
{
    .text : { KEEP(*(.vectors)) *(.text .text.*) *(.rodata .rodata.*) } > flash
    /* the stack is first: what needs more of it does not write over the variables, but leaves the memory. Where a board has nothing there,
       that stops the program. QEMU's `mps2` boards are not so: they forget what is written there */
    .stack (NOLOAD) : { *(.stacks) . = . + stack_bytes; . = ALIGN(8); stack_top = .; } > ram
    .data : { . = ALIGN(8); data_start = .; *(.data .data.*) . = ALIGN(8); data_end = .; } > ram AT > flash
    data_from = LOADADDR(.data);
    .bss (NOLOAD) : { bss_start = .; *(.bss .bss.*) *(COMMON) . = ALIGN(8); bss_end = .; } > ram
    /* what `--heap` may take: all that is left */
    wyve_heap_start = bss_end;
    wyve_heap_end = ORIGIN(ram) + LENGTH(ram);
    /DISCARD/ : { *(.ARM.exidx .ARM.exidx.*) }
}
