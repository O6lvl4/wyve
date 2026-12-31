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
| Two kinds of classes. `@interface Ball : Struct` is a value: `Ball b`, not `Ball *b`, also from `[[Ball alloc] init]`. `@interface Node : Object` is an object behind a pointer, `Node *n`, as in Objective-C | What needs no identity costs nothing: it is not retained, released or shared. What does, as in a tree, has it: see [Objects](language.md#objects) |
| Arrays and dictionaries say what is in them, `Array<int> *`, and hold numbers and structs themselves | No boxes: `@1` in a literal is `1` |
| Only an `Object` can be `nil`, or be asked `isKindOfClass:`, and there is no `id` without a protocol | Any other name always leads to something, and its type is known |
| A message to `nil` stops the program, and so does reading a property of it. That is so for an array in an object as well, until `init` has made it | Objective-C goes on with 0, and the mistake shows up somewhere else |
| No inheritance. `respondsToSelector:` is for the methods of a protocol | Which method a call runs is known when compiling, or is one of a few |
| `id<Player>` as a parameter can be a struct too, without a `*`; elsewhere it is an object | The method is there once for each type that is a `Player`, so that it costs nothing |
| `forwardingTargetForSelector:` returns one property, and is for the methods of the protocols that a type keeps; no `forwardInvocation:` | Where a message goes is known when compiling |
| An `@optional` method is only called after `respondsToSelector:` | Objective-C finds out as the program runs |
| Overflow, a subscript out of range and division by zero stop the program. So does overflow of `UInteger` and `UInt32`, and `[@"99999999999" intValue]` | Objective-C goes on with a wrong number, or with other memory. In C, numbers without a sign start again at 0 |
| `int k = f;` with a `float f` is refused: write `(int)f` | In C the fraction is gone without a word. So is what does not fit; the cast stops the program then |
| `int a;` is 0, and `String *s;` is empty | In C a local variable without a value holds anything |
| `i < u` is `YES` for an `int i` that is -1 and a `UInteger u`. A `-1` written beside `u` is refused, as no `UInteger` is one | C makes a very large number of the -1 first |
| A category cannot replace a method that is there | Objective-C runs either of the two |
| `[rows addObject:row]` copies the row. Then `rows[0]` is that copy, and a `MutableArray<int> *r = rows[0];` is the same as `rows[0]` | Whatever is put in an array is a copy: numbers, structs, strings and arrays. In Objective-C both would be the same array |
| `node.values = mine;` copies an array of numbers, strings or structs, also into a `strong` property of an `Object`. After `[mine addObject:2];` the property does not have the 2; in Objective-C it does. **No error says so.** To change the one in the object, write `[node.values addObject:2]` | Such an array is a value. An array of objects is an object, so there both names lead to one array, as in Objective-C |
| A `strong` property of the type `String *` copies as `copy` does: after `n.name = text;` with a `MutableString *text`, what is appended to `text` is not in `n.name`. **No error says so** | A `String` never changes, whoever has it |
| A variable keeps the block that it is given first, and no method returns one | Which block a call runs is known when compiling, so it costs nothing |
| `weak` and `strong` are for the properties of an `Object`, and `__block` for the blocks that walk, as in `enumerateObjectsUsingBlock:`. No `atomic`, `retain`, `release`, `__weak` or `__strong` | A struct is not counted and never becomes `nil`, a variable is not counted either, and any other block has copies. The message says what to write |
| `dealloc` is for [objects of C](language.md#objects-of-c), to close them. An `Object` has none yet: what is to be done at the end goes into a method of its own, which you call | What an object has goes with it, so there is mostly nothing to do |
| A `Data` has its bytes as an `Array<Byte> *`, and there is no `MutableData` | An array can be read, cut and gone through, and a `MutableArray<Byte> *` be changed |
| No properties of a class | They would be variables outside of methods |
| `i++` is a statement, not a value | So that it is plain what comes first |
| No `&x` but for an [object of C](language.md#objects-of-c), no `*p`, `goto`, or `sizeof` but in `sizeof(xs) / sizeof(xs[0])` | A method returns what it makes, a struct if that is more than one value |
| No `@try` | A method returns what went wrong. What must not happen stops the program |
| No `#define`, `#if` | `const` names a number or a text, a method takes arguments, and all of a file is compiled on every machine |
| No variables outside of methods but constants, and no functions outside of an `@implementation` but `main` | What a method does depends on what it is passed |
| Text is UTF-8, and `length`, ranges and indexes count bytes: `@"日本語".length` is 9, and `[s substringToIndex:1]` of it is a third of a letter. Ranges that `rangeOfString:` gives fit. `compare:` goes by the bytes too, so `é` comes after `z`, and `uppercaseString` changes the letters of ASCII only | Files and other programs have it so, and nothing is converted. Objective-C counts in units of UTF-16, so there an emoji has 2 |
| A `String *` that was not set, or that is not in a dictionary, is empty and not `nil`: ask `if (s.length)`. `%@` shows nothing for it, and no `(null)` | Only an `Object` can be `nil` |
| Every string has the prefix `@""`, and contains it | Objective-C says `NO` |

## Not there yet

- A getter or a setter of your own for a property of an `Object`, also one that makes the value when it is first asked for: write a method with another name, and make arrays in `init`. In a `Struct` a `readonly` property can be a method.
- A block as a property.
- A `static` variable that changes, so also `+ (instancetype)shared` with one object for all: make it in `main` and pass it on.
- `+ f` and `- f` by the same name in one `Object`.
- In an `Object`: a struct as a property, and dictionaries of anything but objects. Objects in a struct.
- Sorting an array of objects, or searching it with a block.
- To add to an array of arrays, take from it or sort a row of it in a block. Reading it there, and writing to an element, works.
- Arrays more than three deep, and showing an array of arrays with `%@`.
- A method that returns a `MutableString *`.

[The language](language.md) says of each part what is missing.
