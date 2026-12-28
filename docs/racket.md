# The Racket compiler

The first Wyve compiler, in `racket/`. It compiles kernels only, but has contracts that the
Lean one does not have yet: schedules, batching and explicit vectors. Its checker is tested,
not proven; [`proofs/`](proofs.md#proofs-the-racket-compilers-rules) shows some of its rules
sound.

```console
$ raco pkg install --link --auto -n wyve ./racket
$ racket -l wyve/cli -- check examples/saxpy.wyv
```

| Command | Does |
|---|---|
| `check` | Checks the contracts |
| `build f.wyv -o f.ll` | Writes LLVM IR |
| `talk` | Compiles with `clang`, and compares its remarks with the contracts |
| `run` | `talk`, then runs the kernels |
| `tune` | Tries widths and interleaves, measures them, and suggests the best |

The [release binaries](https://github.com/O6lvl4/wyve/releases) need no Racket.

A `.wyv` file that starts with `#lang wyve` runs by itself: `racket examples/live.wyv`.

## Contracts

| Contract | Says |
|---|---|
| `@noalias`, `@effect`, `@bounds` | As in [the language](language.md#contracts) |
| `@vectorize(require, width: 8, interleave: 4, predicate, scalable)` | The loop must be vectorized like this |
| `@vectorize(disable)` | The loop must stay scalar |
| `@vectorize(manual, width: 8)` | `wyvec` writes the vector loop itself |
| `@unroll(require, count: 4)` | The loop must be unrolled |
| `@fp(reassoc)` | Allows reordering float sums. Also `contract`, `nsz`, `arcp`, `afn`, `nnan`, `ninf` |
| `@tile(i: 64, j: 64)` | Works through the loops in blocks |
| `@interchange(p, j)` | Swaps two loops of a sum |
| `@parallel(i)` | Spreads the iterations over the cores, through Apple's Dispatch |
| `@batch(8)` | Runs a kernel written for one signal on 8 at once |
| `@simd` | Straight-line vector code: `floatN`, `a[i : N]`, `shuffle`, `cmul` |
| `@align(64)` | On a parameter: the pointer is aligned |
| `@stream` | Stores to arrays that are only written bypass the cache |
| `@checked` | Overflow, division by zero and casts out of range trap |

`@tile`, `@interchange` and `@parallel` do not change the result by a bit. `@fp` may.

## Differences from the Lean compiler

- Without `@checked`, `int` arithmetic wraps, and division by zero is undefined. In Lean it
  traps.
- `@bounds` proves only `x[i]` for `i < n`. Lean also takes `x[i + 1]` when the loop is
  narrowed to match.
- There are no structs, strings, `while`, recursion or programs with `main`.
- It has the math functions `min`, `max`, `abs`, `sqrt` and `exp`.

## REPL

```racket
(require wyve/repl)
(wyve-load "examples/saxpy.wyv")
(ask)                                          ; what does LLVM do with it?
(ask #:without-noalias '("x" "y"))             ; refused: WVN012
(ask #:without-noalias '("x" "y") #:force #t)  ; ask LLVM anyway
(tune)
```

## Tests

`racket racket/tests.rkt` compiles the kernels in `examples/` and requires that those in
`examples/invalid/` are refused. `scripts/llvm-smoke.sh` takes the examples through `clang`.
