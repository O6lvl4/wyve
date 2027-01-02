# Wyve next to Objective-C

Most of what you write in Objective-C works in Wyve as it is. This page is about the rest:

1. [New names](#new-names) for the same things
2. [What changes without an error](#what-changes-without-an-error): **read this one first**
3. [What stops the program](#what-stops-the-program) instead of going on
4. [What the compiler refuses](#what-the-compiler-refuses), and what to write
5. [What is not there yet](#not-there-yet)
6. [What is the same](#the-same)

If something differs and is not on this page, it is a mistake: please report it.
To begin with the language itself, there is [a first program](start.md).

## New names

| Objective-C | Wyve |
|---|---|
| `NSString *` | `String *` |
| `NSArray<NSNumber *> *` | `Array<int> *`: numbers and structs go in as they are, and `@1` in a literal is `1` |
| `NSUInteger` | `UInteger` |
| `NSLog` | `Log` |
| `typedef NS_ENUM(int, Color) { … };` | `typedef enum : int { … } Color;`, as in C23 |
| `NS_ASSUME_NONNULL_BEGIN` | nothing: only an `Object` can be `nil` |
| `char`, `long`, `size_t` | `Byte`, `Int64`, `UInteger`: C's differ between machines |

## What changes without an error

The same lines build in both languages, and give another result.

| | Objective-C | Wyve |
|---|---|---|
| [An array given to a property](#arrays-are-copied), then changed | the property changes too | the property stays as it was |
| [A `MutableString` given to a `strong` property](#strings-are-copied), then changed | the property changes too | the property stays as it was |
| `[p.text stringByAppendingString:[p change]]`, where `text` is a `MutableString` and `change` changes it | what it is after `change` | what it was before |
| `[p.text appendString:[p renew]]`, where `renew` gives `p.text` another string | goes to the one from before | goes to the one that `p.text` is now |
| [`@"日本語".length`](#text-is-counted-in-bytes) | 3 | 9 |
| [A `String *` that is missing](#a-missing-string-is-empty) | `nil`, shown as `(null)` | empty, shown as nothing |
| `i < u` for an `int i` of -1 and an unsigned `u` of 1 | `NO`: C makes a very large number of the -1 | `YES` |
| `int a;` in a method | anything | 0 |
| `[s hasPrefix:@""]` | `NO` | `YES` |
| `[xs removeObjectsInArray:ys]` with two or more in `ys`, of a type with its own `isEqual:` and no `hash` | takes out only the same objects, as it looks by the `hash` first | takes out those that are equal. There is no `hash` |
| An `isEqual:` that changes the array in which `containsObject:`, `removeObject:` and the like are looking | may end with an exception | goes on with what is there then |
| One array given to a method twice, which goes through it by `for (x in a)` and adds to it by the other name | ends with an exception, "was mutated while being enumerated" | is refused, at the line of the call |
| One array of an object given to a method both to read and to change, `[T go:a.items into:a.items]` | what is added is seen by both names | is refused for numbers, strings and structs. Where `a` and `b` are one object, `[T go:a.items into:b.items]` is taken, and what is added is not seen in the first |

### Arrays are copied

An array of numbers, strings or structs is a value. Giving it to a property copies it, also to a `strong` one.

```objc
node.values = mine;
[mine addObject:2];          // node.values does not have the 2
[node.values addObject:2];   // now it does
```

It is the same for an array in an array: `[rows addObject:row]` copies the row, and
`MutableArray<int> *r = rows[0];` is the same as `rows[0]`.

An array of objects is an object itself, so there both names lead to one array, as in Objective-C.

### Strings are copied

```objc
MutableString *text = [MutableString stringWithString:@"a"];
node.name = text;            // a strong property of the type String *
[text appendString:@"b"];    // node.name is still "a"
```

A `String` never changes, whoever has it. So `strong` does here what `copy` does.

### Text is counted in bytes

Text is UTF-8, as in files and in other programs, and nothing is converted. `length`, ranges and indexes count bytes.

- `[@"日本語" substringToIndex:1]` is a third of a letter. Ranges that `rangeOfString:` gives fit.
- `compare:` goes by the bytes, so `é` comes after `z`.
- `uppercaseString` changes the letters of ASCII only.

### A missing string is empty

A `String *` that was not set, or that is not in a dictionary, is empty and not `nil`. Ask for its length:

```objc
String *name = names[@"nobody"];
if (name.length) { Log(@"%@", name); }
```

## What stops the program

Objective-C goes on here, and the mistake shows up somewhere else. Wyve stops at the place.

| What happens | In Objective-C |
|---|---|
| A message to `nil`, or reading a property of it. That includes an array in an object that `init` has not made | goes on with 0 |
| A number that overflows, also `UInteger` and `UInt32`, and `[@"99999999999" intValue]` | goes on with a wrong number |
| A subscript out of range of a C array | reads other memory |
| A division by zero | depends on the machine |
| A cast such as `(int)f` when the number does not fit | anything |

## What the compiler refuses

Most errors say what to write.

### Classes and objects

| Not in Wyve | Instead, and why |
|---|---|
| One kind of class | Two kinds. `@interface Node : Object` is an object behind a pointer, `Node *n`, as in Objective-C. `@interface Ball : Struct` is a value, `Ball b`, also from `[[Ball alloc] init]`: it is not retained, released or shared, so it costs nothing. See [Objects](language.md#objects) |
| An element of an array is always the object itself | For an array of structs the `*` says which: `Ball *b = balls[i];` is the element, and `b.speed = 5;` changes it, as in Objective-C. `Ball b = balls[i];` is a copy. The same in `for (Ball *b in balls)`. The array may not change while `b` is in use. See [An element itself, or a copy](language.md#an-element-itself-or-a-copy) |
| `[balls addObject:ball]` puts in the same object | For a struct it puts in a copy: what is done to `ball` afterwards does not reach the array |
| Inheritance | Protocols and categories. Which method a call runs is known when compiling, or is one of a few |
| `nil` or `isKindOfClass:` for anything but an `Object` | Any other name always leads to something, and its type is known |
| `id` without a protocol | `id<Player>`. As a parameter it can be a struct too, without a `*`; elsewhere it is an object |
| A category that replaces a method | Another name. Objective-C runs either of the two |
| `respondsToSelector:` for any method | Only for the methods of a protocol. An `@optional` one is only called after asking |
| `forwardInvocation:` | `forwardingTargetForSelector:`, which returns one property, for the methods of the protocols that a type keeps |
| Properties of a class | They would be variables outside of methods |

### Memory

| Not in Wyve | Instead, and why |
|---|---|
| `[x retain]`, `[x release]`, `atomic` | `strong` and `weak`, for the properties of an `Object`, and `__weak` for a variable that is one. A struct is not counted |
| `dealloc` in an `Object` | A method of your own, such as `close`, which you call. What an object has goes with it, so there is mostly nothing to do. [Objects of C](language.md#objects-of-c) do have a `dealloc`, to close them |
| `MutableData` | A `Data` has its bytes as an `Array<Byte> *`, and a `MutableArray<Byte> *` can be changed |

### Blocks

| Not in Wyve | Instead, and why |
|---|---|
| Giving a variable another block, or returning one | A variable keeps its first block. So it is known which one a call runs, and the call costs nothing |
| `__block` for any block | Only for blocks that walk, as in `enumerateObjectsUsingBlock:`. Any other block has copies |

### From C

| Not in Wyve | Instead, and why |
|---|---|
| `int k = f;` with a `float f` | `(int)f`. In C the fraction is gone without a word |
| `-1` beside a `UInteger` | No `UInteger` is -1 |
| `j = i++` | `i++;` in a line of its own, so that it is plain what comes first |
| `&x`, `*p` | A method returns what it makes, a struct if that is more than one value. `&x` is there for an [object of C](language.md#objects-of-c) |
| `goto` | Loops, `break` and `return` |
| `sizeof` | Only as `sizeof(xs) / sizeof(xs[0])` |
| `#define`, `#if` | `const` for a number or a text, a method for what takes arguments. All of a file is compiled on every machine |
| `@try` | A method returns what went wrong. What must not happen stops the program |
| Variables outside of methods | Constants only. What a method does depends on what it is passed |
| Functions outside of an `@implementation` | Methods. Only `main` stands alone |

## Not there yet

[The language](language.md) says of each part what is missing.

**In an `Object`**

- A getter or a setter of your own for an array, a dictionary or a set of numbers, strings or structs, as a method would return a copy of it.
- A struct with an array or a dictionary in it as a property.
- `+ f` and `- f` by the same name.

**Elsewhere**

- Objects in a struct.
- `Ball *b` for a struct that is not an element of an array in a variable: in an array of a property, from `[[Ball alloc] init]`, or as an argument.
- An array, a dictionary or a `__block` variable from outside in a block that is kept in a property, arrays of blocks, and a block as a property of a struct.
- A `static` variable that changes, so also `+ (instancetype)shared` with one object for all. Make it in `main` and pass it on.
- `indexOfObjectPassingTest:` in the middle of a statement: what it finds needs a name first, `auto found = [xs indexOfObjectPassingTest:…];`.
- Adding to an array of arrays in a block, taking from it, or sorting a row of it. Reading it there, and writing to an element, works.
- Arrays more than three deep, and showing an array of arrays with `%@`.
- A method that returns a `MutableString *`.

## The same

- **Classes**: interfaces, categories, class extensions with properties of their own, `{ int _count; }` in an `@implementation`, `self`, `@synthesize`, `instancetype`, `[[… alloc] init]`, `new`, `self = [super init]`
- **Properties**: `nonatomic`, `readonly`, `copy`, `strong`, `retain`, `assign`, `getter=`, `setter=`, `_x`, getters and setters as calls or with a dot, `nonnull`, `nullable`
- **Literals**: `@"…"`, `@[…]`, `@{…}`, subscripts, `mutableCopy`, `Array<Array<int> *> *`
- **Structs and arrays of C**: `typedef struct`, `{1, 2}`, `{.x = 1}`, `(Point){1, 2}`, `{0}`, `int xs[2][3]`, enumerations
- **Control**: `if`, `if (n)`, `for`, `for … in`, `while`, `while (1)`, `do`, `switch`, `? :`, `a ?: b`, `a = b += 1`
- **The rest**: blocks as arguments and in variables, `const`, `static … const`, `auto`, `__auto_type`, `@autoreleasepool`, `#import "…"`, `#pragma mark`
