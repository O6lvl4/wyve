# Benchmarks

These are for the Racket compiler, measured on 7 June 2026: Intel i7-7700, macOS 13, Apple
clang 14.0.3, Zig 0.16.0 with `ReleaseFast -fllvm`. Both sides use the same C driver, the
same buffers and the native CPU. `./bench/run.sh` runs the comparison with Zig, and needs
`racket`, `clang` and `zig`.

For the Lean compiler, `wyvec peak` compares a kernel with the machine's own limit. See
[docs/proofs.md](../docs/proofs.md#peak-how-close-to-the-limit).

## Against Zig

Nanoseconds per element; lower is better. *Tuned* has `noalias` and
`@setFloatMode(.optimized)`. `@Vector` is written by hand, 8 lanes wide.

| In cache, n = 2048 | Wyve | Zig | Zig, tuned | Zig, `@Vector` |
|---|---|---|---|---|
| saxpy | 0.046 | 0.400 | 0.401 | 0.080 |
| sum | 0.021 | 1.003 | 1.003 | 0.032 |
| blur3 | 0.108 | 0.553 | 0.464 | 0.149 |

| In memory, n = 4M | Wyve | Zig | Zig, tuned | Zig, `@Vector` |
|---|---|---|---|---|
| saxpy | 0.379 | 0.555 | 0.554 | 0.388 |
| sum | 0.147 | 1.004 | 1.003 | 0.149 |
| blur3 | 0.383 | 0.696 | 0.595 | 0.405 |

This Zig version left these loops scalar, which explains most of the gap; against vectors
written by hand it is 1.4 to 1.7 times in cache and close to nothing in memory. `sum` uses the
width and interleave that `tune` found, 1.42 times faster than LLVM's own choice.

## Matrix product

The same three loops, with different contracts. GFLOPS; higher is better.

| Size | No contract | `@interchange` | and `@parallel` | and `@fp(contract)` | Zig, loops swapped by hand |
|---|---|---|---|---|---|
| 512 | 1.18 | 22.9 | 79.0 | 78.4 | 4.37 |
| 1024 | 1.06 | 22.1 | 89.2 | 91.5 | 3.97 |

All but `@fp(contract)` give the same bits as the plain loops. `@tile(i: 64, j: 64)` alone
gained little: 1.17 and 1.29.

This is the older, Racket version of Wyve, on Intel. For the Lean version on the matrix unit of
an Apple M4 see [`accelerate`](accelerate/README.md).

A tuned BLAS is faster still. Apple's Accelerate was 1.8 to 3.8 times faster at sizes from 64
to 512; see [`examples/almide-poc`](../examples/almide-poc/).

## Stores that bypass the cache

`dst = a * x`, n = 16M, nanoseconds per element:

| Contracts, with `@align` | |
|---|---|
| `@vectorize(require)` | 0.411 |
| `@stream` | 0.475 |
| `@stream`, `@vectorize(manual, width: 8)` | 0.279 |

`@stream` alone is slower, because LLVM then no longer vectorizes the loop.

## Batched FFT

A 4-point transform, nanoseconds each:

| | |
|---|---|
| Scalar | 10.5 |
| `@simd`, one signal | 10.7 |
| `@simd`, 8 signals side by side | 1.17 |

Over 32,768 signals in a loop, `@batch` takes 1.29 and scalar code 2.96. This needs the
signals interleaved. Transposing them on the way in and out takes 3.67, slower than scalar.
