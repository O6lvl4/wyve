<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/wyve-logo-dark.png">
    <img src="assets/wyve-logo.png" alt="Wyve" width="520">
  </picture>
</p>

<p align="center"><strong>Fast code that can prove why it is allowed to be fast.</strong></p>

Wyve is a small compiled language with Objective-C's syntax and no runtime. You state what
the optimizer needs to know: which arrays never overlap, what a function writes, how long
each array is. The compiler checks it, and passes it on to LLVM. If a loop must be
vectorized and cannot be, the build fails and says why.

The compiler was written twice. `wyvec` is in [Rattle](rattle/README.md). `wyvec-lean`, the one before it, is in Lean 4: there
the checker that runs is the one that is proven. The two are held to give the same output, on every change:
[two compilers](#two-compilers).

```objc
@interface Mix
@effect(reads(input, output), writes(output))
@bounds(input: n, output: n)
@vectorize(require, width: 8)
+ (void)add:(const float *restrict)input
   scaledBy:(float)gain
         to:(float *restrict)output
      count:(UInteger)n;
@end

@implementation Mix
+ (void)add:(const float *restrict)input
   scaledBy:(float)gain
         to:(float *restrict)output
      count:(UInteger)n
{
    for (UInteger i = 0; i < n; i++) {
        output[i] = gain * input[i] + output[i];
    }
}
@end

int main(void)
{
    float voice[4];
    float master[4];
    for (UInteger i = 0; i < 4; i++) { voice[i] = 1.0f; }

    [Mix add:voice scaledBy:0.5f to:master count:4];
    Log(@"master[3] = %.2f", master[3]);
    return 0;
}
```

```console
$ wyvec talk mix.wyv
Mix_add_scaledBy_to_count_: @vectorize(require) honored by LLVM: width 8, interleave 4
$ wyvec run mix.wyv
master[3] = 0.50
```

Pass `voice` as both input and output, and it does not compile:

```
error[WVN050]: `voice` is passed both as `input` and as `output`, and one is `restrict`
  --> mix.wyv:29
```

## Kernels and functions

- A **kernel** is one loop over `float`s, like `add` above. Everything about it must be
  proven, or it is refused.
- A **function** may use the rest of the language: structs and methods, strings, `while`,
  recursion, buffers. What could go wrong is checked as it runs, so an index past the end,
  an integer overflow or a division by zero stops the program.

You do not choose. A definition that needs more than a kernel can express is a function,
and one file can hold both.

## Get it

```console
$ brew install wyve-lang/tap/wyvec
```

This works on macOS and Linux. Or take the binary itself: `wyvec` is one file, and needs `clang` 18
or later, or Apple's 17, and nothing else.

| System | Archive on the [releases page](https://github.com/wyve-lang/wyve/releases/latest) | `clang` |
|---|---|---|
| macOS 15 or later, Apple silicon | `wyvec-macos-arm64.tar.xz` | `xcode-select --install` |
| Linux, x86-64 | `wyvec-linux-x86_64.tar.xz` | `sudo apt install clang` on Ubuntu 24.04 |
| Linux, Arm | `wyvec-linux-arm64.tar.xz` | the same |

```console
$ curl -fLO https://github.com/wyve-lang/wyve/releases/latest/download/wyvec-macos-arm64.tar.xz
$ tar -xJf wyvec-macos-arm64.tar.xz
$ ./wyvec-macos-arm64/wyvec --version
```

The macOS one is not notarized. Fetched with `curl` it runs; fetched with a browser, macOS stops it
at first.

Beside `wyvec` lies `wyvec-lean`, the compiler in Lean. It takes the same commands.

To build that one, you also need Lean 4, installed through [elan](https://github.com/leanprover/elan). How the one in
Rattle is built is in [`rattle/`](rattle/README.md).

```console
$ git clone https://github.com/wyve-lang/wyve && cd wyve/lean
$ lake build                                     # builds wyvec and checks every proof
$ .lake/build/bin/wyvec run tests/hello.wyv      # a whole program
$ .lake/build/bin/wyvec run ../examples/saxpy.wyv    # one kernel, on sample data
```

| Command | Does |
|---|---|
| `wyvec check f.wyv` | Checks the contracts |
| `wyvec build f.wyv -o f.ll` | Writes LLVM IR |
| `wyvec run f.wyv` | Runs the program, or its kernels on sample data |
| `wyvec exe f.wyv -o f` | Makes an executable |
| `wyvec lib f.wyv -o f.dylib` | Makes a shared library, or an object file if the name ends in `.o` |
| `wyvec header f.wyv -o f.h` | Writes the header for C, C++, Objective-C and Swift |
| `wyvec xcode f.wyv -o Name.xcodeproj` | Makes an Xcode project: [Xcode](docs/xcode.md) |
| `wyvec add address` | Adds a package to `Package.wyv` |
| `wyvec fetch` | Fetches the packages that `Package.wyv` asks for |
| `wyvec talk f.wyv` | Shows whether LLVM did what was required |
| `wyvec oracle f.wyv` | Compares the machine code with the proven meaning, bit for bit |
| `wyvec peak f.wyv` | Measures how close a kernel or a matrix product is to the machine's limit, and fails if it misses its `@peak` |
| `wyvec why f.wyv [function]` | Shows which run-time checks LLVM removed and which stay, and what the caller has to see to |
| `wyvec diff f.wyv [commit or other.wyv]` | Compares that with an earlier version, and fails if something got worse |
| `wyvec evidence f.wyv -o dir` | Writes the object file and a list of what is known about it |

`run`, `exe` and `lib` cut a large file in pieces and compile them at the same time. Pieces are
kept in `~/.cache/wyve`, and used again for the very same text, compiler and flags. `WYVE_CACHE`
names another place, or none if it is empty. `WYVE_CPU=native` compiles for this machine only; use clang
20 or later for speed.

From C, a method is a plain function: `Mix_add_scaledBy_to_count_(input, gain, output, n)`. `wyvec header` writes its
declaration. `wyvec --diagnostics=clang …` writes errors as clang does, which editors can read.

## What is proven, and what is not

Proven in Lean, for all inputs:

- Vectorizing an accepted loop gives exactly the scalar result, floats included.
- The control-flow graph handed to the printer returns or traps exactly when the source does,
  with the same result.
- A function never touches memory that is not live. For a kernel, that needs `@bounds`.
- Memory that a contract does not list under `writes(…)` is not modified.

These theorems are about the compiler in Lean, `wyvec-lean`. For `wyvec` itself less is proven so far: [two compilers](#two-compilers).

Trusted: the parser, the printer that spells the result as LLVM IR, LLVM itself, and callers
from other languages keeping the contracts. `wyvec oracle` tests the printer and LLVM, which
is not a proof. [docs/proofs.md](docs/proofs.md) has the theorems and the full list.

## Two compilers

| | [`lean/`](lean/) | [`rattle/`](rattle/README.md) |
|---|---|---|
| Written in | Lean 4 | Rattle |
| In a release | `wyvec-lean`, the backward-compatible one | `wyvec` |
| Proven | everything in the list above | part of it, for kernels |

Proven for the one in Rattle, about the meaning of the source:

- An accepted kernel with `@effect` writes only what `writes(…)` names, and what it writes depends
  only on what `reads(…)` names.
- An accepted kernel with `@bounds` touches only live memory, if its caller passes buffers that long.
- Vectorizing an accepted kernel with `@vectorize` gives exactly the scalar result, if its caller
  keeps the `restrict` promise.
- The library that holds the compiler has no undefined behavior, whatever source it is given. This is
  about Rattle's intermediate representation, and does not cover the part that calls C.

Its control-flow graph for functions is not proven. That both compilers do the same is tested, not
proven. Nothing is proven about the code generator that makes `wyvec` for Arm, on the Mac and on Linux.
[rattle/README.md](rattle/README.md) says how it is built and compared.

## Status

Wyve is experimental, and the language still changes. What the compiler does not support, it
refuses by name. Not there yet: Windows.

An earlier compiler, in Racket, was removed after `c3ee6be`. It had
contracts that the present ones do not have yet, such as `@tile`, `@parallel`, `@batch` and `@simd`. The
[release binaries](https://github.com/wyve-lang/wyve/releases) up to v0.0.7 are of that one.

## Documentation

- [The language](docs/language.md): types, functions, structs, strings and contracts
- [Next to Objective-C](docs/objc.md): what is the same, and what is different on purpose
- [Proofs and trust](docs/proofs.md): theorems, trusted parts, `oracle`, `evidence` and `peak`
- [The compiler in Rattle](rattle/README.md): what is proven of it, and how it is held to the one in Lean
- [Xcode](docs/xcode.md): a project to open and run, and what works in it
- [Diagnostics](docs/diagnostics.md): every `WVN` code
- [Benchmarks](bench/README.md)

[`tests/`](tests/) has the larger programs. [`examples/`](examples/) has small
programs to run, and kernels such as `saxpy`. For a first look from Objective-C, take
[`account`](examples/account.wyv) (objects), [`route`](examples/route.wyv) (arrays and a dictionary) and
[`life`](examples/life.wyv) (a board and a block). What is meant to come is in
[`examples/planned/`](examples/planned/README.md).
Every file in [`examples/invalid/`](examples/invalid/) must be refused.

## Licence

[Apache License 2.0 with LLVM exceptions](LICENSE). Programs made with `wyvec` contain a little of
Wyve's own code; the exceptions let you ship them without passing on the licence for it.
