# On a Cortex-M

Three programs for a small board. Nothing is below them: no system, no C library. Each has 20 KB of memory or less, for its variables, the
stack and what `--heap` takes.

- [`clock.wyv`](clock.wyv): a timer interrupts the processor three times, and it sleeps in between.
- [`words.wyv`](words.wyv): strings, a dictionary and objects, with `--heap`.
- [`full.wyv`](full.wyv): there is no memory left, and the program stops.

```console
$ wyvec build clock.wyv --bare --target thumbv7m-none-eabi -o clock.ll
$ clang --target=thumbv7m-none-eabi -mcpu=cortex-m3 -c start.S -o start.o
$ llvm-irlink clock.ll start.o --target thumbv7m-none-eabi --cpu cortex-m3 --link-arg -Tmps2.ld --link-arg -Tsections.ld -o clock.elf
$ qemu-system-arm -M mps2-an385 -nographic -semihosting -kernel clock.elf
tick
tick
tick
done
```

[`llvm-irlink`](https://github.com/wyve-lang/llvm-irlink) takes what the processor has no instruction for, such as a division of 64 bits,
from Rust: `rustup target add thumbv7m-none-eabi`.

What a board has is in two files. A program names the first in its `#import`, and the second goes to `llvm-irlink`.

| Board | `#import` and `-T` | `--target` | `--cpu` | In QEMU |
|---|---|---|---|---|
| Cortex-M3 | `mps2.wyv`, `mps2.ld` | `thumbv7m-none-eabi` | `cortex-m3` | `-M mps2-an385` |
| Cortex-M4 | `mps2.wyv`, `mps2.ld` | `thumbv7em-none-eabihf` | `cortex-m4` | `-M mps2-an386` |
| BBC micro:bit, Cortex-M0, 16 KB | `microbit.wyv`, `microbit.ld` | `thumbv6m-none-eabi` | `cortex-m0` | `-M microbit` |

- [`start.S`](start.S): the table that the processor starts from, what puts the variables in their place, and what calls the method of an interrupt.
- [`sections.ld`](sections.ld): where in the memory all of it goes. The stack has 3 KB, and comes first: a program that needs more of it
  does not write over its variables but stops, as there is nothing before the memory. Only the `mps2` boards of QEMU let that pass. `--link-arg --defsym=stack_size=2048` asks for another size. `--heap` may take what is left.

How a [device](../../docs/language.md#devices) and an [interrupt](../../docs/language.md#interrupts) are written is the same as
[on a 64-bit Arm](../bare/README.md). An address has 32 bits here, and so have `Integer` and `UInteger`.

All of this has only been run in QEMU so far.
