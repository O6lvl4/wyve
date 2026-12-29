# One check of Wyve, in Rattle

Whether a call keeps the callee's `@noalias` (WVN050) is checked by `wyvec`, but
[not proven](../../docs/proofs.md). Here the same check is written in
[Rattle](https://github.com/anthropics/rattle), and proven. `wyvec` does not use any of it.

[`noalias/src/lib.rt`](noalias/src/lib.rt) is the check, and [`noalias/specs/Lib.antt`](noalias/specs/Lib.antt)
says what a broken promise is. The theorem: if `check` names two arguments, they break the promise, and if it
names none, no two do. It also ends, and never panics.

## What this does not show

- The proof is about Rattle's MIR of this function. Nothing here proves the machine code on a Mac.
- It is the theorem of a library. No verdict on a whole program was made, which Rattle's threat model asks for
  before a library's contract is relied on.
- That the arguments given to it are the ones in the `.wyv` file is not proven. Nor is anything about the check
  in `wyvec`, which is only compared with this one.
- It was made with an unofficial port of Rattle to macOS, v0.1.4 of
  [xymoxy/rattle](https://github.com/xymoxy/rattle). Rattle itself is a research preview that
  is not security audited and has known holes. Run it in a sandbox.

## Results, 2026-12-28

| | |
|---|---|
| The proof | 1.7 s, after 7 s for the logic and 49 s for the library `core`, once each |
| Broken on purpose, in four ways | Each refused |
| Against `wyvec` 0.1.0 on 5,000 random calls, 3,533 of them distinct | The same answer each time, down to which two arguments |

```console
$ python3 prove.py RATTLE-CHECKOUT                      # after its `rattle-macos self-test`
$ python3 compare.py cases 5000 > cases.txt             # then run the program of driver/main.rt on them
$ python3 compare.py against WYVEC cases.txt answers.txt
```
