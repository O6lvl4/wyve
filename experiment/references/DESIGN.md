# Objects that refer to each other

A proposal. Nothing of it is in `wyvec`. What it would cost at run time is measured in [`README.md`](README.md).

Wyve has values: a struct is copied, and nothing refers to it. Lists, trees and graphs need more, and so does every
program that runs for long and has to give memory back piece by piece. A pool alone frees everything at once.

The aim: write it as in Objective-C, without lifetimes and without `free`. No use after free, ever. And the cost of
counting only where the compiler cannot show that it is idle.

## What one writes

```objc
@interface Node : Object
@property (nonatomic) int value;
@property (nonatomic, strong, nullable) Node *next;
@property (nonatomic, weak, nullable) Node *parent;
@end

- (void)countUp
{
    Node *p = self.parent;
    if (p) p.value += 1;
}
```

- **`Node *`** is an object: it has a place of its own, and several names can lead to it. `Ball b` stays a value.
- **`strong`** keeps it. As in Objective-C there can be several, and the last one to go frees it, at once.
- **`weak`** does not keep it, and is `nil` once it is gone.
- A plain variable is always good for as long as it is in use. There is nothing to write for that.
- What is left in a circle of `strong` goes when the pool closes.

clang reads all of this as Objective-C, with `NSObject` in place of `Object`.

## Three parts

**1. Counting that is mostly not there.** The rules are those of [Perceus](https://www.microsoft.com/en-us/research/publication/perceus-garbage-free-reference-counting-with-reuse/),
which Koka, Lean 4 and Almide use: the compiler puts the ups and downs of the count where they are due, and takes out the
pairs that do nothing.

- A method borrows its arguments: the caller has them for as long as the call lasts. Only one that is stored is counted.
- The last use of a name hands it on. Moving an object from one field to another counts nothing.
- A variable that looks at an object, as in `Node *n = list.head;`, is counted only if something that may free it runs while it
  is still in use.

That last question is where Wyve has it easier than Objective-C. Which method a call runs is known when compiling, and so is
the source of each. So the compiler can work out what each method may free, by class and by property. In Objective-C any message
may free anything.

**2. Numbers for `weak`.** Each place in memory has a number, one more each time it is freed. A weak reference is the place and the
number it had, in 8 bytes. If they differ, the object is gone. No table of weak references, as Objective-C has, and nothing
to clear when an object goes. A place whose number is used up, after a million times, is not taken again until the pool closes.

Where a weak reference is the **other end of an owning one**, as `parent` is of `left` and `right`, there is no need to compare. One says so once,
in a form that clang reads:

```objc
@property (nonatomic, strong, nullable) Node *left, *right;
@property (nonatomic, weak, nullable) Node *parent __attribute__((annotate("inverse: left, right")));
```

Then `parent` is no longer written by hand. `n.left = x;` sets `x.parent` to `n`, and when `x` leaves `n.left`, or `n` is freed, `x.parent` becomes `nil`
if it still says `n`. So it says `n` only while `n` has `x` in one of these properties, which means that `n` is there: reading it is reading a pointer. Core Data
has inverse relationships of this kind. The spelling is open, and so is whether the compiler can find such pairs by itself.

**3. The pool below.** An object belongs to the innermost `@autoreleasepool` it was made in, as arrays do. When the pool closes all of
it goes, circles too. A pool belongs to one thread, so counts need no atomic instructions.

## If the compiler cannot tell

This is where it differs from Rust. There, what the compiler cannot follow is an error, and the program has to be written in
another way. Here it is counted, and the program is right all the same:

```objc
Node *n = list.head;
[list removeFirst];               // may free what `n` is
WYVLog(@"%d", n.value);           // still there: `n` was counted, since it is used after that
```

So a better analysis makes programs faster, and never makes one valid that was not. And a change inside of one method cannot
break the callers, only slow them down.

Where speed matters one can insist, as with `@vectorize(require)`: a contract says that a method counts nothing, and what is
left is an error with its line. `wyvec why` lists what is left anywhere. Its name is open; `@counts(none)` in this text.

## Tried on paper

| | What the compiler can see | Counts |
|---|---|---|
| Walk a list, sum up | Nothing is freed on the way | none |
| `Node *old = n.next; n.next = old.next;` then use `old` | `old` left `n.next`, so the variable has it now. `n` belongs to the caller | one test when `old` ends: am I the last? If so its `next` moves, if not it is counted |
| Use `n` after `[list removeFirst]` | `removeFirst` frees a `Node` out of `head`, where `n` is from | one up, one down |
| Use `n` after `[log add:n.value]` | `add:` frees no `Node` | none |
| Climb from a leaf to the root by `parent` | Each step compares a number, or nothing if `parent` is an inverse | none |
| A cache: a table and a list, both `strong` | Two owners | up and down when it enters and leaves, none when it is found |
| A cache whose table is `weak` | One owner | none; a comparison for each look |
| Go through a list and call a block that may remove | The block is known when compiling, and it frees a `Node` | one up and down for each step |
| The same with a block that only reads | It frees nothing | none |
| `parent` is `strong`, too | A circle that the types show | works, and stays until the pool closes. `wyvec` should say so |
| Put an object from an inner pool in one of an outer pool | The rule that strings have today | an error |
| Pass an object to another thread | Its pool belongs to this one | an error, until pools can be handed over |

What is **hard** is the third line with more than one list. Is `n` from the same list that `removeFirst` is called on? By class and
property alone all lists look the same, so `n` is counted without need. Following where a name is from would save that; it need
not be there at first.

## What would have to be proven

The theorem to aim for: a program with the idle counting taken out does the same as one that counts everything, and neither touches an
object that is gone. Three steps:

1. A model in which everything is counted, and `weak` compares numbers or is an inverse: no access after a free, whatever the program does.
2. Each way to take a pair out keeps that: borrowing, handing on, and nothing freed in between.
3. What a method may free is worked out by the compiler; the checker that is proven only has to confirm it.

Almide has a checker for the balance of counts with proofs in Lean and Rocq (`crates/almide-perceus-belt`, `proofs/`). Its values do not
change once they are shared, so it has neither `weak` nor objects that are changed through two names. Those are new here.

## Next to others

| | Freed one by one | Written for it | Use after free | At run time |
|---|---|---|---|---|
| C | yes | `free` | possible | nothing |
| Rust, `Box` and borrows | yes | at times lifetimes | an error | nothing |
| Rust, `Rc` and `Weak` | yes | `clone`, `borrow`, `upgrade` | not possible | counts where they are written |
| Objective-C and Swift, ARC | yes | `strong`, `weak` | not possible with these | counts, mostly atomic, as far as the optimizer leaves them |
| This | yes | `strong`, `weak` | not possible | counts where the compiler cannot show they are idle; a comparison for `weak` |

It is no copy of Rust's guarantee: Rust also keeps two threads from racing, and tells you when something is still in use where you
thought it was gone. Here that shows as memory that is freed later, or as a count in `wyvec why`.

The parts are not new: Perceus, numbered places (Vale, slot maps) and pools are known. Whether anyone has put them together
like this we have not looked into.

## Open

- **`nil`.** `Node *` without `nullable` would never be `nil`, and one with it has to be asked first, as in `if (p)`. In Objective-C a message to
  `nil` does nothing, which hides mistakes.
- **When an object goes.** Should there be a `dealloc`, to close a file? If so its order and what it may do have to be settled.
- **A long list** must not be freed by a call for each object, or it runs out of stack.
- **Memory goes back to its class**, for the next object of the same kind, and to the system when the pool closes.
- **Fields that vary in size.** An object that keeps an array or a string (#142) needs them freed with it. That would settle #176, too.
- **No number, no count.** A class that nothing refers to by number, and whose objects have one owner each, needs neither of the two, which saves 8 bytes an object. The
  first is plain from the types. The second has to be worked out from every place that stores one.
- **`Ball` as an object.** Can one class be both, or does its first line decide?
- **C.** What does an object look like from there, and who keeps it?
