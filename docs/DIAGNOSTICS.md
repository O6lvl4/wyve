# Wyve Diagnostics

Every rejection wyvec emits carries a `WVN…` code. A code means a contract
could not be proven against the implementation — the whole point of the
language. Codes are grouped by what they protect.

## Contract surface (WVN001–003)

| Code | Meaning |
| ---- | ------- |
| WVN001 | A kernel in `@implementation` has no matching `@interface` declaration — no contract surface. |
| WVN002 | An implementation's signature doesn't match its `@interface` declaration. |
| WVN003 | **Effect violation**: the body reads or writes a pointer the `@effect` contract doesn't permit (e.g. writing `src` when only `reads(src)` was declared). |

## Vectorization legality — `@vectorize(require)` (WVN010–018)

wyvec's own affine dependence analysis decides whether the requested
vectorization is legal, independent of LLVM.

| Code | Meaning |
| ---- | ------- |
| WVN010 | The kernel has no loop to vectorize, or a subscript isn't affine in the induction variable. |
| WVN011 | Nested loops under `@vectorize(require)` (not supported in stage 0). |
| WVN012 | Cannot prove two pointers don't alias — add `@noalias`. |
| WVN014 | **Loop-carried dependence**: an iteration reads a value an earlier iteration wrote (e.g. `x[i]` reads `x[i-1]`). Proven sound in Lean — see `proofs/`. |
| WVN015 | A float reduction reorders additions; grant `@fp(reassoc)`. |
| WVN016 | A scalar is overwritten across iterations (a recurrence). |
| WVN017 | `if` inside a `@vectorize(require)` loop (needs predication; not in stage 0). |
| WVN018 | A kernel call inside a `@vectorize(require)` loop. |

## Scheduling legality — `@tile` / `@interchange` / `@parallel` (WVN020–025)

These transforms are applied by wyvec above LLVM; the legality is proven
before any IR is emitted.

| Code | Meaning |
| ---- | ------- |
| WVN020 | A tiled/interchanged array is both read and written in the nest — can't prove it safe. |
| WVN021 | A tile write subscript isn't the injective row-major form `i*B + j`. |
| WVN022 | `@tile` shape error, or an illegal combination of schedule contracts. |
| WVN023 | A scalar is carried across the tiled loops. |
| WVN024 | `@interchange` couldn't recognize the reduction pattern, or the bounds/subscripts aren't the required form. |
| WVN025 | `@parallel` can't prove the loop's iterations independent (non-injective write, cross-iteration read, carried scalar, or `return`). |

## Layout / emission (WVN030–031)

| Code | Meaning |
| ---- | ------- |
| WVN030 | `@align(n)` where `n` is not a power of two. |
| WVN031 | `@stream` with no provably write-only target (it needs `@effect`, and a read-modify-write array can't stream). |

## Explicit vectors — `@vectorize(manual)` / `@simd` (WVN040–041)

| Code | Meaning |
| ---- | ------- |
| WVN040 | `@vectorize(manual)` shape error: needs a width, takes no other knobs, and accepts only a pure elementwise loop. |
| WVN041 | `@simd` shape error: only vector locals, slice loads/stores, `shuffle`, `cmul`, and vector arithmetic — no loops, no scalars, no schedule contracts. Also covers vector-width and shuffle-index checks. |

## Aliasing across calls — stage 2 (WVN050)

| Code | Meaning |
| ---- | ------- |
| WVN050 | A call breaks the callee's `@noalias`: an argument isn't `@noalias` in the caller, or the same pointer reaches two `@noalias` parameters (calling a kernel in place). The outermost caller's `@noalias` is the calling language's job — Rust's borrow checker discharges it. |

---

Uncoded `error:`/`note:` lines are ordinary type and syntax errors
(undefined variable, wrong argument count, non-numeric operand, reserved
word, and so on) — they don't get a WVN number because they aren't
about a contract.

## Arithmetic (WVN071)

| Code | Meaning |
| ---- | ------- |
| WVN071 | Division or remainder by a literal zero — undefined, and seen statically. A runtime-zero divisor is value-dependent; opt into `@checked` to trap it. |

## Array bounds — @bounds (WVN070)

| Code | Meaning |
| ---- | ------- |
| WVN070 | An access `x[…]` could not be proven within `@bounds(x: n)`. The provable shape is `x[i]` inside `for i < n`; a constant index, an offset `x[i+c]`, or a loop bounded by a different variable is refused — with @bounds, an unprovable access is an error, not silent UB. |

## Audit-round-2 holes (WVN051, WVN072, WVN073)

| Code | Meaning |
| ---- | ------- |
| WVN051 | A callee parameter requires `@align(A)` but the argument can't be proven `A`-aligned (the caller's pointer carries no `@align`, or a smaller one). Like `@noalias`, alignment is proven across the call boundary. |
| WVN072 | Assignment to a loop induction variable. Loop variables are immutable — the schedule contracts and their Lean proofs assume monotonic iteration. |
| WVN073 | A recursive call cycle (A→B→A, or A→A). Kernels are straight-line numeric code, not a call stack; recursion would be unbounded. |
| WVN081 | **Not the required loops** (Lean core): `@scan(require)` on anything but `for (usize i = 0; i < n; i++) { if (a[i] == c) { return i; } } return n;`, with tests of bytes joined by `&&`, `@transpose(require)` on anything but `out[p * rows + i] = a[i * columns + p]` over `p`, `i`, or `@outer(require)` on loops that are not exactly `c[i * stride + column + j] = fma(a[p * rows + i], b[p * columns + j], c[…])` over `p`, `i`, `j`. |
