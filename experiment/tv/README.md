# Checking what LLVM did

Wyve trusts LLVM ([docs/proofs.md](../../docs/proofs.md)). This experiment checks its output
instead: it holds what `clang -O2` made of a kernel, both the optimized IR and the Arm assembly,
against the IR that `wyvec` gave it.

```console
$ docker build -t wyve-tv experiment/tv               # once, some minutes
$ python3 experiment/tv/tv.py examples/saxpy.wyv
$ python3 experiment/tv/tv.py examples/stencil.wyv --n 1,33,67 --broken
```

`wyvec` must be built, and `clang` must compile for Arm. The checkers run in the container:
[Alive2](https://github.com/AliveToolkit/alive2), and
[arm-tv](https://github.com/regehr/alive2/tree/arm-tv), which turns assembly back into LLVM IR.

## What a pass means

For each length `n` tried, and **all contents of the arrays**, the whole function does what
`wyvec`'s IR says: the tests at the entry, the vector loop, the remainder, and no access outside
arrays of `n` elements. The default lengths are 0 to 3, 31 to 35 and 67, which go through every
part of a loop that takes 32 elements a lap, twice around included.

`--broken` damages clang's output in several ways, such as a store left out or a remainder
started late. Each has to be refused at one length at least.

## What it does not mean

- **Other lengths** are not covered. This is not a proof for all `n`.
- **Floating-point arithmetic is replaced.** With exact floats the solver gives up at two
  elements. So `fadd` becomes NAND and `fmul` NOR on 32-bit words, on every side. Like the
  originals they commute and are not associative, so a sum done in another order is noticed. What is checked is
  which values are loaded, combined and stored, not how the machine rounds. It is an argument, not
  a theorem: nothing in Lean backs the exchange yet.
- **`@noalias` is assumed**, by giving each pointer an array of its own. Alive2 does not take
  `noalias` on parameters.
- Trusted are Alive2, Z3, arm-tv's reading of the instructions, two small LLVM passes that tidy up
  what arm-tv produces (`sroa`, `dce`), and `tv.py`, which edits the text of all three programs.
  The object file is not looked at, only the assembly.

So this is neither `proven` nor `tested` in the sense of `wyvec evidence`, and is not part of it.

## Covered so far

Files with one kernel, one `usize` parameter, and `+`, `*` and division of literals: `saxpy` and
`stencil`. Anything else is refused by name. One lap alone would not do for `stencil`: clang
carries the last value of one lap over to the next.
