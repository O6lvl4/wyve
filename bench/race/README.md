# The race: Wyve may not lose

    build/wyvec run bench/race/speed.wyv

Runs every case in C, without any check, in C++, in safe Rust, in Blood and in Wyve, in turns on the
same memory. It ends with an error if Wyve is more than 5% slower than one of them in each of three
goes, or if the results differ. Rust, Blood and Zig run if `rustc`, `blood` and `zig` are there. Where a program in
C++ would be the one in C over again, there is none: that is all but the strings.

What is lost today stands in `debts.json`, with how far behind it is. That list only gets shorter:

- a case that is not in it may not be lost;
- one that is in it may not get worse;
- one that is in it and is no slower than C any more has to be taken out, or the race fails too.

C is `clang -O3` for this very processor, with `-ffp-contract=off`: turning `a * b + c` into one
rounding gives other results, and Wyve does it only where it is asked for. The cases named
`mixed` have no pattern that the processor could learn, as in sorting; the others repeat. Those that
repeat are marked `~`: they are there to read, and nothing is lost by them. What was won there was
often lost where nothing repeats, and that is how programs are. The numbers in `sum a 1 MB list` have six digits each: Wyve takes a seventh of C's
time there, and three quarters of it with 1 to 6 digits, in `sum a 1 MB list, mixed`. In short lists that are
`mostly alike` nine numbers of ten have five digits. On x86 a way without jumps wins where each length is
random and takes up to three times as long as C there, so short lists go with jumps. With `int`, in `largest of`, they do not yet.

`all the same` compares strings to their very end, where the others mostly differ early. With 1000 bytes for each, how
often a loop goes round may suit one way by luck, up to 5% on some machines; so there are lengths in no order as well.

Run it on a quiet Mac before a change to the compiler goes in: that is the race that counts. CI runs
it with `--report`: its machines are shared and differ from run to run, so there only a wrong result
is an error, and the times are there to read. The Linux list in
`debts.json` has the worst of six machines, by AMD and Intel, with and without AVX-512: on most of
them less is lost.

The functions of numbers (`numbers.wyv`) run in two ways: `of 4096 numbers` fills an array, where Wyve goes on
vectors, and `one after another` waits for each result before the next, of 131072 numbers: 4096 again and again
are learned by the processor, and then the branches in the system's functions cost nothing. C and Rust ask the system's library, whose last
places are its own, so results are compared to four digits; `tests/library.c` holds Wyve's to the exact ones.

`fibonacci` is not a measure of how fast calls are: the compiler puts one copy of a small
recursive function into itself, and LLVM then sees that two of the calls ask the same.

## Zig

It runs if `zig` is there, or `ZIG` says where, with `ReleaseFast`, so without its checks. Zig 0.16 and 0.17 put no loop on vectors, to
work around a bug in LLVM ([release notes](https://ziglang.org/download/0.17.0/release-notes.html)). That is why it is so far behind in `scale`,
`move` and `sum 20000 ints`, and says little of the language. 0.15.2 still did, and is even with Wyve there. On an M4 Pro (busy, 2026-12-30)
Wyve took at most 1.01 times as long as either in any case that counts. For 0.15.2 on a new macOS: `std.mem.find` is `std.mem.indexOf` there, and it wants
`-target aarch64-macos.15.0`.

`balls.wyv` draws a ball for each language, as quick as it was measured.

## Did a change make it faster?

    build/wyvec run bench/race/versus.wyv -- develop my-branch

This builds both and races them against each other in turns. Two runs of `speed.wyv` do not tell,
unless they are on the same quiet machine. For Linux, start the workflow `versus`, which does it
on four machines:

    gh workflow run versus -f before=develop -f after=my-branch

Look at all the cases, not only at the one that was meant: a way to compare strings that made one
case 1.3 times faster made others up to three times slower.
