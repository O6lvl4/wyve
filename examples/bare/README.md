# Without an operating system

`hello.wyv` writes a line to the serial port of QEMU's `virt` machine. Nothing is below it: no system, no C library.

```console
$ wyvec build hello.wyv --bare -o hello.ll
$ clang --target=aarch64-none-elf -mstrict-align -O2 -ffreestanding -nostdlib -fuse-ld=lld \
    -Wno-override-module -T virt.ld start.S hello.ll -o hello.elf
$ qemu-system-aarch64 -M virt -cpu cortex-a53 -nographic -nic none -semihosting -kernel hello.elf
hello from Wyve, and no system below
```

This takes LLVM's `lld`, which Apple's clang does not bring along. On Debian it is
`apt install clang lld qemu-system-arm`.

- [`hello.wyv`](hello.wyv): the program. The port is a [device](../../docs/language.md#devices).
- [`clock.wyv`](clock.wyv): three ticks, a second apart, each from an [interrupt](../../docs/language.md#interrupts). It is built
  and run in the same way.
- [`bounce.wyv`](bounce.wyv): two values that an interrupt changes together, and that are read together.
- [`memory.wyv`](memory.wyv): strings, a dictionary and a tree. It is built with `--bare --heap`.
- [`start.S`](start.S): the first instructions, which make a stack and call `main`, and what an interrupt goes through before it gets
  to its method. What `main` returns is what QEMU
  ends with. If a check fails, such as an index past the end, that is 133.
- [`virt.ld`](virt.ld): where in the memory all of it goes, and which part `--heap` may take.

`--bare` refuses what needs a system: `Log`, files, and, without `--heap`, strings, arrays and objects that are made as the program
runs.
What a machine has besides this, such as barriers and tables of pages, Wyve cannot say yet. On a real processor what is `Shared`
needs the memory to be set up as ordinary, cached memory first, which `start.S` does not do.
