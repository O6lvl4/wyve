# On a Cortex-M4

`clock.wyv` has a timer interrupt the processor three times, on QEMU's `mps2-an386` board. Nothing is below it: no system, no C library.

```console
$ wyvec build clock.wyv --bare --target thumbv7em-none-eabihf -o clock.ll
$ clang --target=thumbv7em-none-eabihf -mcpu=cortex-m4 -c start.S -o start.o
$ llvm-irlink clock.ll start.o --target thumbv7em-none-eabihf --cpu cortex-m4 --link-arg -Tmps2.ld -o clock.elf
$ qemu-system-arm -M mps2-an386 -nographic -semihosting -kernel clock.elf
tick
tick
tick
done
```

[`llvm-irlink`](https://github.com/wyve-lang/llvm-irlink) takes what the processor has no instruction for, such as a division of 64 bits,
from Rust: `rustup target add thumbv7em-none-eabihf`.

- [`clock.wyv`](clock.wyv): the program. How a [device](../../docs/language.md#devices) and an [interrupt](../../docs/language.md#interrupts)
  are written is the same as [on a 64-bit Arm](../bare/README.md).
- [`start.S`](start.S): the table that the processor starts from, and what calls the method of an interrupt.
- [`mps2.ld`](mps2.ld): where in the memory all of it goes, and which part `--heap` may take.

An address has 32 bits here, and so have `Integer` and `UInteger`. For a board of your own the addresses in these files are others, and
`start.S` has to copy the variables from the flash memory first. This has only been run in QEMU so far.
