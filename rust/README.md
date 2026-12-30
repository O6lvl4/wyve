# wyve, the crate

The Wyve compiler as a Rust library: from Wyve to LLVM IR. [`llvm-irlink`](https://github.com/wyve-lang/llvm-irlink) makes a program
of that, so the two are all that a compiler in Rust needs to go by way of Wyve.

```toml
[dependencies]
wyve = { git = "https://github.com/wyve-lang/wyve", branch = "develop" }
llvm-irlink = { git = "https://github.com/wyve-lang/llvm-irlink", branch = "develop" }
```

```rust
use llvm_irlink::{Build, Target, Toolchain};

let module = wyve::compile(source, wyve::Target::Wasm32Wasip1)?;
Build::new(Target::parse("wasm32-wasip1")?).ir(module.ir).link(&Toolchain::find()?, "program.wasm")?;
```

- `compile` takes one text, `compile_files` several that import each other, and `compile_path` a file with its imports and packages.
  Only the last one reads from the disk.
- `Error` has every mistake with its file, line, notes and code, and shows them as `wyvec` does.
- The targets are `wasm32-wasip1`, and Macs and Linux with a 64-bit Arm. The IR is for any processor of the kind: `wyvec` can also
  make use of what one machine has. x86 is not there yet.
- Only what `src/lib.rs` shows is meant to stay as it is.

There is no second compiler here. `build.rs` takes the sources in `../rattle/wyve`, which are Rattle, and leaves out the proofs; what
remains is Rust. The proofs are about what Rattle builds, and say nothing of what `rustc` makes of the same text. What holds the two
together is `tests/compile.rs`: for every program of the repository, right or wrong, the crate says what `wyvec` says.

```console
$ WYVEC=$PWD/../build/wyvec cargo test      # needs node, and Rust's llvm-tools
```

The crate itself also builds for `wasm32-wasip1`, and compiles there. It works by deep recursion: outside of WebAssembly it takes a
thread with a large stack for that, and inside a large program may need more stack than there is.
