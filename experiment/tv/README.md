# Checking what LLVM did

Wyve trusts LLVM ([docs/proofs.md](../../docs/proofs.md)). This experiment checks its output
instead: it holds what `clang -O2` made of a kernel, both the optimized IR and the Arm object file,
against the IR that `wyvec` gave it.

```console
$ docker build -t wyve-tv experiment/tv               # once, some minutes
$ wyvec run experiment/tv/tv.wyv -- examples/saxpy.wyv
$ wyvec run experiment/tv/tv.wyv -- tests/airborne.wyv --n 1,17,67 --broken
$ wyvec run experiment/tv/tv.wyv -- experiment/tv/arith.wyv --exact 1,3
$ wyvec evidence tests/airborne.wyv -o out && wyvec run experiment/tv/tv.wyv -- out
```

The last form checks the very `kernels.o` that `evidence` describes, after comparing its hash, and
puts the result beside it, in `validation.json`. Run `wyvec evidence` again with the same folder, and it
takes the result in as `validated` claims, if the files are still the same.

`wyvec` must be built, and `clang` must compile for Arm. The checkers run in the container:
[Alive2](https://github.com/AliveToolkit/alive2), and
[arm-tv](https://github.com/regehr/alive2/tree/arm-tv), which turns assembly back into LLVM IR.

## What a pass means

For each length `n` tried, and **all contents of the arrays**, the whole function does what
`wyvec`'s IR says: the tests at the entry, the vector loop, the remainder, and no access outside
arrays of `n` elements. The default lengths are 0 to 3, 7 to 11, 15 to 19, 31 to 35 and 67. They
go through every part of loops that take 8, 16 or 32 elements a lap, twice around included.

`--broken` damages clang's output in several ways, such as a store left out or a remainder
started late. Each has to be refused at one length at least.

## What it does not mean

- **Other lengths** are not covered. This is not a proof for all `n`.
- **Floating-point arithmetic is replaced.** With exact floats the solver gives up at two
  elements. So every operation becomes one of bits on 32-bit words, on every side:

  | | |
  |---|---|
  | `a + b` | `~(a & b)` |
  | `a * b` | `~(a \| b)` |
  | `a - b` | `a + (-b)`, where `-b` flips the sign bit |
  | `fma(a, b, c)` | `~((a \| b) & c)` |

  Like the originals, sums and products commute and are not associative, and `fma(a, b, c)` is not
  `a * b + c`. So a sum done in another order is noticed, and so is an `fma` split in two. What is
  checked is which values are loaded, combined and stored, not how the machine rounds. It is an
  argument, not a theorem: no theorem backs the exchange. Where `clang` rewrites
  arithmetic in a way these stand-ins do not follow, a correct program is refused.
  `--exact` leaves the floats as they are, for the lengths it names: see below.
- **`@noalias` is assumed**, by giving each pointer an array of its own. Alive2 does not take
  `noalias` on parameters.
- Trusted are Alive2, Z3, arm-tv's reading of the instructions, two small LLVM passes that tidy up
  what arm-tv produces (`sroa`, `dce`), and `tv.wyv`, which edits the text of all three programs.
  The disassembler is not: what it reads is assembled again, and must give the same bytes.

So this is neither `proven` nor `tested` in the sense of `wyvec evidence`, but a status of its own.

## Exact floats

`--exact 1,3` checks these lengths once more without stand-ins, rounding and all. `evidence` has a claim of its own for the object file then.
Where the solver gives up, `undecided` says nothing, and is no failure. On the Arm machine of CI, with two minutes for each:

| | IR | object file | every sum and product another |
|---|---|---|---|
| stencils: `airborne`, `stencil` | right for 3 | right for 3 | undecided |
| `fuse`, `scale`: with products | right for 1, undecided for 3 | undecided | undecided |
| `saxpy`: a product of two variables, and a sum | undecided | undecided | refused for 1, undecided for 3 |
| `differ`: `a - b` | undecided for 3 | undecided for 3 | undecided |

So rounding is checked for the stencils, down to the object file, with 3 elements and no other number of them. For the rest what is
known is what the stand-ins say. The last column is output that is wrong on purpose: none of it was taken for right, but only that of
`saxpy` was found to be wrong in time.

With 1 element the stencils and `differ` compute nothing, and wrong arithmetic would pass. Such lengths are left out, and said to be.

## In CI

`.github/workflows/tv.yml` runs this on Arm Linux when started by hand, with the `wyvec` that the last release builds. LLVM's nightly packages have no fixed versions, so building the
image can fail one day for reasons that are not Wyve's. Raise `llvm-24` and the two commits in the
Dockerfile together then.

## Covered so far

Kernels with one `WYVUInteger` parameter that use `+`, `-`, `*`, `fma` and division of literals:
`saxpy`, `stencil`, `tests/airborne.wyv` and [`arith.wyv`](arith.wyv). Anything else is
refused by name, such as division of variables or a constant that `clang` loads from memory. One
lap alone would not do for `stencil`: clang carries the last value of one lap over to the next.
