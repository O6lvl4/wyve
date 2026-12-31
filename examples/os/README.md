# A small operating system

Tasks that take turns, a clock, files in memory, and a shell on the serial port, all in Wyve. It runs on a Cortex-M0 with 16 KB of memory
(a BBC micro:bit) and on a Cortex-M3 with 20 KB, in QEMU. Nothing is below it but [`start.S`](../cortex-m/start.S), 80 lines that put the
variables in their place and call `main`.

```console
> help
ps  stop N  beat  primes N  ls  write NAME TEXT  cat NAME  rm NAME  uptime  off
> write hello Wyve writes this
> cat hello
Wyve writes this
> beat
task 2
> beat 5
primes 20000
task 3
> 2262 primes up to 20000
ps
1 shell 142
2 beat 1
```

- [`os.wyv`](os.wyv): the shell and its files, and `main`.
- [`programs.wyv`](programs.wyv): two programs to start from the shell. A new one is an object that is a `Program`.
- [`kernel.wyv`](kernel.wyv): the tasks. The kernel asks each whose time has come to do a `step`, which says when it wants to go on: at once, after
  some milliseconds, at the next key, or never. If nobody has anything to do, the processor sleeps.
- [`board.wyv`](board.wyv): the serial port and the timer of QEMU's `mps2-an385`. Both are read by interrupts.
- [`microbit.wyv`](microbit.wyv): the same for a BBC micro:bit. To build for one, copy it over `board.wyv`.

```console
$ wyvec build os.wyv --bare --heap --target thumbv7m-none-eabi -o os.ll
$ clang --target=thumbv7m-none-eabi -mcpu=cortex-m3 -c ../cortex-m/start.S -o start.o
$ llvm-irlink os.ll start.o --target thumbv7m-none-eabi --cpu cortex-m3 --link-arg -T../cortex-m/mps2.ld --link-arg -T../cortex-m/sections.ld -o os.elf
$ qemu-system-arm -M mps2-an385 -nographic -semihosting -kernel os.elf
```

For a micro:bit it is `thumbv6m-none-eabi`, `cortex-m0`, `microbit.ld` and `-M microbit`. See [`examples/cortex-m`](../cortex-m/README.md).

**What it does not do**
- **A task has to give the others their turn.** One that never comes back from its `step` stops everything. To take the processor away from a task,
  each needs a stack of its own.
- Nothing keeps one task out of the memory of another. When the memory is used up, all of it stops.
- The files are gone when it is switched off, and a program is part of the system when that is built.
- It has not been run on a real board yet.
