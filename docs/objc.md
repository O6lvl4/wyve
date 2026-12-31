# Wyve next to Objective-C

Wyve is written as Objective-C is. This page says where the two differ, and why, so that a difference is a
decision and not an accident. To begin, there is [a first program](start.md). What is not here and does not work as in Objective-C is a mistake: please report it.

## The same

Interfaces, categories, class extensions with properties of their own, `{ int _count; }` in an `@implementation`, methods and messages, `self`, properties with `nonatomic`, `readonly`, `copy`, `strong`, `retain`,
`assign`, `getter=` and `setter=`, `_x`, getters and setters as calls or with a dot, `typedef struct`, `{1, 2}`, `{.x = 1}`, `(Point){1, 2}`, `{0}`, enumerations, `const`,
`static … const`, `if (n)`, `while (1)`, `if`, `for`, `for … in`, `while`, `do`, `switch`, `? :`, blocks as arguments and in variables, `int xs[2][3]`,
`Array<Array<int> *> *`, `auto`, `__auto_type`, `@autoreleasepool`, `@"…"`, `@[…]`, `@{…}`,
subscripts, `mutableCopy`, `[[… alloc] init]` and `new`, `instancetype`, `self = [super init]`,
`@synthesize`, `nonnull` and `nullable`, `a ?: b`, `a = b += 1`, `#import "…"`, `#pragma mark`.

## Another name

| Objective-C | Wyve |
|---|---|
| `NSString *`, `NSArray *`, `NSUInteger`, `NSLog` | `String *`, `Array<int> *`, `UInteger`, `Log` |
| `typedef NS_ENUM(int, Color) { … };` | `typedef enum : int { … } Color;`, as in C23 |
| `NS_ASSUME_NONNULL_BEGIN` | nothing: no name can be `nil` |
| `char`, `long`, `size_t` | `Byte`, `Int64`, `UInteger`: C's differ between machines |

## Different on purpose

| In Wyve | Because |
|---|---|
| Structs have methods, and an object is a struct: `Ball b`, not `Ball *b`, also from `[[Ball alloc] init]` | It is a value. Nothing is retained, released or shared |
| Arrays and dictionaries say what is in them, `Array<int> *`, and hold numbers and structs themselves | No boxes: `@1` in a literal is `1` |
| No `nil` but for an `Object`, no `isKindOfClass:`, or `id` without a protocol | Any other name always leads to something, and its type is known |
| No inheritance. `respondsToSelector:` is for the methods of a protocol | Which method a call runs is known when compiling, or is one of a few |
| `id<Player>` as a parameter can be a struct too, without a `*`; elsewhere it is an object | The method is there once for each type that is a `Player`, so that it costs nothing |
| `forwardingTargetForSelector:` returns one property, and is for the methods of the protocols that a type keeps; no `forwardInvocation:` | Where a message goes is known when compiling |
| An `@optional` method is only called after `respondsToSelector:` | Objective-C finds out as the program runs |
| Overflow, a subscript out of range and division by zero stop the program | Objective-C goes on with a wrong number, or with other memory |
| `int k = f;` with a `float f` is refused: write `(int)f` | In C the fraction is gone without a word. So is what does not fit; the cast stops the program then |
| `int a;` is 0, and `String *s;` is empty | In C a local variable without a value holds anything |
| `-1 < u` is `YES` for a `UInteger u` | C makes a very large number of the -1 first |
| A category cannot replace a method that is there | Objective-C runs either of the two |
| `[rows addObject:row]` copies the row. Then `rows[0]` is that copy, and a `MutableArray<int> *r = rows[0];` is the same as `rows[0]` | Whatever is put in an array is a copy: numbers, structs, strings and arrays. In Objective-C both would be the same array |
| A variable keeps the block that it is given first, and no method returns one | Which block a call runs is known when compiling, so it costs nothing |
| No `weak`, `atomic`, `retain`, `release`, `dealloc`, `__block`, `__weak` or `__strong` | Nothing is counted or becomes `nil`, a struct is not locked, and a block has copies. The message says what to write |
| A `Data` has its bytes as an `Array<Byte> *`, and there is no `MutableData` | An array can be read, cut and gone through, and a `MutableArray<Byte> *` be changed |
| No properties of a class | They would be variables outside of methods |
| `i++` is a statement, not a value | So that it is plain what comes first |
| No `&x`, `*p`, `goto`, or `sizeof` but in `sizeof(xs) / sizeof(xs[0])` | A method returns what it makes, a struct if that is more than one value |
| No `@try` | A method returns what went wrong. What must not happen stops the program |
| No `#define`, `#if` | `const` names a number or a text, a method takes arguments, and all of a file is compiled on every machine |
| No variables outside of methods but constants, and no functions outside of an `@implementation` but `main` | What a method does depends on what it is passed |
| Messages say `String`, and `length` counts bytes | Text is UTF-8 |

## Not there yet

Arrays of arrays of arrays,
and all of `int xs[2][3]`, or an array of arrays, in a block.
