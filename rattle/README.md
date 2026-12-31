# wyvec in Rattle

The compiler, written in [Rattle](https://github.com/anthropics/rattle). The `wyvec` of the releases was this one up to 0.6.1. Since 0.7.0 it is the one in
Wyve ([`selfhost/`](../selfhost/README.md)), and this one is what CI holds it against. What is proven is proven of this one.

What `linux/proofs.sh` checks, of Rattle's intermediate representation and not of the machine code:

- the crate `wyve` has no undefined behavior, whatever it is given. `outside`, which calls C, is not covered;
- `Term::loads` lists what an expression reads;
- `Kernel::verify` says yes to a kernel with `@effect` only if every assignment writes what `writes(…)` names and reads
  what `reads(…)` names. Then nothing else in memory changes, whatever the arrays hold and wherever they point:
  `effect-writes` in `wyve/proofs/Effect.antt`. And start from two
  memories that agree on what `reads(…)` leads to: afterwards every element is the same in both, or still what it was
  (`effect-reads` in `wyve/proofs/Reads.antt`).

- `Kernel::verify` says yes only if every subscript stays within the length that `@bounds` declares. Then a kernel touches
  only live memory, if its caller passes buffers that long (`bounds-safe` in
  `wyve/proofs/Bounds.antt`).

- `Kernel::verify` says yes to a kernel with `@vectorize` only if its loops may be vectorized: cut into blocks in any way,
  of any widths, a loop gives the same memory bit for bit, for any caller that keeps its `restrict` promise
  (`verified-vectorize-exact` in `wyve/proofs/Vectorize.antt`).

These are about the meaning of the source (`wyve/specs/Memory.antt`). That the LLVM IR does the same is not proven, and nothing is
proven of functions: the tests and `wyvec oracle` test them. CI checks the proofs whenever
`rattle/wyve` changes (`linux/prove.sh`).

| Folder | |
|---|---|
| `wyve/` | The compiler as a library. `src/sources/` holds the parts that are written in Wyve and LLVM IR |
| `outside/` | What starts other programs, by calls of C: `oracle`, `peak`, `evidence`, `fetch`, `why` |
| `wyvec/` | The command line |
| `linux/` | `get.sh` fetches the compiler of Rattle, `build.sh` builds `wyvec` with it, and `cross.sh` does so for another machine |

## Building it

On Linux on x86-64, with the Rattle of [wyve-lang/rattle](https://github.com/wyve-lang/rattle), which can write for Arm and the Mac as well:

```console
$ rattle/linux/get.sh /tmp/rattle
$ rattle/linux/build.sh /tmp/rattle/build/rattle /tmp/rattle/library build wyvec
$ rattle/linux/cross.sh /tmp/rattle arm64-macos build/wyvec-arm64-macos
$ build/wyvec exe tests/scripts/programs.wyv -o programs && ./programs build/wyvec
```

That compiler runs on Linux only. For a Mac, take the `wyvec-arm64-macos` that CI builds of each push, in `rattle-bin`:

```console
$ gh run download RUN -n rattle-bin && tar -xzf bin.tar.gz && mkdir -p build && cp bin/wyvec-arm64-macos build/wyvec
```

The programs in `bench/` take the `wyvec` in `build/`, or the one that the variable `WYVEC` names.
