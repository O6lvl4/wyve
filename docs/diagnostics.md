# Diagnostics

A `WVN` code means that a contract could not be shown to hold, or is not well formed. Type and
syntax errors have no code.

## Contracts and effects

| Code | Means |
|---|---|
| WVN001 | The `@implementation` has no `@interface` |
| WVN002 | Its signature differs from the declaration |
| WVN003 | It reads or writes, directly or through a call, what `@effect` does not list |

## Vectorization

| Code | Means |
|---|---|
| WVN010 | There is no loop to vectorize |
| WVN012 | Two pointers may overlap. Add `restrict` |
| WVN014 | One iteration depends on another: `x[i]` reads `x[i - 1]` |

## Calls

| Code | Means |
|---|---|
| WVN050 | An argument for a `restrict` parameter is not `restrict`, or is passed twice |
| WVN051 | An array is passed to an `@align` parameter, and nothing says that it begins there |

## Bounds and arithmetic

| Code | Means |
|---|---|
| WVN070 | A subscript cannot be shown to stay within `@bounds`, or the `@bounds` is malformed |
| WVN071 | Division by a literal zero |
| WVN072 | Assignment to what says how much an array or a string holds |

## Profiles and the matrix unit

| Code | Means |
|---|---|
| WVN080 | `@profile(airborne)` lacks an `@effect`, a length or a limit |
| WVN081 | The loops are not the ones `@product`, `@outer`, `@transpose` or `@scan` takes |

## Speed

| Code | Means |
|---|---|
| WVN090 | It stays below the share of the machine's peak that `@peak` asks for, or the machine has no matrix unit to measure |
| WVN091 | A way for some CPUs, by `@available`, cannot be shown to do the same as the one for all others. With `tested` among the names, `wyvec oracle` compares them |

Only `wyvec peak` gives this one, as it takes a measurement.
