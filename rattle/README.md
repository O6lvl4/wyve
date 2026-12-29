# wyvec in Rattle

The compiler of `lean/`, written again in [Rattle](https://github.com/anthropics/rattle). This is the `wyvec` that is
released. The compiler in Lean goes along as `wyvec-lean`, for those who need what is proven of it.

**What the code it writes means is not proven here.** The theorems in `lean/Wyve/Proofs` are about the compiler in Lean.
That both do the same is tested, not proven, and `wyvec evidence` says so: what is `proven` there is `open` here.

What `prove.py` checks, of Rattle's intermediate representation and not of the machine code on a Mac:

- the crate `wyve` has no undefined behavior, whatever it is given. `outside`, which calls C, is not covered;
- `Term::loads` lists what an expression reads, as `Expr.loads` in `lean/Wyve/Core.lean` does;
- `Kernel::verify` says yes to a kernel with `@effect` only if every assignment writes what `writes(…)` names and reads
  what `reads(…)` names. Then nothing else in memory changes, whatever the arrays hold and wherever they point:
  `effect-writes` in `wyve/proofs/Effect.antt`, which is `effect_writes` in Lean. And start from two
  memories that agree on what `reads(…)` leads to: afterwards every element is the same in both, or still what it was
  (`effect-reads` in `wyve/proofs/Reads.antt`).

- `Kernel::verify` says yes only if every subscript stays within the length that `@bounds` declares. Then a kernel touches
  only live memory, if its caller passes buffers that long (`bounds-safe` in `wyve/proofs/Bounds.antt`, which is
  `bounds_safe` in Lean).

- `Kernel::verify` says yes to a kernel with `@vectorize` only if its loops may be vectorized: cut into blocks in any way,
  of any widths, a loop gives the same memory bit for bit, for any caller that keeps its `@noalias` promise
  (`verified-vectorize-exact` in `wyve/proofs/Vectorize.antt`).

These are about the meaning of the source (`wyve/specs/Memory.antt`). That the LLVM IR does the same is not proven.

| Folder | |
|---|---|
| `wyve/` | The compiler as a library. `src/sources/` holds the runtime texts, written by `Sources.lean` from those in `lean/` |
| `outside/` | What starts other programs, by calls of C: `oracle`, `peak`, `evidence`, `fetch`, `why` |
| `wyvec/` | The command line |
| `stages/`, `tokens/`, `trees/`, `files/`, `settle/` | Programs that print one stage of the compiler, to compare it |
| `linux/` | `vm.sh` builds the official Rattle on a machine of its own, `build.sh` builds these programs with it, and `compare.sh` holds them to the compiler in Lean |

## What differs from the compiler in Lean

- `wyvec --version` has nothing after the number, where the other says `(Lean …)`.
- `wyvec evidence` calls nothing proven, and names other files as trusted.

## Holding it to the compiler in Lean

- `compare_stages.py`: the stages, on the programs of this repository and on damaged copies of them.
- `compare_commands.py`: what each command says, writes and returns, and what the programs built with `exe` do.
- `compare_evidence.py`: the claims, the IR and the object of `wyvec evidence`.
- `lean/test.py`, with this `wyvec` in the place of the other.

On Linux on x86-64, `linux/compare.sh` builds all of it with the official Rattle (commit 3237c149) and runs these. On a Mac
it is built with an unofficial port, xymoxy/rattle v0.1.4, as the official one is for Linux only.
