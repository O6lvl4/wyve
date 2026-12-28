# Diagnostics

A `WVN` code means that a contract could not be shown to hold, or is not well formed. Type and
syntax errors have no code. *Lean* and *Racket* are the compilers that report it.

## Contracts and effects

| Code | Means | Lean | Racket |
|---|---|---|---|
| WVN001 | The implementation has no matching `@interface` declaration | ✓ | ✓ |
| WVN002 | Its signature differs from the declaration | ✓ | ✓ |
| WVN003 | It reads or writes, directly or through a call, what `@effect` does not list | ✓ | ✓ |

## Vectorization

| Code | Means | Lean | Racket |
|---|---|---|---|
| WVN010 | There is no loop to vectorize, or (Racket) a subscript is not of the form the analysis reads | ✓ | ✓ |
| WVN011 | Nested loops under `@vectorize(require)` | | ✓ |
| WVN012 | Two pointers may overlap. Add `@noalias` | ✓ | ✓ |
| WVN014 | One iteration depends on another: `x[i]` reads `x[i - 1]` | ✓ | ✓ |
| WVN015 | A float sum would be reordered. Allow it with `@fp(reassoc)` | | ✓ |
| WVN016 | A scalar is carried from one iteration to the next | | ✓ |
| WVN017 | `if` in a loop that must be vectorized | | ✓ |
| WVN018 | A call in a loop that must be vectorized | | ✓ |

## Schedules

| Code | Means | Lean | Racket |
|---|---|---|---|
| WVN020 | An array is both read and written in the nest | | ✓ |
| WVN021 | The subscript written to is not `i * B + j` | | ✓ |
| WVN022 | `@tile` does not fit the loops, or contradicts another contract | | ✓ |
| WVN023 | A scalar is carried across the tiled loops | | ✓ |
| WVN024 | `@interchange` does not recognize the loops | | ✓ |
| WVN025 | `@parallel` cannot show the iterations independent | | ✓ |

## Memory layout and explicit vectors

| Code | Means | Lean | Racket |
|---|---|---|---|
| WVN030 | `@align(n)` where `n` is not a power of two | | ✓ |
| WVN031 | `@stream` without an array that is only written | | ✓ |
| WVN040 | `@vectorize(manual)` on something other than a plain elementwise loop | | ✓ |
| WVN041 | Something `@simd` does not allow, such as a loop, a wrong width or a lane out of range | | ✓ |
| WVN060 | Something `@batch` does not allow, such as subscripts that leave gaps | | ✓ |

## Calls

| Code | Means | Lean | Racket |
|---|---|---|---|
| WVN050 | An argument for a `@noalias` parameter is not `@noalias`, or is passed twice | ✓ | ✓ |
| WVN051 | An argument is less aligned than the callee's `@align` | | ✓ |
| WVN073 | Recursion. The Lean compiler allows it in functions | | ✓ |

## Bounds and arithmetic

| Code | Means | Lean | Racket |
|---|---|---|---|
| WVN070 | A subscript cannot be shown to stay within `@bounds`, or the `@bounds` is malformed | ✓ | ✓ |
| WVN071 | Division by a literal zero | ✓ | ✓ |
| WVN072 | Assignment to a loop variable | ✓ | ✓ |

## Profiles and the matrix unit

| Code | Means | Lean | Racket |
|---|---|---|---|
| WVN080 | `@profile(airborne)` lacks an `@effect`, a length or a limit | ✓ | |
| WVN081 | The loops are not the ones `@product`, `@outer`, `@transpose` or `@scan` takes | ✓ | |

## Speed

Only `wyvec peak` gives this one, as it takes a measurement.

| Code | Means | Lean | Racket |
|---|---|---|---|
| WVN090 | It stays below the share of the machine's peak that `@peak` asks for, or the machine has no matrix unit to measure | ✓ | |
