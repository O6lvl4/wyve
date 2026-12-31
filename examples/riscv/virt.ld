/* QEMU's `virt` machine has its memory from 0x80000000 on. */
ENTRY(_start)
SECTIONS
{
    . = 0x80000000;
    .text : { *(.text.start) *(.text .text.*) }
    .rodata : { *(.rodata .rodata.* .srodata .srodata.*) }
    .data : { *(.data .data.* .sdata .sdata.*) }
    .bss : { *(.bss .bss.* .sbss .sbss.*) *(COMMON) }
    . = ALIGN(16);
    . += 0x10000;
    stack_top = .;
    /* what `--heap` may take: 1 MB */
    wyve_heap_start = .;
    . += 0x100000;
    wyve_heap_end = .;
    /DISCARD/ : { *(.eh_frame .eh_frame.*) }
}
