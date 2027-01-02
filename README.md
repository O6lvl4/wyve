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

The compiler is [written in Wyve](selfhost/README.md) and builds itself. It was carried over from an earlier one in Rattle, of which a part was proven:
[what was, and what is not](#what-was-proven-and-what-is-not).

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

- A **kernel** is one loop over `float`s, like `add` above. That it keeps its contracts must
  be clear when it is compiled, or it is refused.
- A **function** may use the rest of the language: structs and methods, strings, `while`,
  recursion, buffers. What could go wrong is checked as it runs, so an index past the end,
  an integer overflow or a division by zero stops the program.

You do not choose. A definition that needs more than a kernel can express is a function,
and one file can hold both.

## What comes with it

Strings, arrays, dictionaries and sets, files, `Result`s for what can fail, JSON, regular expressions, `Data` with Base64, and dates with their formats:
none of it needs an `#import`, and a program has only what it uses. [The language](docs/language.md) has them all.

```objc
int main(void)
{
    Result<JSON *> *r = [JSON JSONWithString:@"{\"user\": {\"name\": \"Ann\", \"langs\": [\"objc\", \"wyve\"]}}"];
    if (!r.ok) { return 1; }
    Result<JSON *> *langs = [r.value valueForKeyPath:@"user.langs"];
    if (langs.ok) { Log(@"%zu: %@", langs.value.count, [langs.value JSONString]); }   // 2: ["objc","wyve"]
    return 0;
}
```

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

How to build it from its sources, with the release before, is in [`selfhost/`](selfhost/README.md#building-it).

| Command | Does |
|---|---|
| `wyvec check f.wyv` | Checks the contracts |
| `wyvec build f.wyv -o f.ll` | Writes LLVM IR |
| `wyvec build f.wyv --bare -o f.ll` | The same for a machine without an operating system: [an example](examples/bare/README.md) |
| `wyvec check f.wyv --target wasm32-wasip1` | Checks it for a machine whose addresses, and so whose `UInteger`, have 32 bits |
| `wyvec build f.wyv --target wasm32-wasip1 -o f.ll` | The same for [WebAssembly](docs/language.md#webassembly) |
| `wyvec run f.wyv` | Runs the program, or its kernels on sample data. It is built quickly; `--release` builds it as `exe` does, and what stands after `--` is given to the program |
| `wyvec exe f.wyv -o f` | Makes an executable that is as fast as can be; `--quick` builds it as `run` does. With `--static`, on Linux, the C library is put into it: it starts faster, and runs where that library is not |
| `wyvec exe f.wyv --debug -o f` | The same for a debugger, and slower: [Debugging](docs/debugging.md) |
| `wyvec lib f.wyv -o f.dylib` | Makes a shared library, or an object file if the name ends in `.o` |
| `wyvec header f.wyv -o f.h` | Writes the header for C, C++, Objective-C and Swift |
| `wyvec header f.wyv -o f.hpp`, or `f.rs` | The same for C++20 with `std::span`, and for [Rust](docs/language.md#called-from-c-and-rust) with slices, where lengths are checked |
| `wyvec bind f.h --link f -o F.wyv` | Writes the [interfaces](docs/language.md#from-a-header) for the functions of a header of C |
| `wyvec bind f.hpp --link f,c++ -o F.wyv` | The same for [C++](docs/language.md#from-a-header-of-c), with the functions in between in `F.cpp` |
| `wyvec bind src/api.rs --link f -o src/f.wyv` | The same for [Rust](docs/language.md#from-a-file-of-rust), with the functions in between in `src/f.rs` |
| `wyvec xcode f.wyv -o Name.xcodeproj` | Makes an Xcode project: [Xcode](docs/xcode.md) |
| `wyvec clangd [folder]` | Sets up VS Code, Neovim and other editors that use clangd: [Editors](docs/editors.md) |
| `wyvec add address` | Adds a package to `Package.wyv` |
| `wyvec fetch` | Fetches the packages that `Package.wyv` asks for |
| `wyvec talk f.wyv` | Shows whether LLVM did what was required |
| `wyvec oracle f.wyv` | Compares the machine code with the meaning of the source, bit for bit |
| `wyvec peak f.wyv` | Measures how close a kernel or a matrix product is to the machine's limit, and fails if it misses its `@peak` |
| `wyvec why f.wyv [function]` | Shows which run-time checks LLVM removed and which stay, and what the caller has to see to |
| `wyvec diff f.wyv [commit or other.wyv]` | Compares that with an earlier version, and fails if something got worse |
| `wyvec evidence f.wyv -o dir` | Writes the object file and a list of what is known about it |

`run`, `exe` and `lib` cut a large file in pieces and compile them at the same time. Pieces are
kept in `~/.cache/wyve`, and used again for the very same text, compiler and flags. `WYVE_CACHE`
names another place, or none if it is empty. When they take up more than 2 GB, the oldest go. `run` and `exe` keep the
program as well, and take it from there as long as its files, the options, `wyvec`, clang and the variables that they read
are the same. Not kept are programs with packages, `@link`, `--static` or `--debug`. `WYVE_CPU=native` compiles for this machine only; use clang
20 or later for speed.

From C, a method is a plain function: `Mix_add_scaledBy_to_count_(input, gain, output, n)`. `wyvec header` writes its
declaration. `wyvec --diagnostics=clang …` writes errors as clang does, which editors can read.

## What was proven, and what is not

Nothing of the code of this compiler, which is written in Wyve, is proven. It was carried over from an earlier one in Rattle, which is at the tag
[`rattle-last`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/README.md), and the proofs are about that one. Up to
0.8.1 CI held the two against each other, on all programs of the tests and on many that are made at random: they had to take and refuse the same ones, and to
write the same LLVM IR. Since then they are not compared, and this one has changed.

Proven of the compiler in Rattle, about the meaning of the source and for all inputs:

- An accepted kernel with `@effect` writes only what `writes(…)` names, and what it writes depends
  only on what `reads(…)` names.
- An accepted kernel with `@bounds` touches only live memory, if its caller passes buffers that long.
- Vectorizing an accepted kernel with `@vectorize` gives exactly the scalar result, floats included,
  if its caller keeps the `restrict` promise.
- The library that holds that compiler has no undefined behavior, whatever source it is given. This is
  about Rattle's intermediate representation, and does not cover the part that calls C.

Not proven, but tested: everything about functions, among it that they never leave live memory; the
lowering of kernels and functions; the optimizer; and that the compiler in Wyve does what the one in Rattle does,
which was compared up to 0.8.1.

Trusted: Rattle, the parser, the printer that spells the result as LLVM IR, LLVM itself, and callers
from other languages keeping the contracts. `wyvec oracle` compares the machine code with the
meaning of the source on test data, which is not a proof. [docs/proofs.md](docs/proofs.md) has the theorems and the full list.

## Status

Wyve is experimental, and the language still changes. What the compiler does not support, it
refuses by name. Not there yet: Windows.

Three earlier compilers are in the history. The one in Rattle, from which this one was carried over, is at the tag
[`rattle-last`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/README.md), with its proofs and with a crate for Rust that was made of it.
The one in Lean 4 had more proven of it: functions, the lowering and the
optimizer as well. It was removed after `a40ae89`. The one in Racket was removed after `c3ee6be`. It had
contracts that the present ones do not have yet, such as `@tile`, `@parallel`, `@batch` and `@simd`. The
[release binaries](https://github.com/wyve-lang/wyve/releases) up to v0.0.7 are of that one.

## Documentation

- [A first program](docs/start.md): from an empty file to a class, an array and a dictionary, for those who know Objective-C
- [The language](docs/language.md): types, functions, structs, strings and contracts
- [Next to Objective-C](docs/objc.md): what is the same, and what is different on purpose
- [Proofs and trust](docs/proofs.md): theorems, trusted parts, `oracle`, `evidence` and `peak`
- [The compiler](selfhost/README.md): how it is built, and what is in which file
- [Xcode](docs/xcode.md): a project to open and run, and what works in it
- [Debugging](docs/debugging.md): breakpoints and variables in LLDB and Xcode
- [What a program can rely on](docs/promises.md): each promise about safety, and the tests that show it
- [Other editors](docs/editors.md): completion, definitions and renaming through clangd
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
