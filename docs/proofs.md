# Proofs and trust

`wyvec` is written in Wyve ([`selfhost/`](../selfhost/README.md)) since 0.7.0, and nothing is proven of its code. The theorems here are about the compiler in
Rattle from which it was carried over. That one is at the tag [`rattle-last`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/README.md), and `rattle/linux/proofs.sh` there checks them.
Up to 0.8.1 CI had both compile every program of the tests, and many that are made at random, and they had to give the same LLVM IR or the same mistake.

Arithmetic is abstract in every theorem. No algebraic law is assumed, not even
associativity, so the results hold for floats exactly.

## Proven

For kernels that `Kernel::verify` accepts, in the compiler in Rattle:

| Theorem | Says |
|---|---|
| `verified-vectorize-exact` | If the caller keeps its `restrict` promises, cutting an accepted loop into vector blocks of any widths, with any remainder, gives exactly the scalar result |
| `effect-writes` | Memory that no pointer in `writes(…)` leads to is never modified |
| `effect-reads` | Memory that `reads(…)` does not lead to cannot influence what is written |
| `bounds-safe` | With `@bounds`, no access falls outside live memory |

And for the crate `wyve`, which is all of that compiler but the part that calls C: it has no undefined
behavior, whatever source it is given.

Pointers may overlap. A kernel without `restrict` still has one defined result.

## Tested, not proven

- That a function returns or traps exactly when its source does, touches only live memory, and frees
  what it allocated.
- The lowering to blocks, and the optimizer: that neither changes a result or a trap.
- The programs for the matrix unit, and those on vectors for `@product` and `@scan`: that they give what
  the plain loops give.

The tests in [`tests/scripts`](../tests/scripts) run programs and refuse wrong ones, and have the oracle look at the machine code.

## Trusted

- For the proofs, Rattle: its prover, compiler and library. It is a research preview.
- That the compiler in Wyve does what the one in Rattle does, where no test has looked, or what has changed since 0.8.1: they are not compared any more. And that the `wyvec` which built it left nothing in it: each
  release says in `BUILT-BY` which one that was, and its second and third generation are the same, byte for byte.
- That files and packages are read and put together as they import each other, and that a
  package's hash is computed correctly.
- The parser and elaborator, including the rewriting of `&&`, `||`, `? :`, `switch`,
  `for … in`, `break`, `continue`, dictionaries, arrays of strings and
  blocks into what the core has.
- The printer: that it spells each construct as the LLVM instruction with the same meaning,
  lays structs out as said, and allocates and frees where the model does.
- That cutting a module in pieces leaves out no function. Tests compile every function by
  itself.
- LLVM. That vectorizing an accepted kernel is allowed is proven; that LLVM did it correctly is not.
- That the text of `exp` for LLVM works out what the oracle takes `exp` for. It compares the two bit by bit.
- For the matrix unit: that SME does what `selfhost/Matrix.wyv` takes it to do, and that the code runs on a
  machine that has the unit (and SME2, for `@product`) if the one that built it did. If there is
  no memory for the copies that `@product` makes the program traps, which the loops would not.
- For `threads:`: that threads which write apart from what the others touch do at once what they
  would do one after the other, and that `team.ll` runs every share once
  and waits for it. Tested with thousands of calls that sleep, wake and collide.
- For `@scan`: that `selfhost/EmittedScan.wyv` spells what it is meant to. `tests/scan.c` tries
  every length up to 200 and every place in it, next to memory that may not be read.
- The memory behind pools: `pool.ll`, written in LLVM IR and tested.
  To the oracle an array that grows always moves. The compiled one stays in place if there is
  room and nothing else leads to it, which the compiler decides and nothing proves.
- That `[x addObject:]` and `x[i]` on such an array become the right statements.
- Callers in other languages: `restrict` is true, `@bounds` and `@limit` are kept, and every
  `UInt64` is below 2^62. Without `@bounds`, also that a kernel's subscripts stay in range.
- The machine's stack, which has a limit. With a system, a program that goes too deep is stopped by the page behind the stack: each page of a
  frame is touched in turn (LLVM's `probe-stack`). With `--bare` and in WebAssembly there is no such page. If memory for a buffer runs out, the
  program traps.
- That output is collected and written in order, and that the system passes it on. Nothing is said about the output of a run that traps or
  never ends.

NaN payloads and the floating-point environment are not modelled. That a call keeps its
callee's `restrict` (WVN050) is checked, but not proven.

## `oracle`: testing what is trusted

`wyvec oracle` runs the machine code at `-O0`, `-O2` and `-O3`, and compares every bit,
including the padding around each buffer, with what the source means. `wyvec` works that out by itself, step by step and without
LLVM (`selfhost/Meaning.wyv` and `Oracle.wyv`).

```console
$ wyvec oracle examples/saxpy.wyv
oracle -O0: bit-exact (26 runs)
oracle -O2: bit-exact (26 runs)
oracle -O3: bit-exact (26 runs)
```

## `evidence`: what is known about an object file

`wyvec evidence f.wyv -o dir` writes `kernels.ll`, `kernels.o` and `evidence.json`. The last
has hashes of the source, IR, object and compiler, and a list of claims, among them:

- `tested`: on that very object file
- `validated`: outside checkers compared that very object file with the IR, for the lengths named
  and without rounding. Only there after [`experiment/tv`](../experiment/tv/) has run
- `assumed`: the caller's duty
- `open`: nobody has shown it. LLVM's correctness is one of these

`@profile(airborne)` refuses a kernel that leaves out an `@effect`, a length or a limit. It
also stops LLVM from replacing loops with library calls such as `memcpy`. The name states an
aim. It is not a certification.

## `why` and `diff`: which checks are left

A function is checked as it runs, and LLVM takes out the checks that it can show to be idle.
`wyvec why` says which ones stay, and on which line:

```
$ wyvec why tests/fast.wyv
+[Fast sum:count:from:]: a function. 3 checks written, 2 shown to be idle and gone, 1 left; 1 loop on vectors
  stays  line 28: `sum + xs[i]` fits `Int64`
  the caller sees to it that `xs` holds `n` elements
```

Name a function to see the ones that are gone as well. It compiles the same LLVM IR as `build`,
with one difference: each check gets a trap of its own, so that it can be told which are left.
That can change what LLVM makes of the code, so read it as a report, not as a proof.

`wyvec diff f.wyv` compares with the last commit, `wyvec diff f.wyv v1.2` with another one, and
`wyvec diff new.wyv old.wyv` with a file. It exits with 1 if something got worse: a check that
stays and did not before, a loop that no longer runs on vectors, a kernel that became a function,
a contract that was dropped, or one thing more that the caller has to see to. It exits with 2 if
the two cannot be compared. Nothing of the older version is run.

## `peak`: how close to the limit

`wyvec peak` measures a one-loop kernel with its data in the first-level cache. It compares
that with a loop that has the same number of loads, stores and float operations but no
dependences. On an Apple M4 Pro:

```console
$ wyvec peak examples/saxpy.wyv
arm64-apple-darwin25.3.0, vectors of 4 floats, measured per cycle: 2.99 loads, 2.00 stores, 3.99 float operations
Saxpy_saxpy_x_y_count_: 2 loads, 1 stores, 2 float operations per vector
  tightest single limit   5.98 elements per cycle (loads)
  ceiling for the mix     5.32 elements per cycle
  now, 8192 elements     5.28 elements per cycle, 99% of the ceiling
```

A kernel can ask for a share of the ceiling with `@peak(90%)`, or `@peak(90%, at: 1000000)` to be
measured with so many elements. `wyvec peak` then fails with WVN090 if it stays below, and says
what it could find to blame. No other command looks: `check` and the ones that build say so.
A missed goal is measured up to four times, and the shortest times count, as other work on the
machine can only make them longer.

For a function with `@product` the ceiling is what the matrix unit does with nothing but its
multiply-add instruction, times the number of threads, and `at:` is the number of rows and
columns, or 1000:

```console
Textbook_multiply_by_into_rows_inner_columns_: a product of 1000 by 1000 on the matrix unit
  ceiling                 1974 GFLOPS
  now                     1791 GFLOPS, 91% of the ceiling
```

A kernel's ceiling is for its mix of instructions. A rewrite that needs fewer, or a matrix unit,
could pass it. With `llvm-mca` on the path, or named by `WYVE_MCA`, `peak` also shows what
LLVM's table for the CPU expects.
