# wyvec, the Lean core

A second implementation of Wyve, in which the checker that runs is the
checker that is proven. It is small: today it covers `saxpy`-shaped kernels.
Anything else is refused by name (exit code 3), never skipped.

```console
$ cd lean && lake build              # compiles wyvec and checks every proof
$ .lake/build/bin/wyvec run    ../examples/saxpy.wyv
$ .lake/build/bin/wyvec run    tests/hello.wyv         # a program, with `int main(void)`
$ .lake/build/bin/wyvec oracle ../examples/saxpy.wyv   # LLVM vs the semantics, bit for bit
$ .lake/build/bin/wyvec evidence tests/airborne.wyv -o out   # deliverables + what is known of them
$ .lake/build/bin/wyvec peak ../examples/saxpy.wyv     # how close to the machine's limit
$ python3 test.py                    # RACKET=$(which racket) adds the cross-check
$ python3 mutate.py                 # weakening any check must break the proofs
```

A definition is either a **kernel** or a **function**. A kernel is refused unless
everything about it is proven. A function may use more of the language, and
what could go wrong is checked as it runs: an index past the declared length,
integer overflow and division by zero trap. Anything a kernel cannot express
makes the definition a function; asking for `@vectorize`, `@limit` or
`@profile` there is refused. `tests/find.wyv` has one of each in a file.

Functions add the other value types, arrays of them, results, local variables, `if`/`else`, `while`,
``return`, `%`, comparisons, nested loops, any `usize` subscript, and calls
(`[Iface label:arg …]`) to functions and kernels, recursion included. Every
array needs `@bounds`; passing one on checks that it is as long as the callee
expects.

A function may open with buffers, `int tmp[n];`: zeroed memory whose length
depends on the parameters, freed when the call ends.

`int *xs = [int alloc:n];` asks for zeroed memory that lives until the innermost
`@autoreleasepool { … }` around it closes, or, with none, until the caller's
does. A function may return such an array, part of it, or a string; `xs.length`
is its length. Using an array outside the pool it was made in is refused when
compiling, so there is no way to write a use after free, and nothing to check at
run time. A single array cannot be freed early. Arrays of structs cannot be
returned yet. In C, such a function returns `struct { T *data; int64_t length; }`,
valid until the C caller closes the pool it opened with `wyve_pool_open()`:
`tests/pools.c` shows how. Each thread has its own pools.

`fma(a, b, c)` is `a * b + c` rounded once. A length may be a product,
`@bounds(a: rows * columns)`, and a call may pass part of an array, `b + p * n`;
both are checked against the array's real length. `tests/matrix.wyv` multiplies
matrices with them: textbook loops, and a fast version that keeps the order of
additions. That the two agree bit for bit is tested, not proven.

`@outer(require)` on a function asks for the CPU's matrix unit (Arm SME). The
function is three plain loops, `Block add:times:to:…` in `tests/matrix.wyv`, and
they are its whole meaning; other loops are refused (WVN081). A block of up to
two vectors by two then runs as outer products in four tiles. `@transpose(require)` does the same for
two loops that turn rows into columns, up to two vectors of rows. Larger blocks, and
machines without the unit, run the loops. `wyvec` asks the machine it runs on;
`WYVE_SME=0` or `1` overrides it.

`@scan(require)` is for a loop that looks through bytes, and returns where it stops:

```objc
for (usize i = 0; i < n; i++) { if (a[i] >= low && a[i] != b[i]) { return i; } }
return n;
```

Any number of tests may be joined by `&&`; each compares a byte of an array, at `i`,
with another, a variable or a constant. It runs on 64, 16 or 8 bytes at a time, on any
CPU, and never reads past the arrays. `isEqualToString:`, `compare:`, `hasPrefix:`,
`hasSuffix:`, `indexOf:` and `indexOfString:` are built on it. `indexOfString:` looks for
the first and last byte of what it seeks together; on text made to defeat that, it takes
time in proportion to both lengths multiplied.

Conditions have `&&`, `||` and `!`, which run no more than they must. `break` and
`continue` leave the innermost loop. These four are rewritten into `if`, `while`
and a variable before the core sees them. The rewriting is trusted; a test holds
it against a C compiler.

`&`, `|`, `^`, `~`, `<<` and `>>` work on `int` and `usize`. `<<` drops the bits it
shifts out, `>>` keeps an `int`'s sign, and shifting by the width or more traps.
Types only change by a cast, `(int)`, `(usize)` or `(float)`, which traps if the
value, cut to a whole number, does not fit. As in C, `==` binds tighter than `&`.

`const usize BLOCK = 32;` between interfaces names a literal. Literals may be
hexadecimal.

The value types are `int` (32 bits), `usize` (64), `float`, `double`, `WYVInt64`,
and `WYVByte`, 0 to 255. C's `char` and `long` differ between machines and are
refused by name. `'a'` is a literal like any whole number, `1.0` is a `double` and
`1.0f` a `float`. `WYVByte` can be compared, stored and cast, but not added. An array
may hold any of these; a pointer never changes what it points at.

`@interface Ball : WYVStruct { float x; float speed; int hits; }` is a struct: a
value, not an object, laid out as in C. `Ball *balls` is an array of them,
`balls[i].x` a field, `Ball b = balls[i];` and `Ball b = {0.0f, 1.0f, 0};` make
copies, and a buffer may hold structs. In the model `balls` is one array per field,
which is why the theorems cover structs as they are. How the fields lie in memory is
the printer's business, trusted and tested, C's own layout included.

A struct's `@interface` may declare `-` methods, called as `[balls[i] moveBy:dt]`,
`[b energy]` or `[self bounce]`. `self` is a pointer to one struct. Which function runs
follows from the type, at compile time: there is no `isa`, no lookup, and no
inheritance. A method that does not change `self` also works on `const` structs.

`@layout(columns)` before a struct's `@interface` makes each field an array of its
own, in memory and at the C boundary, where a `Ball *` is then one pointer per field.
Nothing else in the source changes, and `layout_irrelevant` proves that nothing in
its meaning does. In columns `balls.x` can be passed as a `float *`, and a kernel can
take structs and work on their `float` fields. `@layout(rows)`, as C has it, is the
default.

`BOOL` is `YES` or `NO`. Every comparison is one, `if` and `while` take nothing else, and
it is never a number: `BOOL a = 1` and `a == 1` are refused. In memory and for C it is
`_Bool`.

A file with `int main(void) { … }` is a program: `wyvec run` runs it, and `wyvec exe` makes
an executable. `WYVLog(@"%@: %d of %zu, %.2f", name, i, n, x);` prints a line, and
`WYVPrint` stays on it. The format is a literal, taken apart and checked by the compiler:
`%@` takes a string, `%d` an `int`, a `WYVInt64` or a `BOOL` (1 or 0), `%zu` a `usize`, `%f` and `%.2f`
a `float` or a `double`, `%c` a `WYVByte`. All values are worked out before anything is
printed. Numbers are spelled by Wyve code in the prelude, which rounds exactly; a test
compares some 60,000 of them with C's `printf`. Output is not buffered, so what was printed
before a trap is not lost, and printing much in small pieces is slow. A function that
prints cannot have an `@effect`.

Not yet: structs by value or as results, arrays of structs as results, `else` in expressions (`?:`),
input, arguments of `main`, and arrays that grow.

Kernels support: `float` scalars, `float *`, `usize`; `@noalias`, `@effect`,
`@vectorize(require, width, interleave)`, `@bounds`, `@limit`,
`@profile(airborne)`; one level of `for` with `i < n` or `i + c < n`; `=` and `+=`;
`+ - * /` and `fma`; subscripts `i`, `i ± c` and constants.

`WYVString` is a string: bytes and their number, never changed and never copied.
`@"…"` is one, UTF-8, in constant memory. `name.length` counts bytes and `name[i]` is
a checked `WYVByte`. `WYVString part = [name substringFrom:i length:n];` names a part
of another string and `[WYVString withBytes:array length:n]` one in an array; both
keep to their own ends. The methods, from `isEqualToString:` to `intValue`, are
written in Wyve (`Wyve/Prelude.lean`), so the theorems cover them. For C a string is
a pointer and a length.

## Proven

Arithmetic is abstract in every theorem. No associativity or other algebraic
law is assumed, so the results hold for floats exactly.

| Theorem | Says |
|---|---|
| `verified_vectorize_exact` | For a caller that keeps its `@noalias` promises, cutting an accepted loop into vector blocks of any widths, with any remainder, gives exactly the scalar result |
| `effect_writes` | Memory that no pointer in `writes(…)` leads to is never modified |
| `effect_reads` | Memory that `reads(…)` does not lead to cannot influence what is written |
| `bounds_safe` | With `@bounds(x: n)`, a run that would stop at the first access outside live memory never stops |
| `airborne_apart` | With all lengths declared, `@noalias` asks only for slices that do not meet: different allocations, or different parts of one |
| `alloc_apart`, `free_stays_invalid` | A new allocation overlaps nothing live; a freed block is never valid again |
| `loop_limited` | With `@limit(n: K)`, a loop has a fixed ceiling on its iterations |
| `lowerKernel_correct` | The whole control-flow graph (blocks, phis, branches, wrapping 64-bit integers) halts, without undefined arithmetic, in the memory the source specifies |

A cell of memory has room for 64 bits and holds one element, whatever its type:
layout in bytes cannot be seen, as no pointer changes its type. That every array is
used as what it holds is checked (`Fn.typed`), and the oracle tests the addresses.

Memory is a set of allocated blocks, and a pointer is a block with a position in
it (`Core.lean`). Pointers may overlap: a kernel without `@noalias` still has
one defined result, and `oracle` checks it with buffers laid over each other.

For functions:

| Theorem | Says |
|---|---|
| `program_correct` | A call of the compiled program returns a value and memory, or traps, exactly when the source does, through any calls and recursion. So it also runs forever exactly when the source does |
| `compiled_correct` | The same of what is really compiled, which is the program after `Opt` |
| `opt_same` | The optimizer changes no result, no trap and no run without end |
| `program_safe` | No call, however deep, touches memory that is not live: neither beyond what it was passed, nor in a buffer after its call |
| `outer_correct` | For a caller that keeps `@bounds` and `@noalias`, a block that fits the matrix unit is left there exactly as the loops leave it, bit for bit, for any vector length, touching only live memory |
| `scan_correct` | For a caller that keeps `@bounds`, looking at many bytes at a time reads only live memory and returns what the loop would |
| `transpose_correct` | The same for `@transpose`, any number of columns |
| `layout_irrelevant` | A program means the same however its structs are laid out |
| `program_frees` | When a call returns, every buffer it or its callees allocated has been freed (in a program without pools and string constants) |
| `pool_frees` | When a pool closes, everything allocated since it was opened is dead, by whatever calls |
| `program_spares` | Whatever was live before a call is still live after it, pools or not |
| `printed_keeps` | Printing adds to the output, and changes no memory |
| `program_writes` | Blocks that no pointer in `writes(…)` points into are unchanged on return, whatever was called on the way |

`emitKernel` takes a `Verified` kernel, which cannot be built unless `verify`
returned true. `Proofs/Audit.lean` fails the build if any of these theorems
rests on `sorry` or a nonstandard axiom.

## Trusted

- Lean's kernel, compiler and runtime.
- The parser and elaborator (`Parse`, `Elab`).
- The printer (`Emit`): that each construct of `Cfg` is spelled as the LLVM
  instruction whose meaning `Cfg` gives it, plus attributes and metadata.
- For the matrix unit: that SME's instructions do what `Sme.lean` says, that
  `EmitSme` spells its program and guard correctly, and that the machine the
  code runs on has the unit if the one that built it did.
- For `@scan`: that `EmitScan` spells the stages of `Scan.lean`. `tests/scan.c` tries every
  length up to 200 and every place in it, next to memory that may not be read.
- LLVM. `verified_vectorize_exact` says vectorizing is *allowed*, not that LLVM did it correctly.
- The caller: `@noalias` is true, `@bounds` lengths and `@limit`s are honored.
  Every `usize` argument is below 2^62. Without `@bounds`, also that
  subscripts stay in range.
- The stack: the model has no limit on call depth, the machine does.
- Memory for buffers: the model never runs out; the compiled code traps if it does.
- That each call allocates on entry and frees before every `ret` as printed.
- The pools' memory: that `poolRuntime` in `EmitFn` hands out zeroed arrays that do not
  overlap, and takes back what a closed pool held. It is written in LLVM IR, and tested.
- That passing pointers on keeps a callee's `@noalias` (WVN050) is checked, not proven.
- Output: that `WYVOutput_print` hands its bytes to the system once each, and the system
  passes them on. `program_correct` covers what a run that returns has printed; of a run
  that traps or never ends it says nothing about the output.
- NaN payloads and the floating-point environment are not modelled.

`oracle` tests, and does not prove, the printer and LLVM: it runs the machine
code at `-O0`, `-O2` and `-O3` on 26 sizes and compares every bit, including
the padding around each buffer, with the semantics evaluated in Lean.

## `Opt`

Before LLVM sees a function, `Wyve/Opt.lean` works out two things LLVM does not:

- **Which counter stays behind which.** In a partition `at` never passes `i`, so a check of
  `i` covers `at`. The fact goes to LLVM as `llvm.assume`, which then drops the check.
- **Sums that cannot overflow.** Up to 2^31 `int`s or `WYVByte`s, added to something within
  2^61 of zero, fit a `WYVInt64`. A test ahead of the loop decides; past it the additions are
  unchecked, and LLVM vectorizes them. Otherwise the checked loop runs.

An assumption that is false would be undefined behaviour, so this is only as good as its
proof: `opt_same`. `bench/blood` has what it gains.

## `@profile(airborne)` and `evidence`

The profile refuses (WVN080) a kernel with an array lacking `@bounds`, a loop
lacking a ceiling, or no `@effect`. It also stops LLVM from replacing loops
with library calls such as `memcpy`.

`evidence` writes `kernels.ll`, `kernels.o` and `evidence.json`: hashes of the
source, IR, object and compiler, and every claim marked `proven` (in Lean, for
all inputs), `tested` (on that very object), `assumed` (the caller's duty) or
`open` (nobody has shown it). LLVM's correctness is `open`, and stays so until
its output is validated. The name states an aim; it is not a certification.

## `peak`

For a kernel that is one loop, `peak` reports elements per cycle with all data
in the first-level cache, against a ceiling it measures on the spot: a loop
with the same number of vector loads, stores and float operations, and no
dependences. With `llvm-mca` on the path (or named by `WYVE_MCA`) it also shows
what LLVM's table for the CPU expects. On an M4 Pro, 2026-12-28, LLVM 23.1.7's
table still describes a much older core, and expects half of what `saxpy` reaches:

| | elements per cycle |
|---|---|
| tightest single limit (3 loads per cycle) | 5.98 |
| ceiling for the mix | 5.32 |
| LLVM's table | 2.67 |
| `saxpy`, 8192 elements | 5.26 (99%) |

The ceiling is for this instruction mix and 128-bit (x86: 256-bit) vectors. A
rewrite needing fewer instructions, or a matrix unit such as SME, could pass it.
Data beyond the first-level cache is not covered.

## Differences from the Racket version

- `@bounds` also proves `x[i + c]` when the loop is narrowed to match
  (`i + 1 < n`); Racket refuses every offset.
- `@limit`, `@profile`, `while` and recursion exist only here.
- `int` arithmetic traps on overflow; in Racket it wraps unless `@checked`.
- `*.wyv` features not listed above are not implemented yet.
