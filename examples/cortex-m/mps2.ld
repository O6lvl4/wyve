/* QEMU's `mps2-an385` (Cortex-M3) and `mps2-an386` (Cortex-M4). They have far more memory; this is as much as a small board has. */
MEMORY
{
    flash : ORIGIN = 0x00000000, LENGTH = 256K
    ram : ORIGIN = 0x20000000, LENGTH = 20K
}
