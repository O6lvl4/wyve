# The race: Wyve may not lose

    python3 bench/race/race.py

Runs every case in C, without any check, in C++, in safe Rust, in Blood and in Wyve, in turns on the
same memory. It ends with an error if Wyve is more than 5% slower than one of them in each of three
goes, or if the results differ. Rust and Blood run if `rustc` and `blood` are there. Where a program in
C++ would be the one in C over again, there is none: that is all but the strings.

What is lost today stands in `debts.json`, with how far behind it is. That list only gets shorter:

- a case that is not in it may not be lost;
- one that is in it may not get worse;
- one that is in it and is no slower than C any more has to be taken out, or the race fails too.

C is `clang -O3` for this very processor, with `-ffp-contract=off`: turning `a * b + c` into one
rounding gives other results, and Wyve does it only where it is asked for. The cases named
`mixed` have no pattern that the processor could learn, as in sorting; the others repeat. Those that
repeat are marked `~`: they are there to read, and nothing is lost by them. What was won there was
often lost where nothing repeats, and that is how programs are.

`all the same` compares strings to their very end, where the others mostly differ early. With 1000 bytes for each, how
often a loop goes round may suit one way by luck, up to 5% on some machines; so there are lengths in no order as well.

Run it on a quiet Mac before a change to the compiler goes in: that is the race that counts. CI runs
it with `--report`: its machines are shared and differ from run to run, so there only a wrong result
is an error, and the times are there to read. The Linux list in
`debts.json` has the worst of six machines, by AMD and Intel, with and without AVX-512: on most of
them less is lost.

The functions of numbers (`numbers.wyv`) run in two ways: `of 4096 numbers` fills an array, where Wyve goes on
vectors, and `one after another` waits for each result before the next. C and Rust ask the system's library, whose last
places are its own, so results are compared to four digits; `tests/library.c` holds Wyve's to the exact ones.

`fibonacci` is not a measure of how fast calls are: the compiler puts one copy of a small
recursive function into itself, and LLVM then sees that two of the calls ask the same.

## Did a change make it faster?

    RATTLE=/path/to/rattle python3 bench/race/versus.py develop my-branch

This builds both and races them against each other in turns. Two runs of `race.py` do not tell,
unless they are on the same quiet machine. For Linux, start the workflow `versus`, which does it
on four machines:

    gh workflow run versus -f before=develop -f after=my-branch

Look at all the cases, not only at the one that was meant: a way to compare strings that made one
case 1.3 times faster made others up to three times slower.
