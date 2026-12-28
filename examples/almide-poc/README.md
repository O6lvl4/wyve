# Wyve kernels in Almide

Trials of Wyve kernels behind Almide's matrix type, on native code and WASM. They were made with
the earlier Racket compiler, which is gone: the builds here work at `c3ee6be`.

| | What | Result |
|---|---|---|
| `poc.c` | Matrix product, against Almide's loops and Apple's Accelerate | Slower than Accelerate at every size |
| `wasm/` | `saxpy`, against Zig's vectorizer | 1.55 times faster |
| `wasm-scale/` | Scaling a matrix, called from Rust | 1.96 times faster than rustc's vectorizer |
| `wasm-transpose/` | 8x8 transpose, called from Rust | 2.69 times faster than Almide on WASM, 1.68 native |

The matrix product in GFLOPS, `float`:

| Size | Wyve | Almide's loops | Accelerate |
|---|---|---|---|
| 16 | 1.6 | 4.1 | 36.9 |
| 64 | 35.2 | 27.3 | 63.8 |
| 256 | 72.0 | 30.9 | 197.5 |
| 512 | 82.6 | 27.7 | 314.9 |

So a plain matrix product belongs to BLAS where there is one. Wyve pays off where there is
none, as on WASM, and for moving data, which vectorizers handle poorly.

## Build

In `wasm-scale/` or `wasm-transpose/`:

```console
$ cargo build --release --target wasm32-wasip1
$ wasmtime target/wasm32-wasip1/release/wasm-scale.wasm diff     # same result as Almide?
$ wasmtime target/wasm32-wasip1/release/wasm-scale.wasm wyve     # time Wyve
$ wasmtime target/wasm32-wasip1/release/wasm-scale.wasm almide   # time Almide
```

- `racket` with the `wyve` package must be on the path. `build.rs` expects LLVM's `clang` and
  `llvm-ar` in `/usr/local/opt/llvm/bin`.
- Use LLVM's `clang -O2`. `llc` alone does not vectorize, and `rust-lld` does not link the
  objects of `zig cc`.
- `usize` is 64 bits even on wasm32, so a count is a `u64` on the Rust side.
