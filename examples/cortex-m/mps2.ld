/* QEMU's `mps2-an386` board: the program from 0 on, and 4 MB of memory from 0x20000000 on. */
ENTRY(start)
SECTIONS
{
    . = 0x00000000;
    .text : { KEEP(*(.vectors)) *(.text .text.*) *(.rodata .rodata.*) }
    . = 0x20000000;
    .data : { *(.data .data.*) }
    .bss : { *(.bss .bss.*) *(COMMON) }
    . = ALIGN(16);
    . += 0x4000;
    stack_top = .;
    /* what `--heap` may take: 256 KB */
    wyve_heap_start = .;
    . += 0x40000;
    wyve_heap_end = .;
    /DISCARD/ : { *(.ARM.exidx .ARM.exidx.*) }
}
