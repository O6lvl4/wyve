# A small operating system

Tasks, a clock, files in memory, and a shell on the serial port. It runs on a Cortex-M0 with 16 KB of memory (a BBC micro:bit) and on a
Cortex-M3 with 20 KB, in QEMU. All of it is in Wyve but for two files of assembly: [`start.S`](../cortex-m/start.S), which puts the variables
in their place and calls `main`, and [`switch.S`](switch.S), which goes from one stack to another.

`spin` is a loop without an end, `while (YES) { }`. The timer takes the processor away from it, so the shell answers all the same:

```console
> spin
task 2
> write hello I am still here
> cat hello
I am still here
> primes 20000
task 3
> 2262 primes up to 20000
ps
1 shell 134
2 spin 142
```

A worker that fails ends alone, and the others go on. `crash` asks for the fifth of four numbers, and `dive` calls itself without an end:

```console
> crash
task 4
> task 4 (crash) has failed at 0x3736
dive
task 5
> task 5 (dive) has used up its stack
ps
1 shell 180
2 spin 190
```

`llvm-nm -n os.elf` says which method is at that place.

- [`os.wyv`](os.wyv): the shell and its files, and `main`.
- [`programs.wyv`](programs.wyv): programs to start from the shell. A new one is an object that is a `Program`.
- [`kernel.wyv`](kernel.wyv): the tasks. The kernel asks each whose time has come to do a `step`, which says when it wants to go on: at once, after
  some milliseconds, at the next key, or never. If nobody has anything to do, the processor sleeps.
- [`workers.wyv`](workers.wyv): two workers for what takes long, each with a stack of its own. They are ordinary methods and need not stop by themselves.
- [`turns.wyv`](turns.wyv): how `main` gives a worker the processor for 10 milliseconds, and how the timer or a key takes it back.
- [`board.wyv`](board.wyv): the serial port and the timer of QEMU's `mps2-an385`. Both are read by interrupts.
- [`microbit.wyv`](microbit.wyv): the same for a BBC micro:bit. To build for one, copy it over `board.wyv`.

```console
$ wyvec build os.wyv --bare --heap --target thumbv7m-none-eabi -o os.ll
$ clang --target=thumbv7m-none-eabi -mcpu=cortex-m3 -c ../cortex-m/start.S -o start.o
$ clang --target=thumbv7m-none-eabi -mcpu=cortex-m3 -c switch.S -o switch.o
$ llvm-irlink os.ll start.o switch.o --target thumbv7m-none-eabi --cpu cortex-m3 --link-arg -T../cortex-m/mps2.ld --link-arg -T../cortex-m/sections.ld -o os.elf
$ qemu-system-arm -M mps2-an385 -nographic -semihosting -kernel os.elf
```

For a micro:bit it is `thumbv6m-none-eabi`, `cortex-m0`, `microbit.ld` and `-M microbit`. See [`examples/cortex-m`](../cortex-m/README.md).

**What it does not do**
- **A worker cannot make strings, arrays or objects.** It may be stopped in the middle of that, and there is one memory for all.
  [`@interruptible`](../../docs/language.md#without-a-system) in front of `run:` has `wyvec` refuse it.
- **A `step` has to come to an end.** Only a worker is stopped by the timer. There are two, with 1 KB for the stack of each.
- It is not for a Cortex-M4 with a unit for floats, whose registers `switch.S` does not keep.
- **Only a worker can fail alone.** When a check fails in the shell or in a `step`, or the memory for strings and objects is used up, all of it stops.
- Nothing keeps one task out of the memory of another, but for the stacks on a Cortex-M3. A Cortex-M0 has no unit that guards memory: there the
  second worker writes over the stack of the first when it needs more than its own, and both fail.
- The files are gone when it is switched off, and a program is part of the system when that is built.
- It has not been run on a real board yet.
