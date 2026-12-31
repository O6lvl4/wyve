# On a RISC-V

[`memory.wyv`](memory.wyv) has strings, a dictionary and objects on QEMU's `virt` machine with a RISC-V of 64 bits, in the mode of a kernel.
Nothing is below it: no system, no C library.

```console
$ wyvec build memory.wyv --bare --heap --target riscv64gc-unknown-none-elf -o memory.ll
$ clang --target=riscv64-unknown-elf -march=rv64gc -mabi=lp64d -mcmodel=medany -O2 -ffreestanding -nostdlib -fuse-ld=lld \
    -Wno-override-module -T virt.ld start.S memory.ll -o memory.elf
$ qemu-system-riscv64 -M virt -bios none -nographic -kernel memory.elf
4 words, `be` 2 times
20700 after 200 turns
```

- [`start.S`](start.S): the first instructions, which leave the mode of the machine and call `main`. A check that fails ends QEMU with 133.
- [`virt.ld`](virt.ld): where in the memory all of it goes, and which part `--heap` may take.

`start.S` has nothing for interrupts yet. It has only been run in QEMU. A larger use is [xv6-wyve](https://github.com/wyve-lang/xv6-wyve),
the kernel of MIT's xv6 on its way from C to Wyve.
