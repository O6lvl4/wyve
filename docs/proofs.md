# Proofs and trust

`lake build` in `lean/` checks every proof, and fails if a main theorem rests on `sorry` or an
unusual axiom (`Wyve/Proofs/Audit.lean`).
`lean/mutate.py` weakens the checker and the lowering, one change at a time, and requires
that the proofs break.

Arithmetic is abstract in every theorem. No algebraic law is assumed, not even
associativity, so the results hold for floats exactly.

## Proven

For kernels:

| Theorem | Says |
|---|---|
| `verified_vectorize_exact` | If the caller keeps its `@noalias` promises, cutting an accepted loop into vector blocks of any widths, with any remainder, gives exactly the scalar result |
| `effect_writes` | Memory that no pointer in `writes(…)` leads to is never modified |
| `effect_reads` | Memory that `reads(…)` does not lead to cannot influence what is written |
| `bounds_safe` | With `@bounds`, no access falls outside live memory |
| `airborne_apart` | With all lengths declared, `@noalias` asks only that the slices do not meet. They may be parts of one allocation |
| `loop_limited` | With `@limit(n: K)`, a loop has a fixed ceiling on its iterations |
| `lowerKernel_correct` | The control-flow graph halts, without undefined arithmetic, in the memory the source specifies |

For functions:

| Theorem | Says |
|---|---|
| `program_correct` | A compiled call returns a value and memory, or traps, exactly when the source does, through any calls and recursion |
| `program_safe` | No call, however deep, touches memory that is not live |
| `program_writes` | Blocks that no pointer in `writes(…)` points into are unchanged on return |
| `program_frees` | When a call returns, every buffer it or its callees allocated has been freed. This is for programs without pools and string constants |
| `pool_frees`, `program_spares` | A pool that closes ends everything allocated since it was opened, by whatever calls. What was live before a call stays live after it |
| `grow_keeps` | An array that grew holds what it held and then zeros, is as long as asked, and changed nothing else in memory |
| `compiled_correct`, `opt_same` | `program_correct` holds for what is really compiled: the optimizer changes no result, no trap and no run without end |
| `alloc_apart`, `free_stays_invalid` | A new allocation overlaps nothing live; a freed block is never valid again |
| `product_correct` | If the caller keeps `@bounds` and `@noalias`, a whole matrix product on the matrix unit, or on vectors where there is none, of any size and with its copies of `a` and `b`, gives exactly what the textbook's loops give |
| `product_parts` | Shares of the rows that leave none out, done one after the other in any order, each with copies of its own, give what the whole does |
| `outer_correct`, `transpose_correct` | If the caller keeps `@bounds` and `@noalias`, a block on the matrix unit ends up exactly as the loops would leave it |
| `scan_correct` | If the caller keeps `@bounds`, looking at many bytes at a time reads only live memory and returns what the loop would |
| `layout_irrelevant` | A program means the same however its structs are laid out |
| `take_keeps`, in `call_behaves` | An array that a function could grow comes back as a live one: new, or part of one that was passed, and never a buffer of the call that ended |
| `ask_keeps`, `ask_some` | Whatever the system answers when it is asked to print, read, write or open something, it changes no memory but the array it is given to fill. The theorems about programs hold for any answers, and say that the same is asked in the same order |

Pointers may overlap. A kernel without `@noalias` still has one defined result.

## Trusted

- Lean's kernel, compiler and runtime.
- That files and packages are read and put together as they import each other, and that a
  package's hash is computed correctly.
- The parser and elaborator, including the rewriting of `&&`, `||`, `? :`, `switch`,
  `for … in`, `break`, `continue`, dictionaries, arrays of strings and
  blocks into what the core has.
- The printer: that it spells each construct as the LLVM instruction with the same meaning,
  lays structs out as said, and allocates and frees where the model does.
- That cutting a module in pieces leaves out no function. Tests compile every function by
  itself.
- LLVM. That vectorizing is allowed is proven; that LLVM did it correctly is not.
- That the text of `exp` for LLVM works out what `exp32` in `Main.lean` does. The theorems take `exp` for
  any function, as they do sums and products; the oracle compares the two bit by bit.
- For the matrix unit: that SME does what `Sme.lean` says, and that the code runs on a
  machine that has the unit (and SME2, for `@product`) if the one that built it did. The copies
  that `@product` makes are two blocks in the model, and two parts of one piece of a pool in
  the compiled code. If there is no memory for them the program traps, which the loops would not.
- For `@product` without the unit: that `EmitVec.lean` spells that same program on vectors of four.
- For `threads:`: that threads which write apart from what the others touch do at once what they
  would do one after the other, and that `Team.lean`, written in LLVM IR, runs every share once
  and waits for it. Tested with thousands of calls that sleep, wake and collide.
- For `@scan`: that `EmitScan.lean` spells the stages of `Scan.lean`. `lean/tests/scan.c` tries
  every length up to 200 and every place in it, next to memory that may not be read.
- The memory behind pools: `poolRuntime` in `EmitFn.lean`, written in LLVM IR and tested.
  In the model an array that grows always moves. The compiled one stays in place if there is
  room and nothing else leads to it, which `Fn.alone` decides and nothing proves.
- That `[x addObject:]` and `x[i]` on such an array become the right statements of the core
  (`addTo` and `inside` in `ElabFn.lean`). Whatever they become cannot leave the memory.
- Callers in other languages: `@noalias` is true, `@bounds` and `@limit` are kept, and every
  `WYVUInt64` is below 2^62. Without `@bounds`, also that a kernel's subscripts stay in range.
- The machine's stack, which the model does not limit. If memory for a buffer runs out, the
  program traps.
- That output is collected and written in order, and that the system passes it on. Nothing is said about the output of a run that traps or
  never ends.

NaN payloads and the floating-point environment are not modelled. That a call keeps its
callee's `@noalias` (WVN050) is checked, but not proven.

## `oracle`: testing what is trusted

`wyvec oracle` runs the machine code at `-O0`, `-O2` and `-O3`, and compares every bit,
including the padding around each buffer, with the semantics evaluated in Lean.

```console
$ wyvec oracle examples/saxpy.wyv
oracle -O0: bit-exact (26 runs)
oracle -O2: bit-exact (26 runs)
oracle -O3: bit-exact (26 runs)
```

## `evidence`: what is known about an object file

`wyvec evidence f.wyv -o dir` writes `kernels.ll`, `kernels.o` and `evidence.json`. The last
has hashes of the source, IR, object and compiler, and a list of claims, among them:

- `proven`: in Lean, for all inputs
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
  stays  line 28: `sum + xs[i]` fits `WYVInt64`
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

## `proofs/`: rules for schedules

`proofs/` is a separate Lean project, using Mathlib. It shows that rules for a dependence check,
`@parallel`, `@interchange` and `@tile` are sound. They are those of the earlier Racket compiler;
`wyvec` does not have these contracts yet. CI does not build it.
