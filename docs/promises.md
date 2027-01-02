# What a program can rely on

Each promise about safety, by a number that stays, and the tests that show it. `known_mistakes/by_zero` is the program `by_zero.wyv` in `tests/programs/known_mistakes.txt`. The full tests run all of them on Linux with x86 and with Arm, and a test fails if one that is named here is gone.

Tests show that something is so in the programs that were tried. They do not prove that it is so in each program. **Wyve is not certified or qualified for anything**, and the compiler itself can have mistakes: see [those that were found after a release](#mistakes-of-the-compiler).

A number is never used again. If a promise is given up its row stays and says so.

## Memory

| | Promise | If not | Shown by |
|---|---|---|---|
| M1 | Nothing is read or written past the end of an array, a buffer or a string, or before its start | the program stops | `known_mistakes/buffer_past`, `known_mistakes/array_past`, `known_mistakes/before_the_start`, `known_mistakes/string_past`, `attacks_on_memory/index_negative` |
| M2 | An empty array has no first element, and nothing is taken out where nothing is | the program stops | `known_mistakes/first_of_none`, `known_mistakes/removed_past` |
| M3 | What is made in a pool is not used after it | an error, or it is kept | `promises/name_outside_its_pool`, `attacks_on_memory/array_of_a_buffer_returned`, `arrays_that_leave_a_pool/given` |
| M4 | An object stays as long as a variable or a `strong` property has it | | `promises/object_has_a_name`, `attacks_on_memory/held_across_pool` |
| M5 | A `weak` property is `nil` when its object is gone | | `promises/weak_is_nil_when_it_is_gone`, `attacks_on_memory/weak_after_pool` |
| M6 | What was not set is 0, empty or `nil` | | `attacks_on_memory/not_set` |
| M7 | `nil` is not used | the program stops | `promises/property_of_nil`, `promises/block_that_is_nil` |
| M8 | An array does not change while `for (… in …)` goes through it | an error | `attacks_on_memory/grow_while_looping`, `known_mistakes/changed_while_looped_over` |
| M9 | There is memory for what is made, also where its size is too large for a number | the program stops | `known_mistakes/size_that_wraps`, `attacks_on_memory/huge_array` |
| M10 | The stack is not used up | the program stops | `stops_say_why/stack` |
| M11 | A pointer comes with its length, and a call passes as much as is asked for | an error | `promises/pointer_without_bounds`, `promises/array_that_is_too_short` |
| M12 | Two arrays that are passed to `restrict` are not the same | an error | `attacks_on_memory/alias_arguments` |

Not promised: that memory is given back. Objects that have each other by `strong` stay until the program ends, as in Objective-C: `attacks_on_memory/cycle_leaks`.

## Numbers

| | Promise | If not | Shown by |
|---|---|---|---|
| N1 | A whole number is what the sum, the difference or the product is | the program stops | `known_mistakes/sum_int`, `known_mistakes/sum_uint32`, `known_mistakes/product_int64`, `known_mistakes/below_zero`, `attacks_on_memory/overflow_mul64` |
| N2 | Nothing is divided by 0, nor the smallest number by -1 | the program stops | `known_mistakes/by_zero`, `known_mistakes/the_rest_by_zero`, `attacks_on_memory/min_by_minus_one` |
| N3 | A cast keeps the value, but for what is behind the point | the program stops | `known_mistakes/int64_to_int`, `known_mistakes/byte_sum`, `known_mistakes/negative_length`, `attacks_on_memory/nan_to_int`, `attacks_on_memory/float_to_int_big` |
| N4 | A number with a sign does not become one without by itself | an error | `promises/sign_by_itself` |
| N5 | A shift is by less than the width | the program stops | `known_mistakes/shift_as_far_as_it_is_wide` |
| N6 | `/` of whole numbers goes towards 0, and `%` has the sign of the left side | | `promises/division_goes_to_zero` |
| N7 | `float` and `double` are as IEEE 754 says, with infinities and NaN, and no check | | `promises/float_is_as_ieee_says` |
| N8 | `abs` of the smallest number is no number | the program stops | `known_mistakes/abs_of_the_smallest` |
| N9 | A number that is read from a text fits | the program stops | `known_mistakes/a_number_too_large` |

## Types and control

| | Promise | If not | Shown by |
|---|---|---|---|
| T1 | A format has the values that it asks for, of the types that it asks for | an error | `known_mistakes/too_few_values` |
| T2 | A `switch` over the names of an enumeration has all of them, or a `default` | an error | `known_mistakes/switch_without_a_case` |
| T3 | A number without a name does not pass through a `switch` that returns in each case | the program stops | `promises/number_without_a_name` |
| T4 | A name of one enumeration is not taken for another | an error | `promises/name_of_another_enumeration` |
| T5 | Each path returns a value | an error | `known_mistakes/no_return` |
| T6 | A `Result` is looked at, and its value is only read where there is one | an error | `known_mistakes/result_dropped`, `known_mistakes/value_not_asked_for` |
| T7 | `=` is no comparison, and `|` is not for a `BOOL` | an error | `known_mistakes/one_sign_for_two`, `known_mistakes/one_bar_for_two` |
| T8 | An object is of the type that a cast says | the program stops, or an error | `promises/cast_to_another_type`, `known_mistakes/a_string_is_no_w` |
| T9 | What is `const` does not change | an error | `promises/const_is_changed` |
| T10 | What was printed before a stop comes out | | `promises/printed_before_it_stops` |
| T11 | The sides of an operator and the arguments of a call are worked out from left to right | | `promises/order_of_a_statement`, `tests/left_to_right.wyv` |

## Threads and work that waits

| | Promise | If not | Shown by |
|---|---|---|---|
| P1 | No round of a parallel loop touches what another one writes | an error | `attacks_by_threads/race_by_index`, `attacks_by_threads/race_neighbour`, `attacks_by_threads/race_read_other`, `attacks_by_threads/race_variable` |
| P2 | What threads share is `Shared`, and is changed in one step | an error | `attacks_by_threads/shared_plain`, `attacks_by_threads/shared_read_then_set`, `attacks_by_threads/shared_atomic` |
| P3 | A check in one round stops the program | the program stops | `attacks_by_threads/past_end`, `attacks_by_threads/sum_overflow` |
| P4 | Work that was started is waited for | an error | `attacks_by_threads/async_forgotten` |

## What is not covered

- **C, C++ and Rust.** What a function of another language does with what it gets is not checked. `wyvec bind` writes `guessed` and `look it up` where a declaration does not say enough.
- **A program that never ends.** Nothing says so: #1201.
- **A `BOOL` that says that something failed**, as `writeToFile:` does, can be left unread: #1222.
- **`--bare` and WebAssembly.** The checks are the same, and the tests above do not run there. A program only stops, without a word.

## Mistakes of the compiler

Those that gave a wrong answer or touched memory that was gone, in a version that was published. This list was begun with 0.9.5, and older ones are still missing: #1205.

| Found | In | What | Right since |
|---|---|---|---|
| #1249 | 0.9.5 and before | a choice between strings as an argument was worked out before what stands in front of it, where the type of that was not known | not in a release yet |
| `tests/left_to_right.wyv` | 0.9.5 and before | `v.a + [v step]`, where `step` changes `v.a`, had the new `v.a`. `p.k += [p step]` of an object had the old `p.k`, and C the new one | not in a release yet |
| #1062 | 0.9.0, 0.9.1, 0.9.3 | an object in a task could be gone after an `await` | 0.9.4 |
