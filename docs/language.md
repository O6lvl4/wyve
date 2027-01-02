# The language

This describes what `wyvec` accepts. Whatever is not supported is refused by name, with exit code 3.

## A file

```objc
@interface Search                       // what callers see, and the contracts
@effect(reads(values))
@bounds(values: n)
+ (UInteger)indexOf:(int)key
              in:(const int *)values
           count:(UInteger)n;
@end

@implementation Search                  // checked against the @interface
+ (UInteger)indexOf:(int)key
              in:(const int *)values
           count:(UInteger)n
{
    for (UInteger i = 0; i < n; i++) {
        if (values[i] == key) { return i; }
    }
    return n;
}
@end
```

A call names each argument: `[Search indexOf:7 in:values count:n]`. Every call is settled at
compile time.

As in Objective-C, a method's name is its **selector**: every label with its colon, in order. So
`find:`, `find:in:` and `in:find:` are three methods, and `+ size` and `- size` are two. Types and
parameter names are not part of it: two methods with one selector and other types are an error.
Labels after the first can be left out, `+ (int)from:(int)a :(int)b`, and then the call leaves them
out too: `[Range from:1 :5]`.

For C the name is made of the same parts. A colon becomes `_`, a `-` method has `__` after its
type, and a `_` inside a name becomes `_1`, so that no two methods meet:

| Method | In C |
|---|---|
| `+[Search indexOf:in:count:]` | `Search_indexOf_in_count_(key, values, n)` |
| `+[Screen height]` | `Screen_height()` |
| `-[Ball moveBy:]` | `Ball__moveBy_(&ball, by)` |

`const UInteger BLOCK = 32;` outside of methods names a number, and `const String *NAME = @"wyve";` a text. The value of a number can be worked out from
other constants, `const int BYTES = 4 * WORDS;`, and has to fit its type. `static` changes nothing.
There are no variables outside of methods, and no functions but `int main(void) { … }`, which makes a
file a program.

A method that is only in the `@implementation` can be called in its own file and nowhere else. One that
needs a contract, such as `@bounds`, is declared in an `@interface Ball ()` for that. A parameter may have
one name in the `@interface` and another in the `@implementation`.

## Several files

```objc
#import "Ball.wyv"
#import "shapes/Circle.wyv"
```

`#import` goes before everything else. The path starts at the file it is in. A file is read
once, however many ask for it, and two files may import each other. There are no header files:
what is in an `@interface`, and every `const`, can be used by a file that imports it.

It has to import it itself. What an imported file imports does not count. An interface has one
name in the whole program. All files are checked and compiled as one program, and
messages name the file and line.

## Packages

A folder with a `Package.wyv` is a package:

```objc
@package Game from:@"github.com/you/game"
@requires Physics at:@"../physics"
@end
```

```objc
@import Physics;
@import Maps (World as MapWorld);

[World step:bodies count:n by:0.5f];
```

- The `.wyv` files in the folder itself are what other packages see. Folders further down are
  the package's own business, and `#import` cannot leave the package.
- Names in two packages never meet, so they need no prefix. If a file imports two packages
  that both have a `World`, it has to give one of them another name before it can use either.
  A name of one's own package always comes first.
- What a package imports is not passed on. Packages cannot import each other in a circle.
- Functions of other packages that a program does not reach are checked, but not compiled into
  it.

### From the network

```console
$ wyvec add github.com/someone/physics
Physics 1.4.0 from github.com/someone/physics
  it only computes: it cannot print, or touch files or the network
  use it with `@import Physics;`
```

This puts a line into `Package.wyv`, and the hash of the package's files into `Package.lock`.
Keep both with the source.

```objc
@requires Physics 1.4.0 from:@"github.com/someone/physics"
```

- An address is that of a git repository, reached by `https`. A version is a tag, `v1.4.0`.
- `1.4.0` means at least that. Of all the versions that the packages of a program ask for, the
  highest is taken, and never a higher one, so the answer only changes when somebody changes a
  `Package.wyv`. Versions that begin with another number are different packages, and a program
  can have both.
- `wyvec fetch` gets what `Package.wyv` asks for and is not here yet. Only `add` and `fetch` use
  the network. `run`, `exe` and all other commands work with what is here.
- Nothing of a package is run when it is fetched. Only its `.wyv` files are taken.
- `add` says what the package can do outside its own memory: print, read files, write files, read
  standard input, see the program's arguments. It is read from the code, and so is what a new
  version can do that the one before could not.
- Every build compares the files with the hash in `Package.lock`. A tag that was moved, or a
  file that was changed, is an error. The first time, there is nothing to compare with: what
  `add` finds at the address is believed.
- `add` compiles a package before it writes anything, and says what the package can do. If a new
  version can print and the old one could not, it says that too.

Packages are kept in `~/.cache/wyve/packages`, or where `WYVE_PACKAGES` says.

## Types

| Type | Holds |
|---|---|
| `UInteger`, `Integer` | Unsigned and signed, as wide as an address. Lengths and subscripts are `UInteger` |
| `UInt64`, `Int64` | Unsigned and signed, 64 bits on every machine |
| `int`, `Int32` | Signed, 32 bits on every machine. Two names for one type |
| `UInt32` | Unsigned, 32 bits on every machine. Beside an `int` both become an `Int64` |
| `Byte` | 0 to 255. Can be compared, stored and cast, but not added |
| `float`, `double` | `1.0f` is a `float`, `1.0` a `double` |
| `BOOL` | `YES` or `NO`, and never a number |
| `String *` | Bytes and their number |
| `T *`, `const T *` | An array of `T`, as a parameter |

These names are the language's, and no type of a program can have one; nor `Struct`, `Array`, `MutableArray`,
`Dictionary`, `MutableDictionary`, `Log` and `Print`. `File`, `Input`, `ProcessInfo`, `Bits` and `Math` only come with it:
a type of your own by such a name goes before them, wherever it is seen. Up to 0.3 all of them began
with `WYV`. `wyvec run tools/drop_prefix.wyv -- <folder>` rewrites older sources.

What comes with the language is a package, `Wyve`, to the compiler. A program sees the names above and those this text tells of; what
they are made of has names that cannot be written in a program. So any other name is free, and no package can be called `Wyve`.

`Integer` and `UInteger` are to Wyve what `NSInteger` and `NSUInteger` are to Objective-C: the whole numbers that are natural to
the machine, as wide as an address. On a Mac and on Linux that is 64 bits, and in [WebAssembly](#webassembly) 32. On both, a result
that does not fit stops the program.

- Take `UInteger` to count and to point: how many, how long, which one.
- Take a type that says its width for what is kept or sent: `Int64` or `UInt64` for the size of a file, a time, an id, a hash or a
  large sum, and `UInt32` or `Byte` for many in an array, or for the format of a file.

Where an address has 64 bits, `UInteger` is another name for `UInt64`, and the two mix without a cast. Messages say `UInteger` for
both. Where it has 32, a `UInt64` becomes a `UInteger` only by a cast, `(UInteger)size`, which stops the program if the value does
not fit; the other way goes by itself. `wyvec check f.wyv --target wasm32-wasip1` finds the places on any machine.

C's `char` and `long` differ between machines, and are refused. Whole numbers may be written
in hexadecimal or as `'a'`.

## Expressions and statements

- `+ - * / %`, comparisons, `&& || !`, and `& | ^ ~ << >>` on `int` and `UInteger`. As in C,
  `==` binds tighter than `&`.
- A value gets a wider type by itself where every value of the first is one of the second: a `Byte` as an
  `int`, an `int` as a `Int64` or a `double`, a `float` as a `double`. As in C it is worked out in its own
  type first, so `double d = 7 / 2;` is 3. All else takes a cast, `(int)x`, which stops the program if the value
  does not fit.
- A subscript can be an `int`, and stops the program if it is negative.
- `[Bits ofDouble:x]` and `ofFloat:` give the bits of a number as a `UInt64`, and `toDouble:` and
  `toFloat:` the number with these bits. Every `NaN` gives the same bits, `0x7FF8000000000000` or
  `0x7FC00000`. `toFloat:` traps on more than 32 bits.
- `fma(a, b, c)` is `a * b + c`, rounded once, of `float`s or `double`s.
- `0x1.8p1` is 3: a number by its bits, as in C.
- `sqrt(x)`, `floor(x)`, `ceil(x)`, `trunc(x)`, `round(x)` and `fabs(x)` are as in C, and give a `float` for a `float`
  and else a `double`. `round` goes away from 0 at a half. `sqrtf(x)` and its like are there for a `float`, too. A loop
  with them goes on vectors, and they give the same on every machine.
- `copysign(a, b)` is `a` with the sign of `b`.
- `MIN(a, b)`, `MAX(a, b)` and `abs(x)` work each side out once. `abs` takes a whole number, and stops the program for the
  least one, which has no opposite.
- `M_PI`, `M_E`, `M_SQRT2` and the others of C, `INT_MAX`, `INT_MIN`, `INT64_MAX`, `IntegerMax`, `UIntegerMax`, `DBL_MAX`,
  `FLT_EPSILON`, `INFINITY` and `NAN` are there without an `@import`. A constant of your own with such a name goes before it.
- `asin`, `acos`, `sinh`, `cosh`, `log2`, `log10`, `exp2`, `cbrt` and `hypot(x, y)` are less than one unit in the last place off, and there with an `f` for
  a `float`. `fmin(x, y)` and `fmax(x, y)` leave out what is not a number, which `MIN` and `MAX` do not.
- `fmod(x, y)` and `fmodf(x, y)` give what is left of `x`, exactly, as in C. `arc4random()` and `arc4random_uniform(n)` give a `UInteger` that nobody
  can guess, below 2^32 or below `n`. `exit(code);` ends the program after what was printed is out; nothing behind it is reached.
- `sin`, `cos`, `tan`, `atan`, `atan2(y, x)`, `exp`, `log`, `tanh` and `pow(x, y)` give a `float` for `float`s and else a
  `double`; `sinf(x)` and its like are there for a `float`, too. They are worked out here, not by the system, so they give
  the same on every machine: at most 1 unit in the last place off, for angles of any size, and nearly always the closest
  number there is to a `float` (`exp` of a `float`: 1.3 units). Loops that only fill arrays with them go on vectors; for `sin`, `cos`, `tan`, `log` and `pow` the arrays that are filled have to be
  `restrict`, or made by the function.
- `test ? a : b` works out only the side it takes.
- `a ?: b` is `a` unless that is 0, and works `a` out once. `a = b = 0;` sets both, the last one first.
- `auto x = e;` has the type of `e`, as in C23, and `const auto x = e;` does not change. So do `for (auto x in xs)` and
  `for (auto i = 0; …)`. An element that does not change is `for (const auto x in xs)`. `__auto_type` is the same.
- `x += e;`, the same with any other operator, `x++;` and `x--;` are statements, not values.
- `if`/`else`, `for`, `while`, `do … while`, `switch`, `break`, `continue`, `return`, and recursion.
- `[text length]` and `[xs count]` are the length of a string or of any array.
- `if`, `while`, `for`, `? :`, `&&`, `||` and `!` take a `BOOL` or a number, which says yes unless it is 0: `if (xs.count)`.
  A string or a struct is no condition, and `BOOL b = n;` is refused: write `n != 0`.
- `<`, `==` and the like take an `int` or a `Integer` beside a `UInteger`, and compare the numbers: -1 is less than
  any `UInteger`. In C it is more than nearly all of them. Sums of the two still take a cast.
- Operands and arguments are worked out from left to right.
- A parameter can be assigned to, unless it is a length in `@bounds`.
- A struct that is passed is the method's own copy. `a.n = 5;`, `[a.xs addObject:1];` and `[a up];` change that one, and what was
  passed stays as it was. A block cannot change a struct from outside it.
- `const int x = 1;` cannot be changed after that. Neither can a `const` struct, array or parameter.
- `010` is octal, so 8. `.5`, `1.5F` and `@"one " @"two"` are as in C.
- `int a;` is 0 at first, `BOOL b;` is `NO`, `String *s;` is empty, and so is each field of `Ball b;`. In C such a variable
  holds anything. An array says what it is, `= [MutableArray array]`, and so does a `const`.
- `const double xs[] = {1.5, 2.5};` in a function, with all its numbers written out, is a part of the program: nothing is
  made or filled when the function runs.
- `static const int days[12] = {31, 28, 31};` and `static String *const names[] = {@"a", @"b"};` outside of methods are such arrays for all of
  them, and for the files that `#import` this one. What is left out is 0, or empty. A method may return `names[n]`.
- `int a = 1, b = 2;` declares both, and so does `Array<int> *a = @[1], *b = @[2];`, for any type. Comments are `// …` and `/* … */`.

`for (UInteger i = 0; i < n; i++)` is the form that kernels are made of. Where `i` is changed
inside, it is a loop like any other, and no kernel. In a function `for (int i = 0; i < n; i++)` is as fast, if neither `i` nor `n` changes inside; else each
round asks if `i` still fits an `int`, which keeps the loop off vectors. Any other start, test and step make an ordinary loop: `for (int i = n; i > 0; i -= 2)`,
`for (int i = 0, j = n; i < j; i++, j--)` or `for (;;)`.

`for (int x in xs)` goes through an array of any kind, also one that a call returns (`in [Table primesBelow:n]`), the bytes of a string (`Byte c in text`), or
the keys of a dictionary (`String *key in sums`). `x` is a copy. What a loop goes through cannot
grow, shrink or be sorted inside it; that is an error when compiling.

```objc
typedef enum : int { ColorRed, ColorGreen = 5, ColorBlue } Color;

switch (color) {
    case ColorRed: return 1;
    case ColorGreen:
    case ColorBlue: n = 2; break;
    default: n = 0;
}
```

`typedef enum { … } Color;` and `enum { … };` are the same with other words, and a value can be worked out as for a
constant: `ColorBoth = ColorRed | ColorGreen`.

`typedef int Meters;` gives a type another name, as does `typedef BOOL (^Before)(Ball a, Ball b);`.

As in C, a case without a `break` runs on into the next. An enumeration is another word for `int`. A `switch` whose cases are names of one has to have
all of them, or a `default`: one that is forgotten is an error. If each `return`s and nothing comes after the `switch`, that is a `return` on every path, and a
number that has no name stops the program. So it is with those of the library, such as `JSONType`. For a number, `case 3:`, nothing is asked. `Color c = KindA;`, a name of another
enumeration, is an error, too, where the type of a variable, a parameter or a property is known; `(int)KindA` is its number.

These stop the program: a subscript past the end, integer overflow, division by zero, a shift
by the width or more, and a cast whose value does not fit.

A hash calculates with numbers that start again at 0 when they are too large, as those without a sign do in C. For 32 bits write that with 64: `h = (UInt32)(((UInt64)(h ^ c) * 16777619) & 0xffffffff);`.

## Arrays and buffers

In a function every array parameter needs a length: `@bounds(values: n)`. It may be a product,
`@bounds(a: rows * columns)`, or a number, `@bounds(buckets: 32)`. A call may pass part of an array, `a + row * columns`, and is
checked to pass as much as the callee expects. Where both sizes are known, an array that is too short is an error when the
program is compiled.

An array of a function's own is declared as in C:

```objc
int counts[n];
int days[] = {31, 28, 31};
Point corners[2] = {{0, 0}, {4, 3}};
```

It is zeroed, but for what is given, each time the declaration is reached, and freed when the call ends. How
long it is has to be known when the function starts: a number, a constant, or parameters that do not change.

`int cells[rows][columns];` has two lengths, or more, and `cells[i][j]` checks each. In memory it is one array, row after row,
and that is what a method that takes an `int *` sees. A row, `cells[i]`, can be passed as an `Array<int> *`, or as a `const int *` with its length. `int cells[][2] = {{1, 2}, {3, 4}};` counts
its rows.

Memory that lives longer comes from a pool:

```objc
@autoreleasepool {
    Array<int> *squares = [Table squaresBelow:n];               // from a function that returns one
    MutableArray<Ball> *balls = [MutableArray arrayWithLength:n];    // zeroed; balls.count is n
}                                                                  // both are freed here
```

As in Objective-C, what is made by a method like `arrayWithLength:` belongs to the innermost pool
that is open, or, in a function that opens none, to its caller's. What only a method itself
uses is freed when it returns, and what only a round of a loop uses when the round is over, as if there were a pool. That is so where nothing made there
is given back, kept for later or added to an array from outside; else it waits for the pool that is open, and an `@autoreleasepool` in the loop is of use. If an array or a dictionary
from outside gets longer in the loop, what its rounds made is freed now and then: some MB of it may be there at a time.
Where more than 24 arrays may get longer, it waits for the pool that is open: an array of structs counts once for each field, a dictionary four times, and arrays of the same type together once. There is no `alloc`, as nothing
is owned by a variable. A function may return a string, or an array or a dictionary of anything (see below),
but not a buffer of its own. Pointers cannot be stored, and a
name cannot be used outside its pool, so there is no way to write a use after free. A single
array cannot be freed early.

An array that grows is from a pool too:

```objc
MutableArray<int> *found = [MutableArray<int> array];
for (UInteger i = 0; i < n; i++) { if (xs[i] > 0) { [found addObject:xs[i]]; } }
return found;                                   // to the caller, found.count long
```

`T` is a plain type or a struct. Besides `addObject:` there are `removeLastObject`,
`removeAllObjects`, `count`, and `arrayWithCapacity:` for when it is known how much will come.
`found[i]` reads and writes, and traps from `count` on.

These do what they do in Objective-C, on arrays of numbers, structs and strings, also where one is a property:

```objc
[found insertObject:3 atIndex:0];               // what is there moves up
[found removeObjectAtIndex:1];                  // what comes after moves down
[found replaceObjectAtIndex:0 withObject:4];    // found[0] = 4;
found.firstObject; found.lastObject; [found objectAtIndex:0];
[found containsObject:4];
[[found indexOfObject:4] valueOr:0];            // a `Result<UInteger> *`: the first that is equal, or the error `NotFound`
auto big = [found indexOfObjectPassingTest:^BOOL(int x, UInteger i, BOOL *stop) { return x > 3; }];   // the first for which the block says `YES`, or `NotFound`
[found removeObject:4];                         // all that are equal
[found exchangeObjectAtIndex:0 withObjectAtIndex:1];
[found isEqualToArray:other];                   // as many, and each equal to the one in its place; `isEqual:` does the same
Array<int> *part = [found subarrayWithRange:MakeRange(1, 2)];   // a copy, with a name or after `return`
Array<int> *more = [found arrayByAddingObject:7];               // so are these, and arrayByAddingObjectsFromArray:
Array<int> *turned = [[found reverseObjectEnumerator] allObjects];
for (int x in [found reverseObjectEnumerator]) { … }            // from the end, without a copy
[found removeObjectsInRange:MakeRange(0, 2)];                   // what comes after moves down
[found removeObjectsInArray:other];                             // all that are equal to one of those
[found setArray:other];
```

A block picks what stays, and a dictionary gives its keys in the order of its values:

```objc
Array<int> *large = [found filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(int x) { return x > 3; }]];
Array<String *> *best = [sums keysSortedByValueUsingComparator:^(double a, double b) { return b > a ? 1 : b < a ? -1 : 0; }];
```

An array of objects is filtered in the same way, with `^BOOL(Ball *b) { … }`. The result has the same objects.

Such an array needs no name where it is used at once: `[[xs arrayByAddingObject:3] lastObject]`, `[T sum:[xs sortedArrayUsingSelector:@selector(compare:)]]`. As with a
literal, it has to have one where it would be made at another time.

An array has no `nil` in it, so `firstObject` and `lastObject` trap if it is empty. Structs cannot be looked for or compared. Of a row of an array of arrays there are `firstObject`, `lastObject` and `objectAtIndex:`, as in `[g[1] lastObject]`, and `g.lastObject.count` is the length of the last row; the other methods are not there yet.

It can also grow in an `@autoreleasepool` inside the one it is from. If it had to move there, it moves out when that pool closes,
also by `break` or `return`. That happens only when its room was used up, so not in each round of a loop:

```objc
for (String *line in lines) {
    @autoreleasepool {                          // what is made for a line is freed after it
        [found addObject:[Words countIn:line]];
    }
}
```

A function can grow what it is passed, and the caller sees it. The same goes for dictionaries.

```objc
+ (void)count:(String *)line into:(MutableDictionary<int> *)seen;

[Words count:line into:seen];
```

Such a function cannot have an `@effect`, or be called from C yet.

One that only reads a dictionary takes a `Dictionary<int> *`, and can be passed either kind.

A method returns arrays and dictionaries as in Objective-C:

```objc
+ (Array<String *> *)longer:(UInteger)n in:(Array<String *> *)words {
    MutableArray<String *> *found = [MutableArray array];
    for (String *w in words) { if (w.length > n) { [found addObject:w]; } }
    return found;                               // the caller has this very one: nothing is copied
}

Array<String *> *some = [Words longer:3 in:words];
[Words longer:3 in:words].count; [Words longer:3 in:words][0]; [[Words longer:3 in:words] lastObject];
for (String *w in [Words longer:3 in:words]) { … }
```

What is returned is the caller's own: later changes of what it was made from do not show in it. It lies in the caller's pool,
also if it was made in an `@autoreleasepool` of the method. An array that is made in the method and returned at its end is not
copied; `return self.items;` copies. `Array<T> *` cannot be given to a `MutableArray<T> *`; `[[… f] mutableCopy]` can. Such a call
cannot stand after `&&`, `||` or `?`, or in the condition of a loop: give what it returns a name first. C cannot call these
methods, but for those that return an array of numbers of their own.

One that only reads takes an `Array<T> *`, as with `NSArray` and `NSMutableArray`. It can be passed
either kind, and any array whose length is known. How much is in it comes along, so there is no `@bounds`.

```objc
+ (int)sum:(Array<int> *)xs
{
    int sum = 0;
    for (int x in xs) { sum += x; }             // xs[i] and xs.count too; writing to it is an error
    return sum;
}
```

`Array<int> *b = a;` is another name for the same array, as in Objective-C: nothing is copied, and what is added to `a` later is in `b` as well.

For C this is `int T_sum_(const int *xs, size_t count)`.

An `Array` does not change once it has a name, whether it was written out, came from a call, or was passed. What is to change is a
`MutableArray`: `[MutableArray arrayWithLength:n]` has `n` zeros in it, and can grow from there. Either may be passed where a
`const int *` is expected, and a `MutableArray<int> *` where an `int *` is.
For C, such a function returns a pointer and a length. They are valid until the C code closes
the pool it opened: [`pools.c`](../tests/pools.c). Each thread has its own pools.

`[xs addObjectsFromArray:ys];` adds all of another array. `[xs sort];` puts an array of numbers in
order, upwards. It needs up to as much memory again while it runs, and stops the program if there is none.
`NaN` has no place in an order, so with one in the array the rest may be out of order; nothing is lost.

An array can be written out, with the type of its elements in front. `@[…]` does not change, and
`mutableCopy` makes one that does:

```objc
Array<int> *days = @[31, 28, 31];
MutableArray<int> *primes = [@[2, 3, 5] mutableCopy];
for (String *s in @[@"one", @"two"]) { … }
```

`[MutableArray arrayWithObject:x]`, `[MutableArray arrayWithObjects:x, y, nil]` and `[MutableArray arrayWithArray:xs]` are other ways to write
`[@[x] mutableCopy]`, `[@[x, y] mutableCopy]` and `[xs mutableCopy]`. The first two are there for `Array` as well.

A variable can be given another array, dictionary or set:

```objc
MutableArray<int> *row = [MutableArray array];
for (int x in xs) {
    [row addObject:x];
    if (row.count == 8) { [rows addObject:row]; row = [MutableArray array]; }
}
```

What is in the other one is copied into it, but for `[MutableArray array]`, which only empties it. That cannot be told from what Objective-C does as long as
nobody else holds either of the two, and where that may be so there is an error: after `MutableArray<int> *same = row;`, in a loop over `row`, when a block uses
`row`, or in `row = other;` if `other` is used afterwards. `row = [other mutableCopy];` always goes. An `Array` stays what it is, and so does what a method was passed.

The elements are values, so there is no `@1`. A literal can be passed as it is, and so can
`@{…}` and `[Set setWithArray:…]`: `[T sum:@[1, 2, n]]`, `[xs addObjectsFromArray:@[3, 4]]`, `[@[@"a", @"b"] componentsJoinedByString:@"-"]`. It is made
in front of the statement. Where that would change what is in it, after a method was called in the same statement, behind `&&`, `||` or `?` or in the
condition of a loop, it needs a name first; one of constants never does.

Strings go in arrays as well:

```objc
MutableArray<String *> *names = [line componentsSeparatedByString:@","];
[names addObject:@"Tokyo"];
[names sort];                                        // by bytes
for (String *name in names) { Log(@"%@", name); }
String *all = [names componentsJoinedByString:@", "];
```

Their bytes are copied, into one piece of memory for the whole array. `names[0] = @"Osaka";` puts another in the place of one, and
`names[0][1]` is a `Byte` of it.

A string that was taken out, `String *first = names[0];`, stays as it is when the array is sorted, emptied or filled again, and so
does the key of a dictionary. The bytes of what is removed or replaced are used again, unless a string that was taken out may still be in
use when another goes in: then they stay in memory until the pool closes. So `String *s = names[0];` belongs into the block that needs it,
and not in front of a loop that adds and removes for long and uses `s`. They stay, too, in an array that a method changes for its caller. `[String stringWithBytes:bytes length:n]` is a copy.

Arrays can hold arrays:

```objc
MutableArray<Array<int> *> *rows = [MutableArray array];
[rows addObject:@[1, 2, 3]];
[rows addObject:xs];                                 // a copy of xs, as it is now
int last = rows[0][2];                               // both subscripts are checked
for (Array<int> *row in rows) { sum += [Table sum:row]; }
rows[1] = @[4];                                      // a row can be replaced, but not changed
```

A row can hold numbers, structs or strings. All rows lie in one piece of memory, one after the other, so `Array<int> *row = rows[i];` costs
nothing, and `row` stays as it is whatever happens to `rows`. For that, a row that was removed or replaced takes up its memory until the pool closes.
Methods can take and return such an array. A block sees one from outside, its rows, and an array like `int cells[2][3]`. It can write to an element where a
method could, but not yet add to such an array, take from it or sort a row.

Where the rows are to change as well, both are a `MutableArray`:

```objc
MutableArray<MutableArray<int> *> *next = [MutableArray array];
for (int i = 0; i < n; i++) { [next addObject:[MutableArray array]]; }
[next[a] addObject:b];
next[a][0] = c;
MutableArray<int> *row = next[a];                 // the same row, and no copy
[row addObject:d];
```

A row whose room is used up moves to the end of the memory, with room for twice as many; its old place is free again when the pool closes. While
`row` is there, no rows can be taken out of `next` or replaced; that is an error when compiling. The rows can hold strings as well: then `row` keeps what is there when it gets its name, and in `for (MutableArray<String *> *row in next)` it is the one in the array. `[next[a] sort]` puts
one in order, and so does `sortUsingComparator:`.
`[xs mutableCopy]` makes an array of its own from any other.

They can be three deep, in a variable, a parameter or a property:

```objc
MutableArray<MutableArray<MutableArray<int> *> *> *cube = [MutableArray array];
[cube addObject:@[@[1, 2], @[3]]];
[cube[0][1] addObject:4];
cube[0][0][1] += 5;
for (Array<Array<int> *> *plane in cube) { for (Array<int> *row in plane) { … } }
```

Here `plane` has what is there at that moment. What they hold in the end is a number, a string or a struct. For deeper ones put a struct with an
array in between: `levels[i].rooms[j].cells`.

## Sets

```objc
MutableSet<String *> *seen = [MutableSet set];
[seen addObject:name];
if ([seen containsObject:@"end"]) { … }
for (String *one in seen) { Log(@"%@", one); }

Set<String *> *words = [Set setWithArray:@[@"if", @"else"]];
```

`[Set setWithObject:x]` and `[Set setWithObjects:x, y, nil]` are there too.

A set can be a property of a struct, and then each struct has its own: `@property MutableSet<int> *seen;`, `[self.seen addObject:n]`. It has `addObject:`,
`addObjectsFromArray:`, `removeObject:`, `removeAllObjects`, `containsObject:`, `count` and `allObjects`, and `for (int n in self.seen)` goes through it. It can be passed where a
`Set` is taken. For the rest there is `[self.seen mutableCopy]`.

A `Set` does not change, and a `MutableSet` does: `removeObject:`, `removeAllObjects`, `addObjectsFromArray:`, `unionSet:`, `minusSet:` and `intersectSet:`. Both
have `count`, `allObjects`, `isSubsetOfSet:`, `isEqualToSet:`, `intersectsSet:` and `mutableCopy`. What is in one stays in the order in which it came, where Foundation
promises no order.

`MutableSet<int> *` is one of numbers, which can be `int`, `Int64`, `UInteger`, `UInt64`, `UInt32` or `Byte`. When something is taken out of one of these, the last one goes to its
place. There are none of structs.

## Priority queues

```objc
PriorityQueue<Visit> *open = [PriorityQueue priorityQueueWithComparator:^(Visit a, Visit b) {
    return a.cost < b.cost ? OrderedAscending : a.cost > b.cost ? OrderedDescending : OrderedSame;
}];
[open addObject:(Visit){.node = 0, .cost = 0}];
while (open.count > 0) { Visit next = [open removeFirstObject]; … }
```

What the block puts first comes out first, whatever the order in which it came. `firstObject` looks at it and leaves it there. Without anything in the queue both stop the program,
so ask `count` before. Of two that are the same to the block, either may come first.

A queue holds numbers, strings, structs or objects: `PriorityQueue<int> *`, `PriorityQueue<Job *> *`. It is an object, so a method that is passed one changes that one, and it can be
returned, and be a `strong` property of another object. The block is written where the queue is made, and has only its two arguments: what it needs beside them goes into what the queue
holds.

Adding and taking take some steps for each fourfold of what is in there. It is a heap with four children for each place.

## Dictionaries

```objc
MutableDictionary<double> *sums = [MutableDictionary<double> dictionary];
sums[name] += amount;                                // a key that is not there counts as 0
if ([sums containsKey:@"Tokyo"]) { … }
Array<UInteger> *order = [sums indexesSortedByValue];
for (UInteger i = 0; i < order.length; i++) {
    Log(@"%@: %f", [sums keyAtIndex:order[i]], [sums valueAtIndex:order[i]]);
}
```

One can be written out, too: `Dictionary<int> *ages = @{@"Ann": 31, @"Bo": 27};` does not change,
and `[@{…} mutableCopy]` is a `MutableDictionary`.

A value can be a string, too. That of a key that is not there is empty:

```objc
MutableDictionary<String *, String *> *capitals = [MutableDictionary dictionary];
capitals[@"France"] = @"Paris";
if (capitals[name].length) Log(@"%@", capitals[name]);
```

The type of the keys can be left out: `MutableDictionary<String *> *`. `[capitals indexesSortedByValue]` puts them in order by their bytes, and
needs a name of its own. What a
string took stays in use until the pool closes, also when another took its place.

Or a struct:

```objc
MutableDictionary<Group> *groups = [MutableDictionary<Group> dictionary];
groups[name].rows++;                                 // starts from a struct with zeros and empty strings
[groups[name] add:amount];                           // `- (void)add:(double)x { self.sum += x; }`
if (groups[@"Tokyo"].rows > 10) { … }                // asking adds nothing
```

A method that changes it can also return something, as in `BOOL ok = [accounts[name] withdraw:30.0];`. It is sent before the rest of the statement, so not
behind a `&&`. An array or a dictionary in the struct is changed there as well: `[groups[name].sums addObject:3];`, `groups[name].sums[0] = 4;`.

Or arrays, which puts things into groups:

```objc
MutableDictionary<String *, MutableArray<int> *> *byName = [MutableDictionary dictionary];
[byName[name] addObject:3];                          // makes an array for a key that is new
if (!byName[@"Bo"]) { byName[@"Bo"] = @[1, 2]; }
for (String *key in byName) { for (int x in byName[key]) { … } }
```

In Objective-C the second line does nothing for a new key, as `byName[name]` is `nil` there. Each key has an array of its own: `byName[a] = byName[b];`
copies what is in it. The arrays in a `MutableDictionary<String *, Array<int> *> *` do not change, and a key gets another one as a whole.
A method that takes a `Dictionary<String *, Array<int> *> *` can be passed either. `[byName[key] sort]`, and to insert or remove an element,
take a copy of the array first.

And an array can hold dictionaries:

```objc
Array<Dictionary<String *, String *> *> *people = @[@{@"name": @"Ann", @"at": @"Oslo"}, @{@"name": @"Bo"}];
for (Dictionary<String *, String *> *one in people) { Log(@"%@", one[@"name"]); }

MutableArray<MutableDictionary<String *, int> *> *rows = [MutableArray array];
[rows addObject:@{@"a": 1}];                         // a copy, which can change
rows[0][@"b"] = 2;
for (MutableDictionary<String *, int> *row in rows) { row[@"c"] = 3; }   // changes those in the array
```

Each place has a dictionary of its own, too. A name outside of a loop, `Dictionary<String *, int> *first = rows[0];`, keeps what is there at that time.

The keys can be whole numbers, too: `int`, `Int64`, `UInteger`, `UInt64`, `UInt32` or `Byte`.

```objc
MutableDictionary<int, int> *seen = [MutableDictionary dictionary];
seen[year] += 1;
for (int year in seen) { Log(@"%d: %d", year, seen[year]); }
```

Taking a key out of one of these is as fast with a million keys as with ten: the last key goes to its place, so the order changes.

Keys that are strings are copied. Without sorting, `0` to `count - 1` is the
order in which they came. There also are `indexesSortedByKey`, by bytes, and `removeAllObjects`.
`[sums removeObjectForKey:key];` takes one out, and does nothing if it is not there. Where the keys are strings,
the others keep their order, so it takes longer the more keys there are.

What a method or a computed property returns can be asked right there: `s.values[key]`, `for (String *key in s.values)`. If the method only
returns a property, nothing is copied. `Dictionary<int> *e = d;` is another name for `d`, as with an array.

`d.allKeys` and `d.allValues`, or `[d allKeys]`, are arrays of what is there at that time. So a loop can change the dictionary that
the keys are from, which `for (String *key in d)` cannot:

```objc
Array<String *> *names = d.allKeys;
for (String *key in d.allKeys) { if (d[key] == 0) { [d removeObjectForKey:key]; } }
```

`[d objectForKey:key]` and `[d setObject:value forKey:key];` are `d[key]` and `d[key] = value;`. `[d addEntriesFromDictionary:other];` puts all
of another one with the same types into `d`. Like an array that grows, a dictionary takes new keys in an
`@autoreleasepool` inside its own as well. The hash is the same
in every run, so somebody who chooses the keys can make it slow.

[`csvsum.wyv`](../examples/csvsum.wyv) is a whole program that uses one.

## Structs and methods

```objc
@interface Ball : Struct
@property float x;
@property float speed;
- (void)moveBy:(float)dt;
@end

@implementation Ball
- (void)moveBy:(float)dt { self.x += self.speed * dt; }
@end
```

A struct that has methods is an `@interface` with `Struct` after the colon, and its fields are
properties. In a method, `_x` is `self.x`. A `readonly` property is set when a struct is made, and after
that only as `_x`, so by the methods of its type; `Ball b = balls[i];` still replaces all of a struct.
`nonatomic`, `assign`, `readwrite`, `nonnull` and `nullable` may be written and change nothing, and so may `copy`, `strong` and `retain` for a
struct. For a string or an array `retain` is `strong`, which is told of below. `@property (getter=isOn, setter=turn:) BOOL on;` gives the property
the methods `[b isOn]` and `[b turn:YES]`, unless the type has its own by these names; `b.on` stays. `weak`, `atomic` and `class` are refused: nothing
becomes `nil`, nothing is locked but what is [`Shared`](#interrupts), and there are no variables outside of methods. A class may
have none at all. What only its methods should know goes into a class extension, or into the `@implementation`, in the same file:

```objc
@interface Account ()
@property (nonatomic) MutableArray<Transaction> *transactions;
@property (nonatomic, readwrite) double balance;          // `readonly` for all others
@end

@implementation Account {
    int _count;                                           // `_count` in the methods, and `self.count`
}
```

The compiler does not keep the rest of the program from using `account.transactions`. Data without methods can be written as in C:

```objc
typedef struct { float x, y; } Point;
```

Either way a struct is a value, laid out as in C. `Ball b = {0.0f, 1.0f};` has no `*` where Objective-C's objects have one, and `Ball b = balls[i];` makes
a copy. With a `*` it is the element itself: see [below](#an-element-itself-or-a-copy). Methods are called as `[b moveBy:dt]` or `[balls[i] moveBy:dt]`. There is no
inheritance and no lookup at run time. In a `+` method, `[self f]` calls another `+` method of the
same interface.

### An element itself, or a copy

```objc
Ball *b = balls[i];                                       // the element itself
b.speed = 5;                                              // balls[i].speed is 5
[b moveBy:dt];

Ball c = balls[i];                                        // a copy
c.speed = 7;                                              // balls[i] stays as it is

for (Ball *b in balls) { b.x += b.speed * dt; }           // changes the elements
for (Ball c in balls)  { c.x += c.speed * dt; }           // changes copies, and so nothing in `balls`
```

`b` is `balls[i]` with `i` as it was there, and is as fast as that written out. If there is no such element, the program stops at that line.

`balls` is a variable or a parameter. What `b` has is used as that of `balls[i]`: `b.name.length`, `b.marks[0]`, `for (int x in b.marks)`. While `b` is in use, up to the last statement that names it, nothing may happen that could move the element, replace it or
take it away. In a loop over the places of an array that goes for all of the loop. Anything else is refused, also where it may be harmless:

| Refused while `b` is in use | Instead |
|---|---|
| `[balls addObject:x]`, `removeLastObject`, sorting, `balls[0] = x`, and another array for `balls` | do it after the last use of `b`, and then ask anew: `Ball *again = balls[i];` |
| the array given to a method or a block, or under another name | the same, or write `balls[i].speed` |
| any call, if `balls` is a parameter, came from a method or has another name: somebody else may have the same array. Not meant are `MAX`, `sqrt` and the like, what strings and the arrays in `b` can do by themselves, `Log`, and a method of the struct that only works with its own properties, as `moveBy:` does | `balls[i].speed` in place of `b.speed`, or a copy, `Ball c = balls[i];` |
| `b` as a whole: as an argument, returned, `b == nil`, `Ball c = b;` | `balls[i]` |
| `b = balls[j];` | another variable |
| `b` in a block | `balls[i]`, where the block may have the array |

Not there yet:

- The elements of an array in a property, `Ball *b = world.balls[i];` and `for (Ball *b in world.balls)`. `world.balls[i].speed = 5;` and `[world.balls[i] moveBy:dt];` do change them.
- `[balls addObject:b]`. Write `[balls addObject:balls[i]]`, which adds a copy.
- `Ball *b = [[Ball alloc] init];`. It is `Ball b = [[Ball alloc] init];`, a value of its own.
- `Ball *b = balls.lastObject;`. Write `balls[balls.count - 1]`.

A category gives a type more methods, in this file or another one:

```objc
@interface String (Words)
- (UInteger)words;
@end

@implementation String (Words)
- (UInteger)words { … for (Byte c in self) { … } … }
@end
```

Any struct can have them, also one from a `typedef`, and of the language's own types `String`. A
category adds no properties, and no method that is there already.

`@layout(columns)` before the `@interface` or `typedef` turns an array of structs into one array per field,
in memory and for C. Nothing else in the source changes. In columns, `balls.x` can be passed
as a `float *`, and a kernel can work on the `float` fields. The default is `@layout(rows)`.

A struct can be passed by value, `(Ball)b`: a copy, which the function cannot change. From C, that
is one argument for each field.

```objc
+ (Ball)fastest:(const Ball *)balls count:(UInteger)n;      // returns a struct

Ball best = [World fastest:balls count:n];
float energy = [[World fastest:balls count:n] energy];       // a method of what it returns
int hits = [World fastest:balls count:n].hits;               // or one field
balls[0] = (Ball){1.0f, 2.0f, 0};                            // made in place
```

A returned struct travels in registers as far as there are enough. C cannot call such a function.

A struct is made as an object is in Objective-C, too. `alloc` gives one whose fields are all 0 or empty, and `init…` fills it:

```objc
- (instancetype)initWithX:(float)x
{
    self = [super init];
    if (self) { _x = x; }
    return self;
}

Ball b = [[Ball alloc] initWithX:3.0f];
```

It is a value all the same, so there is no `*`, and `self` is always there: `if (self)` is always taken, and an `init` cannot
return `nil`. `[Ball new]` is `[[Ball alloc] init]`. Nothing is allocated by it.

A struct can be inside another. In memory it lies there as in C:

```objc
typedef struct { Ball ball; int score; } Player;

Player p = {{1.0f, 2.0f, 0}, 10};
Player q = {.score = 10};                       // and zero for all the rest
[p.ball moveBy:0.1f];
players[i].ball.x += 1.0f;
players[i].ball = p.ball;
```

What lies inside other structs is not an array of its own, so `players.ball` cannot be passed as one.

A `typedef struct` can have arrays of numbers with a fixed length. Their elements lie in the struct, as in C, so a copy of it copies them:

```objc
typedef struct { int xs[4]; int k; } Four;

Four f = {{1, 2, 3, 4}, 5};
Four g = f;                                     // with elements of its own
g.xs[i] += f.xs[0];
fours[j].xs[i] = 7;
```

The program stops if there is no element `i`. The length is a number, or a constant of the same file that is one, and at most 16: an element whose
place is only known at run time is looked for among all of them, so `f.xs[2]` costs nothing and `f.xs[i]` more the longer the array is. For more, and for a
property, as Objective-C has none that is a C array, there is `MutableArray<int> *`. `for (int x in f.xs)`, two lengths, and passing `f.xs` as an array are
not there yet.

A field can be a string:

```objc
@interface Player : Struct
@property String *name;
@property int score;
@end

[players addObject:(Player){[line substringFrom:0 length:comma], 3}];
players[0].name = @"Ann";
[players sortUsingComparator:^(Player a, Player b) { return [a.name compare:b.name]; }];
```

The characters are copied when a string is put into a struct, so it does not matter what becomes of
where they came from. As with `copy` in Objective-C, each struct has a string of its own, and a new one goes where the old one
was if there is room: a loop can replace it for as long as it likes. `String *s = player.name;` copies nothing, unless `player.name` may
change while `s` is there: `s` stays what it was. For a string that is set once and copied with its struct again and again, there is `strong`:

```objc
@property (strong) String *title;              // a copy of the struct has the same string
```

Copies of the struct are then as cheap as if there were no string, but one that was replaced stays in memory until the pool closes. What a
program does is the same either way. The characters are in the `@autoreleasepool` that the struct or the array was made in. A struct from
outside of a pool can be given a string there; it stays as long as the struct.

The field takes 8 bytes, whatever the length. A string there can have up to 128 MB, and all in one pool together 8 GB; with `strong`
it is 256 MB and 64 GB. Past that the program stops. A function that takes such structs also takes their characters, so it is best called
from Wyve only.

Or an array of numbers or structs, which does not change:

```objc
@interface Player : Struct
@property Array<int> *scores;                  // empty at first
@end

player.scores = @[3, 4];                       // copies them; also a MutableArray, or what a method returns
Player other = player;
other.scores = @[5];                           // player.scores is still 3 and 4
for (int s in player.scores) { sum += s; }     // as fast as over any other array
Array<int> *scores = player.scores;            // no copy
```

To change it is to give it a new one: `player.scores[0] = 1` is an error. As with `copy` in Objective-C, each struct has an array of its
own, and a new one goes where the old one was if there is room. `strong` is for it what it is for a string. `copy` can be written too, and is
what a property is without either.

A `MutableArray` can be a property as well, and is changed where it is:

```objc
@property MutableArray<int> *items;            // empty at first

[player.items addObject:3];
player.items[0] = 5;
Player other = player;                         // copies the items
[other.items addObject:4];                     // player.items has one
MutableArray<int> *items = player.items;       // the same array by another name
Array<int> *before = player.items;             // and this stays as it is now
```

As a struct is a value, each has an array of its own: a copy of the struct copies it, but where neither of the two changes while both are
there, as in `for (Player p in players)`. It has all of the methods above, and can be passed to a method that takes a
`MutableArray`. `[player.items sort]`, also with a comparator, sorts a copy and puts that back.

An array that is given to the property goes where the old one was, if there is room. So a loop can replace it for as long as it
likes, and needs no more memory than for the longest one. What a method is passed stays what it was: in `[player take:player.items]`
it is a copy if `take:` changes `player`.

So can a dictionary, of numbers, strings, or structs:

```objc
@property MutableDictionary<int> *wins;        // empty at first
@property Dictionary<String *> *colours;       // only gets another as a whole
@property MutableDictionary<int, String *> *byNumber;

player.wins[@"Ann"] += 1;
players[i].wins[@"Bob"] = 3;
for (String *who in player.wins) { … }
player.colours = @{@"Ann": @"red"};
Player other = player;                         // has a dictionary of its own
```

It has what every dictionary has but the sorted indexes. A method that takes a `Dictionary` gets it as it is, `[Words total:player.wins]`, and nothing
is copied. For one that takes a `MutableDictionary`, or for another name, take a copy: `[player.wins mutableCopy]`. `player.wins = d;` copies
what is in `d`. Strings that were replaced do not pile up: their room is used again.

An array that is a property is an argument for an `Array` as it is, `[Bank total:self.accounts]`, also one of structs, whatever these have in them. Nothing is
copied. Where a method takes a `MutableArray` it is changed where it is, `[Bank add:5 to:self.accounts[i].entries]`, and nothing is copied either, unless the
method sorts it or uses it in a block.

An array of strings can be a property in the same way:

```objc
@property MutableArray<String *> *names;       // or Array<String *> *

[player.names addObject:@"Ann"];
player.names[0] = @"Bob";
player.names = @[@"a", @"b"];
for (String *s in player.names) { … }
[Words longest:player.names];                  // is passed a copy
```

`[player.names sort]` and `sortUsingComparator:` put it in order.

The elements can have strings, arrays and dictionaries themselves, as deep as you like. Each struct still has its own:

```objc
@property MutableArray<Player> *players;       // each with a name and an array of items

[team.players addObject:player];               // copies `player`, with what is in it
team.players[0].name = @"Ann";
[team.players[0].items addObject:3];
for (int item in team.players[0].items) { … }   // as they are when the loop begins
Team other = team;                             // has players of its own
```

A struct cannot have an array of its own kind.

An array of arrays can be a property as well, two or three deep:

```objc
@property MutableArray<MutableArray<int> *> *rows;

[grid.rows addObject:@[1, 2, 3]];              // copies the row
grid.rows[0][1] = 5;
[grid.rows[0] addObject:4];
for (Array<int> *row in grid.rows) { … }
grid.rows = @[@[1], @[2, 3]];
```

All rows at once have no other name and are no argument: pass a row, `[Words sum:grid.rows[0]]`, or the struct. In an array of such structs they are
`grids[i].rows[j][k]`.

There may be as many arrays on the way as there are, each with its subscript, and dictionaries with their keys. What is at the end is read, changed and
gone through where it is, and nothing on the way is copied:

```objc
int a = levels[0].rooms[1].doors[2];
levels[0].rooms[1].doors[2] += 5;
[levels[0].rooms[i].doors addObject:7];
[byName[@"cellar"].rooms[0].doors removeObjectAtIndex:0];
for (int door in levels[0].rooms.lastObject.doors) { … }
```

`MutableArray<int> *doors = levels[0].rooms[i].doors;` is another name for the one that is there, with `i` as it is now. While it has that name nothing on
the way may be replaced or taken out; that is an error when compiling.

## Devices

An interface on `Device` lives at an address, and its properties are the registers there:

```objc
@interface UART : Device
@property UInt32 data;
@offset(0x18)
@property (readonly) UInt32 flags;
- (void)put:(Byte)letter;
@end

@implementation UART
- (void)put:(Byte)letter
{
    while ((self.flags & 0x20) != 0) { }
    self.data = letter;
}
@end

UART *uart = [UART at:0x09000000];
[uart put:65];
```

In Objective-C to use a property is to send a message. Here that message goes to the device: each use of a register is
one access of it, which is never left out, never done twice, and stays in its order among the others. There is no
pointer and no `volatile` to write.

- A register is a `Byte`, a `UInt32` or a `UInt64`. They follow each other as in a struct of C; `@offset` says how many bytes
  from the start the next one is. Two in the same place are refused, and so is one that is not at a multiple of its size.
- A `UInt32` is read as a `UInteger`. A value that is too large for the register stops the program.
- A `readonly` register is one that the device takes no value for, so no method can write it either.
- `at:` is the only way to a device, and **nothing can check the address**. Of a package, `wyvec add` says if it
  can reach any address.
- A device cannot be in a struct, an array or a block yet.

### Interrupts

A device calls a method when something happens, as a delegate is called in Objective-C:

```objc
@interface Ticks : Shared
@property (atomic) UInteger count;
@end

@interface Clock : Device
@property (readonly) UInt32 now;
@property UInt32 alarm;
@offset(0x1C)
@property UInt32 clear;
@interrupt(34, at: 0x09010000)
- (void)clockDidFire;
@end

@implementation Clock
- (void)clockDidFire
{
    self.clear = 1;
    self.alarm = self.now + 1;
    Ticks *ticks = [Ticks shared];
    ticks.count += 1;
}
@end
```

`@interrupt(34, at: 0x09010000)` says what is so in the machine: the clock at this address sends interrupt 34. That clock is
`self`. The method takes and returns nothing, so what the interrupted code was working on is out of its reach.

What the two tell each other goes through a `Shared`. There is one of each for the whole program, `[Ticks shared]`, it starts out as
zeros, and its properties are `atomic`: a `Byte`, a `UInt32` or a `UInt64`. `+=`, `-=`, `++` and `--` are one step here, which
they are not in Objective-C. What reads a property and then writes it, as in `ticks.count = ticks.count * 2`, is refused. Two
statements are two steps: an interrupt can come between them.

Where several values only make sense together, they are `nonatomic`, and `@synchronized` keeps interrupts waiting:

```objc
@interface Ball : Shared
@property (nonatomic) UInteger x;
@property (nonatomic) UInteger y;
@end

@synchronized (ball) {
    x = ball.x;
    y = ball.y;
}
```

In Objective-C `nonatomic` is a promise to be careful. Here a `nonatomic` property of a `Shared` is refused anywhere but inside of
`@synchronized` on it, and in the method that an interrupt calls, as no other one comes until that is done. This is also why nothing
else can call such a method. The braces cannot be left by `return`, or by a `break` of a loop around them. With `--bare` this is for one
processor: interrupts wait, other processors would not.

`[Processor waitForInterrupt]` sleeps until there was one. It can return earlier, so it belongs in a loop that asks for what it
waits for: `while (ticks.count < 3) { [Processor waitForInterrupt]; }`.

In a program with a system the same `Shared` is for threads: a step is one step for all of them, in one order that all see alike, and
`@synchronized` has the other threads wait. There is one lock for everything that is `Shared`, so two threads can never wait for each
other for ever. The threads are those of a [parallel loop](#parallel-loops), or of a program in C that calls a library made of this.

`@interrupt` and `Processor` are only for programs that are built with `--bare`. An interrupt that no method waits for stops
the program.

### Without a system

`wyvec build f.wyv --bare -o f.ll` makes the IR of a program that runs without an operating system, and refuses what would
need one. [`examples/bare`](../examples/bare/README.md) starts one in QEMU. Nothing stops it where its stack is full: with a system, a
page that may not be touched lies behind a stack, and a large frame is taken page by page so that none begins behind that one.

Such a program cannot run out of memory, as it takes none: strings, arrays, dictionaries and objects that are made as it runs are
refused. With `--bare --heap` they are allowed, and come from between two names that the linker script gives:

```ld
wyve_heap_start = .;
. += 0x100000;
wyve_heap_end = .;
```

- When it is used up, the program stops. What an `@autoreleasepool` has made is there again after it.
- **What an interrupt calls cannot take memory**, by itself or by way of another method: the program may be in the middle of taking some.
  `wyvec` says which method does. What an interrupt has to tell goes through a `Shared`.
- **A method that may be stopped anywhere says `@interruptible`**, such as the work of a task that an operating system takes the processor
  away from. It cannot take memory either, by whatever way: it could be stopped in the middle of that, and then others take some.
  `wyvec` cannot see by itself who is stopped, as that is done in assembly. See [`examples/os`](../examples/os/README.md).

  ```objc
  @interface Workers
  @interruptible
  + (void)run:(UInt32)number;
  @end
  ```
- An object with all of its properties has at most 4008 bytes. The objects of a kind that are gone leave their room to others of the
  same size.
- It is for one processor.
- What a [`CLibrary`](#functions-of-c) names with `@symbol` is there for the linker to find: assembly, or C that goes with the program.
- On a Cortex-M it takes little at a time, so that 16 KB are enough for a small program.

For a RISC-V of 64 bits, in the mode of a kernel, there is `--target riscv64gc-unknown-none-elf`, with or without `--heap`: see
[`examples/riscv`](../examples/riscv/README.md).

For a Cortex-M there is `--target`, with or without `--heap`: `thumbv7em-none-eabihf` for a Cortex-M4 or M7 with a unit for floats,
`thumbv7m-none-eabi` for a Cortex-M3, and `thumbv6m-none-eabi` for a Cortex-M0. See
[`examples/cortex-m`](../examples/cortex-m/README.md). An address has 32 bits there, and so have [`Integer` and `UInteger`](#types).
`wyvec check f.wyv --target thumbv7em-none-eabihf` asks for the same on any machine. A step with a `UInt64` of a `Shared`
keeps interrupts waiting for that moment, as the processor has none of 64 bits; one with a `UInteger` or a `UInt32` does not, but on a Cortex-M0, which has no such step at all.

### WebAssembly

`wyvec build f.wyv --target wasm32-wasip1 -o f.ll` makes the IR of a program for WebAssembly with WASI, the same on every machine.
[`llvm-irlink`](https://github.com/wyve-lang/llvm-irlink) makes the program of it, with tools that come with Rust:

```console
$ wyvec build hello.wyv --target wasm32-wasip1 -o hello.ll
$ llvm-irlink hello.ll --target wasm32-wasip1 -o hello.wasm
$ wasmtime hello.wasm
```

`-Oz` makes it smaller where that costs time, as with clang: `wyvec build hello.wyv --target wasm32-wasip1 -Oz -o hello.ll`. So far that is how an
array is put in order by a block or a method: 8 to 45 KB less in a program that does, and up to five times the time for numbers and structs.

A large array gives its memory back after its last use there, before its pool closes.
An address has 32 bits there, and so have [`Integer` and `UInteger`](#types). One that asks for more memory than there can be is
stopped. No page guards the end of the stack there, and no frame is taken page by page. Files and folders are those that the program is given: `wasmtime --dir=. hello.wasm`. Threads and tasks that
wait are not there yet, and `wyvec` refuses a program that needs them.
An array of `UInteger` takes 4 bytes for each. For a [function of C](#functions-of-c) a `UInteger` is a `size_t` there too, but an array of them that is given to
one has 64 bits for each: where C takes a `size_t *`, an array of `UInt32` is needed. A `long` of C has 32 bits there, and is an `Integer`.

## Functions of C

An interface on `CLibrary` is a set of functions that C has, and the only way to call one:

```objc
@interface POSIX : CLibrary
@symbol("getpid")
+ (int)processID;

@symbol("write")
@bounds(bytes: count)
+ (Integer)file:(int)file write:(const Byte *)bytes count:(UInteger)count;
@end

[POSIX file:1 write:bytes count:n];
```

- `@symbol` is the name in C. The parameters stand in C's order, with labels of your own.
- There is no `@implementation`: what the function does is up to C.
- It takes and returns numbers, `BOOL` and strings, and takes arrays of numbers and [structs](#structs-that-c-gets). For every array `@bounds` says how long it has to be,
  and it is not called with less.
  That may be an `int` or a `UInt32` here, as in `@bounds(buf: len)` of `- (int)gzread:(Byte *)buf len:(UInt32)len`: one below 0 is more than any array has, and a `UInteger` can be given for it, which has to fit.
- An `int` is C's `int`, an `Int64` its `int64_t`, a `UInteger` its `size_t`, an `Integer` its `ssize_t`, a `Byte`
  its `uint8_t`. A `long` of C has 64 bits on macOS and Linux.

**Nothing can check what C does**, nor that the declaration is what C has: a wrong type, or an array that C writes beyond its
`@bounds`, is not found. A function with `...`, such as `printf`, cannot be declared, and no error says so. Of a package,
`wyvec add` says which functions of C it can call.

A `String *` goes to C as a copy that ends in a 0, which is gone after the call; with a 0 inside, the program stops, as C would
only see a part. What C returns as a `String *` is copied right away, since C may change it with the next call, and is empty where
C returns `NULL`. Where C takes a pointer that you leave out, declare a `UInteger` and give 0.

`@link("sqlite3")` above a function links the library that has it, as `-lsqlite3`; once in a program is enough.

### Structs that C gets

A struct lies in memory as in C. So C can have the place of one, which it reads or writes, as `&p`, and an array of them:

```objc
typedef struct { Int64 seconds; Int64 rest; } Spec;              // `struct timespec`

@interface Clock : CLibrary
@symbol("clock_gettime")
+ (int)of:(int)which into:(Spec *)now;                           // without `@bounds` it is one

@symbol("body_move_all")
@bounds(bodies: n)
+ (void)move:(Body *)bodies count:(UInteger)n by:(float)dt;      // and with it an array
@end

Spec now;
if ([Clock of:0 into:&now] == 0) { Log(@"%lld", now.seconds); }
```

- The fields are numbers, arrays of them with a fixed length, and structs of those. They stand in the order that C has, with its types; the names are your own.
- `&` is for a variable of this method that is declared with its type, and only where a function of C is called. With `const Spec *` C only reads it.
- The place is good for the call, and no longer: **a function that keeps it, to write there later, cannot be used like this**, and nobody here can find that out.
- A struct itself, as in `Point middle(Point a, Point b)`, cannot be passed to C or come from there yet.

### Blocks that C calls

Where C takes a function, such as `int list_each(list *l, int (*visit)(void *user, int value), void *user)`, a block can be passed:

```objc
@symbol("list_each")
@context(visit)
- (int)each:(NS_NOESCAPE int (^)(int value))visit;

[list each:^int(int value) { [found addObject:value]; return 0; }];
```

- `NS_NOESCAPE` says, as in Objective-C, that the block is called before the function returns, and not later. **That is for you to know: nobody here can check it**, and a function that
  keeps the block would find what it uses gone. Without the word the declaration is refused.
- `@context(visit)` is the `void *` that C hands on: it stands right behind the function, and comes first in what that gets. Neither is written in Wyve. Without one, the block can use
  nothing from outside.
- The block gets and returns numbers and `BOOL`, and gets strings; `NULL` is an empty one. One block for each function of C, called on the thread that called it.
- All else is as with any [block](#blocks). If a check fails in it, the program stops, and C does not go on.

### Called from C++ and Rust

`wyvec lib` makes a library of a file, and `wyvec header` says how to call it: as C does with `-o mix.h`, and as C++ and Rust like it with `-o mix.hpp` and `-o mix.rs`.

```objc
@interface Mix
@bounds(input: n, output: n)
+ (void)gain:(const float *)input by:(float)g to:(float *)output count:(UInteger)n;
+ (String *)join:(String *)a with:(String *)b;
@end
```

```c++
#include "mix.hpp"                                       // C++20
Mix::gain_by_to(input, 2.0f, output);                    // from a vector, an array or a `std::span`
std::string s = Mix::join_with("a", "b");
```

```rust
mod mix;                                                 // Rust 1.82 or later, with the library linked
use mix::Mix;
Mix::gain_by_to(&input, 2.0, &mut output);               // `&[f32]` and `&mut [f32]`: no `unsafe`
let s: String = Mix::join_with("a", "b");
```

- The name is made of the labels. What is only a length is left out, as the array knows it, and so is its label.
- What `@bounds` and `@limit` ask for is checked before the call. Where it is not so, C++ gets a `std::invalid_argument`, and Rust panics. Two arrays of one length have to be just as long.
- Strings and arrays that come back are copies. A `String *` that is no UTF-8 makes Rust panic.
- A pointer without `@bounds` cannot be checked, so there is only the function for C, and the file says so at its end. The same goes for an `Array<String *> *` and for `-` methods of a struct.
- If a check fails inside of Wyve, the whole program stops, which neither can catch.
- The library is linked as any other: `rustc use.rs -C link-arg=mix.o`. On Linux on Arm that needs `-C link-arg=-lgcc` after it.

### From a header

`wyvec bind` writes these interfaces from a header of C, with the types that clang finds in it. It writes over no file that it has not made:

```console
$ wyvec bind /usr/include/sqlite3.h --link sqlite3 --null sqlite3_prepare_v2,sqlite3_exec --text sqlite3_column_text -o SQLite.wyv
```

A struct that only C knows the inside of becomes a [`CObject`](#objects-of-c) with the functions that take it first, and `#define`s of whole numbers and `enum`s become constants. At the end stands
what was left out, and why: structs that are passed themselves or have more in them than numbers, blocks and functions, `...`, `char` and `short`, and all that a header does not tell.

- How long an array is, C does not say. Where a `size_t`, an `unsigned` or an `int` beside it is called `n`, `count`, `len` or the like, that is taken, and `guessed` stands above it. **Look at those lines**: a wrong one is found by nobody.
- Nor whether a `Point *` is one or several. It is one where nothing beside it looks like a count, and `guessed` stands above that, too.
- Nor does it say whether an object that is given has to be closed. It is taken so where the function is called `open`, `new`, `create` or the like, and left out elsewhere, as it would be closed twice.
- Nor whether C keeps a string or an array after the call, where it is gone. Most functions make a copy, and `curl_easy_setopt` does for all but `CURLOPT_POSTFIELDS`: look it up.
- An object is closed by the function that is called `free`, `close` or the like. If there is none, it is one called `cleanup`, if the header also makes such objects.
- `--link a,b` is for two libraries, in the order that the linker needs.
- `--null f` is for a function that takes `NULL` for what has no type here. Those parameters are a `UInteger` with a name that ends in `OrNull`, and 0 is the only thing to give.
- Where C takes a function that frees what it gets, as `sqlite3_bind_text` does, **0 makes C keep where that is**, and it is gone after the call. Such a parameter is a `UInteger` with the names of the header for it, as
  `SQLITE_TRANSIENT`, and without such a name the function is left out.
- `--text f` is for one that gives a text as `const unsigned char *`.
- `--during f` is for one that is passed a function, and calls it only before it returns: it gets a [block](#blocks-that-c-calls). C does not say that, so look it up.
- `--lend XML_Parse=XML_SetUserData,XML_SetElementHandler` is for functions that C is told of first, and calls later: see [below](#functions-that-c-keeps).
- `--handle` and `--vary` are for a `void *` that C gives, and for functions with `...`: see [below](#handles-and-functions-with-).
- What stands after `--` goes to clang: `-- -I include -DSOME`.

### Functions that C keeps

Many libraries are told of a function, keep it, and call it from another one: `XML_Parse` of expat calls what `XML_SetElementHandler` was given. A block that C keeps would be gone by then, so it is lent for **one call**:

```console
$ wyvec bind expat.h --link expat --lend XML_Parse=XML_SetUserData,XML_SetElementHandler,XML_SetCharacterDataHandler -o Expat.wyv
$ clang -O2 -c Expat.c                                           # made as well: link it with the library
```

```objc
int ok = [XmlParserStructParse parse:parser s:text isFinal:1
    start:^(String *name, int attsCount) { depth.now += 1; if (attsCount > 0) { Log(@"%@", [XmlParserStructParse item:0]); } }
    end:^(String *name) { depth.now -= 1; }
    characterData:^(String *s) { [parts addObject:s]; }];
```

- `Expat.c` tells C of all of them right before `XML_Parse`, and takes them back right after it. **A library that calls them at another time, or on another thread, is not for this**, and nobody here can see that.
- Before the `=` stands the function that calls them, and after it those that tell C. One of these has to take the `void *` that C hands on.
- Blocks get numbers and strings. A text with its length behind it, `const char *s, int len`, is one string, and a `const char **` is a list that ends with `NULL`: the block gets how many there are, and `item:` gives each, as long as the block runs.
- The blocks can change what is in an object, such as `depth.now`, and no variable outside, as all [blocks](#blocks) do.
- Each string is a copy, which costs something where there are millions.

### Structs that C works on

A struct with pointers in it, such as the `z_stream` of zlib, cannot lie here. `--hold` leaves it in C, and makes a `CObject` of it:

```console
$ wyvec bind zlib.h --link z --hold Deflater=z_stream,deflateEnd,deflate -o Zip.wyv      # and Zip.c, to be compiled and linked
```

```objc
Deflater *z = [Deflater make];
[z deflateInit:6 version:[Zlib zlibVersion] streamSize:[Deflater size]];
int rc = [z deflate:Z_FINISH nextIn:input count:input.count nextOut:output count:output.count];
UInteger made = output.count - (UInteger)[z availOut];
```

- Said are its name here, the struct, the function that ends it, which is called when it is closed, and the functions that get its arrays. All others whose name begins as that of the one that ends it are there, too.
- It is all 0 at first. The function that ends it is also called where none has begun it: **look up whether it bears that**, as those of zlib and bzlib do.
- A pointer with a number behind it, `next_in` and `avail_in`, is an array that is lent for one call. Afterwards the struct has no place of it, and `availIn` says how much was left. What belongs together, and that C only reads what has `in` in its
  name, is `guessed`.
- Its numbers and strings can be read. What else it has stays 0: functions that allocate for it, for instance.

### Handles, and functions with `...`

Some libraries give a `void *` and nothing else, and have one function with `...` for all there is to set. Nothing in the header says what closes the one, or what goes into the other, so you say it:

```console
$ wyvec bind curl.h --link made,curl --handle CURL=curl_easy_init,curl_easy_cleanup \
    --vary curl_easy_setopt=long,text,bytes --vary curl_easy_getinfo=getLong,getText -o Curl.wyv
$ clang -O2 -I /usr/include/curl -c Curl.c && ar rcs libmade.a Curl.o
```

```objc
CURL *c = [CURL make];
[c setopt:CURLOPT_URL text:@"https://example.com/"];
[c setopt:CURLOPT_TIMEOUT_MS long:5000];
[c setopt:CURLOPT_WRITEFUNCTION bytesWith:CURLOPT_WRITEDATA];
if ([c perform] == 0) {
    MutableArray<Byte> *body = [MutableArray arrayWithLength:[c countOfBytes:CURLOPT_WRITEFUNCTION]];
    [c copyBytes:CURLOPT_WRITEFUNCTION to:body count:body.count];
    Log(@"%ld, %lu bytes", [c getinfoLong:CURLINFO_RESPONSE_CODE], body.count);
}
```

- `--handle` has the name of the type in the header, what makes one, and what closes it. All functions that take one first are there, also those of other headers in the same folder.
- `--vary` has the types that a function with `...` is there for: `long`, `double`, `text` and `bytes`, and where C writes to what it gets, `getLong`, `getDouble` and `getText`. It takes a handle and one number before the `...`.
- **Nobody here can see which type goes with which number.** A `text` for a number that wants something else is as wrong as in C, and can do anything. Look it up.
- A `text` is copied, and the copy stays until the next one for that number, or until the handle is closed. So it does no harm that `CURLOPT_POSTFIELDS` makes no copy.
- `bytes` is for a function such as `fwrite`, `size_t (*)(char *, size_t, size_t, void *)`, which C calls with what it has. They are gathered, and `clearBytes:` begins again.
- What gives a number other than 0 is taken to have gone wrong: `getLong` and the others then stop the program.
- Left out is what takes a second handle, as C may keep that one, and what gives one.

### From a header of C++

`wyvec bind` takes one that ends in `.hpp`, `.hh` or `.hxx`, or any with `--cpp`. It makes two files: the interfaces, and functions in C++ that Wyve can call, which call the library:

```console
$ wyvec bind sound.hpp --link sound,c++ -o Sound.wyv -- -I include
$ clang++ -std=c++20 -O2 -I include -c Sound.cpp                # on Linux it is `--link sound,stdc++`
```

```objc
Gain *gain = [Gain withGain:2.0f];                              // `sound::Gain(float gain)`
if (!gain) { Log(@"%@", [Sound error]); return; }               // what it threw
[gain apply:xs count:xs.count];                                 // `void apply(std::span<float> xs) const`
```

- A class is a [`CObject`](#objects-of-c), which is closed where the scope of its variable ends. A constructor is `+ with…:`, or `+ make` without parameters, and a field that all may see is `n` and `setN:`. The
  functions of the namespace are in an interface by its name, and an `enum` is constants: `WaveSaw`.
- Passed are numbers, `enum`s, strings, classes of the header, `std::vector` and `std::span` of numbers, and `std::vector` of strings and of classes, which is an object with `count`, `at:` and `add:`. A class that comes
  back is a copy, or what a `std::unique_ptr` had. Parameters with defaults can be left out, all of them together.
- **An exception** in a function that gives an object makes that `nil`, and `[Sound error]` says why; with no exception that is empty. In any other function the program stops with the reason, as a 0 would say
  nothing. It stops as well where a number does not fit what C++ has for it, and where a string from C++ has a 0 in it.
- A class that has pointers, views or references, and no `~` of its own, may look at what it was made from. It gets copies of that, which stay as long as it does. A function that gives such an object is left out, as what
  it looks at may be closed before: `--owned Look` says of a class that this cannot be.
- Left out, with the reason at the end of the file: templates, operators, functions that are passed, what is deprecated, and what clang refuses in the functions in between, such as a copy of a class that has none.
- A string or an array is there only during the call. Where a class has pointers or views, or hides what it has behind a `std::unique_ptr`, and may keep one, `look it up` stands above the line: **if it does keep it and makes no copy, do not call it**.
  Nothing stands above a function of no class, a `static` one or a `const` one, though these can keep it as well, in a global for instance.
- **Nobody can check what C++ does** with a reference after the call, nor whether two names of one object are used on two threads.

### From a file of Rust

`wyvec bind` takes one that ends in `.rs`, and makes two files as for C++: the interfaces, and a module of the same crate with the functions in between.

```rust
// src/api.rs: what Wyve gets of this crate
pub struct Gain { by: f32 }
impl Gain {
    pub fn new(by: f32) -> Result<Self, String> { if by < 0.0 { Err("below 0".into()) } else { Ok(Gain { by }) } }
    pub fn apply(&self, xs: &mut [f32]) { for x in xs { *x *= self.by } }
}
```

```console
$ wyvec bind src/api.rs --link sound -o src/sound.wyv           # and src/sound.rs: say `mod sound;` in lib.rs
$ cargo build --release                                         # with `crate-type = ["staticlib"]`
$ LIBRARY_PATH=target/release wyvec exe main.wyv -o main
```

```objc
Gain *gain = [Gain withBy:2.0f];
if (!gain) { Log(@"%@", [Sound error]); return; }               // "below 0"
[gain apply:xs count:xs.count];
```

- Taken is what that one file shows to all: `pub fn`, and `pub struct` with its `pub fn`s and fields. What is passed has to be declared in it. Of the other files that it names, `mod display;`, only the traits are read. `new` is `+ with…:`, or `+ make` without parameters.
- Passed are numbers, `bool`, `&str` and `String`, slices and `Vec`s of numbers, structs of the file by `&`, `&mut`, and by value if they are `Clone`, `Vec`s of `String` and of structs that are `Clone`, and an `enum` whose members hold
  nothing.
- `Option` and `Result` of a struct or a `Vec` give `nil` for `None` and `Err`, and then `[Sound error]` says why, or is empty. Of a number or a string there is an object with a `value`: `IntValue *n = [Sound parse:text]; if (n) { … [n value] … }`.
  `Result<(), E>` is a `BOOL`. An `E` that is no `Display` is said as `Debug` has it.
- A function that is passed an `Option` is there twice: `[url setQuery:@"q=1"]` is `Some`, and `[url setQueryToNone]` is `None`. If it has other parameters, the one without the `Option` is `None`, as in
  `[text find:@"a"]` beside `[text find:@"a" from:3]`. Of more than one, all are there or none.
- Three traits have the names of Foundation: `Display` is `description`, `PartialEq` is `isEqual:`, and `Ord` is `compare:`, which gives a `ComparisonResult`, as every function does that gives an `Ordering` of `std::cmp`.
- **A panic** is as an `Err` where there can be one, and stops the program elsewhere. So does a number that does not fit, and a string with a 0 in it or that is no UTF-8.
- What is `&mut` in Rust must not be anywhere else. The same array or object given twice, to a function that writes to one of them, stops the program.
- A struct with a lifetime, as `Match<'h>`, **looks into something else**. Strings and arrays that it may look into are copied for it, and go when it is closed. An object that it may look into stays until then, too, and stops the
  program if it is changed meanwhile. The functions in between say so in lifetimes, which `rustc` checks. An `Iterator` has `next`, which is `nil` at the end.
- A parameter of any type with a trait of the file, `<R: Replacer>`, is a string if the file has that trait for `&str`.
- **Who owns a string:** each side its own. Rust sees that of Wyve only during the call, or gets a copy, and Wyve copies what comes back at once. So what has to stay for ever, `&'static str`, is left out.
- **Nothing unwinds into Wyve:** each function in between catches a panic itself. With `panic = "abort"` in `Cargo.toml` every panic ends the program.
- **`unsafe`** is only in the functions in between, which take the pointers of Wyve. What is `unsafe` in the file itself is left out, as nobody here could say that it is used as it asks.
- Left out, with the reason at the end of the file: what has parameters of its own (`<T>`), closures, tuples, `async`, and what would keep something that may be gone. The module of the file is taken from its path below `src`; `--in crate::api` says another one.
- A published crate goes the same way, with the name of the crate: `wyvec bind regex/src/regex/string.rs --link rx --in regex -o Rx.wyv`, in a crate of your own that depends on it.

### Objects of C

What only C knows the inside of, as `sqlite3 *`, is an interface on `CObject`:

```objc
@interface Database : CObject
@symbol("sqlite3_close")
- (void)dealloc;
@symbol("sqlite3_errmsg")
- (String *)message;
@end

@interface SQLite : CLibrary
@link("sqlite3")
@symbol("sqlite3_open")
+ (int)open:(String *)path into:(Database **)database;
@end

Database *db;
if ([SQLite open:@"notes.db" into:&db] != 0) { Log(@"%@", [db message]); return 1; }
```

- `dealloc` says how one is closed, and is needed. An `Object` cannot have one, as it would never be called: give it a method as `- (void)close;`, and call that. It is called by itself where the scope of the variable ends, on every way out:
  `return`, `break` and `continue` too. The last one opened is closed first. A program that is stopped by a check closes nothing.
- C gives one through a `Database **`, which takes `&db`, or by returning a `Database *`. A variable that is filled again closes
  what it had.
- A method with `-` gets the object as C's first parameter. `[db message]` where C gave nothing stops the program;
  `if (db)` and `if (!db)` ask.
- It can be handed on to a method, as `(Database *)db`, which then does not close it. It cannot be copied, returned, kept in a struct
  or an array, or used in a block yet: with two names for one, both would close it.

[`examples/notes.wyv`](../examples/notes.wyv) keeps notes in a file of SQLite.

What `Log` printed is kept until there is more of it or the program ends, so what C prints meanwhile can come out before it.

## Objects

A struct is a value, and is copied. For a tree, a list or a graph there is `Object`, as in Objective-C:

```objc
@interface Node : Object
@property int key;
@property (strong) Node *left, *right;
@property (weak) Node *parent;
- (instancetype)initWithKey:(int)key;
@end

Node *root = [[Node alloc] initWithKey:5];
root.left = [[Node alloc] initWithKey:3];
root.left.parent = root;
Node *at = root;
while (at && at.key != key) { at = key < at.key ? at.left : at.right; }
for (Node *n = root; n != nil; n = n.left) { Log(@"%d", n.key); }
```

- `Node *n;` and a property start empty, which is `nil`: `n.left = nil;` empties one, and a method can take and return it. `if (n)` and
  `n != nil` ask, and `==` asks whether two are the same one. Nothing else can be `nil`.
- A property of `nil` stops the program, if what is read is used, and so does a message to `nil`. Objective-C goes on with 0.
  The program says that it was `nil`. An array that is a property is `nil`, too, until it is made: `_all = [MutableArray array];` in `init`.
- What a `strong` property has stays, and a property that says neither is `strong`. What is `weak` is empty when the object is gone.
- An object that no `strong` property has goes at the end of the `@autoreleasepool`, but not while a variable sees it that is still used.
  Where there is none around it, it stays until the program ends, so a loop that makes and drops many needs one inside.
- Two that have each other by `strong` stay: make one of them `weak`, as in Objective-C.
- In its own methods `_key` is `self.key`, and sets what is `readonly`.
- `%@` shows one by its `- (String *)description`. Without that method it is refused, and `nil` stops the program.
- `@property (copy) String *name;` is a string of its own, which goes with the object. Reading it makes a copy, but `length`, `compare:`,
  `isEqualToString:` and `n.name[i]` look at it where it is.
- A getter or a setter can be a method of your own, `- (Node *)next { if (!_next) { _next = [Node new]; } return _next; }` or `- (void)setKey:(int)key { _key = MAX(key, 0); }`. Then
  `n.next`, `n.key = 3` and `self.key = 3` call it, and `_key` is what is kept. If you write only one of the two, the other does what it always does. For a `readonly` property with a
  getter that does not use `_area`, nothing is kept.
- `@interface Node ()` in the same file adds properties, and so does `@implementation Node { int _count; Node *_last; }`. A property that is `readonly` before can be `readwrite` there:
  then the methods of a `Node` can set it by `self.count`, and nobody else can.
- A struct of numbers, strings and such structs can be a property, and so can `Data` and `Date`, which are `strong` or `copy` as in Objective-C or say neither:

```objc
@interface Player : Object
@property Point position;
@property (copy) Data *picture;
@property Date *born;
@end

player.position = (Point){.x = 3, .y = 4};
Point p = player.position;             // a copy
player.position.x = 5;                 // an error, as in Objective-C: it would be set in a copy
```

  Put it back as a whole: `p.x = 5; player.position = p;`. In the methods of a `Player`, `_position.x = 5;` sets it where it is. A message that changes the struct is
  refused, too. `player.position.x`, `player.picture.length` and `player.picture.bytes[i]` read only that, and copy nothing. A struct with an array or a dictionary in it is not there yet.

Only the `strong` properties are counted, no variable is, and in a program without an `@autoreleasepool` nothing is. An object takes 8
bytes more than its properties, and a `weak` property takes 16.

An array of objects is an object itself, as in Objective-C:

```objc
@interface Node : Object
@property int key;
@property (strong) MutableArray<Node *> *children;
@end

node.children = [MutableArray array];
[node.children addObject:child];
for (Node *n in node.children) { sum += n.key; }
```

It is passed as what it is and not as a copy, can be `strong` or `weak`, and is `nil` at first. It has its elements as a `strong` property has its object: they stay
as long as it has them. `MutableArray<id<Shape>> *` holds objects of several types. There are `count`, `xs[i]`, `firstObject`, `lastObject`, `addObject:`,
`insertObject:atIndex:`, `removeObjectAtIndex:`, `removeLastObject`, `removeAllObjects`, `removeObject:`, `containsObject:`, `addObjectsFromArray:`, `copy`, `mutableCopy` and
`@[a, b]`. An `Array<Node *> *` is one that is not changed through this name. `containsObject:`, `removeObject:`, `removeObjectsInArray:`, `indexOfObject:` and `isEqualToArray:` ask the `isEqual:` of the type, if it has its own, and else look for the same object. `[a isEqual:b]` of two arrays compares what is in them. An array of `id<Shape>` does the same if the types say it of every `Shape`, as `- (BOOL)isEqual:(id<Shape>)other`; a type without one is equal only to itself. It is refused if one of them only takes its own type: go through the array and ask each one. A subscript that is out of range, and `nil` as an element, stop the program. They are sorted, filtered and searched with a block as other arrays are.

Arrays of numbers, of strings, and of structs of those, also with such structs in them, can be properties as well: `@property (strong) MutableArray<int> *lines;`. The object has the array: `lexer.lines[i]`,
`[lexer.lines addObject:3]` and `for (int x in lexer.lines)` are about that one, and two objects can have the same. A loop goes through the one that was there when it began, also if the property gets another one meanwhile. A variable of such a type is an array of its own as
everywhere, so it gets a copy: `Array<int> *xs = lexer.lines;`, or `[lexer.lines mutableCopy]` for one that changes. A method that takes an `Array<int> *` gets a copy too. One that takes a pointer, `(int *)a`, gets a copy that is put back into the array when it returns; `wyvec` refuses that where the method could get at the array by another way in the meantime. (Of strings, or of structs with strings, none is made where the method changes no array of an object, with all that it calls: nobody could tell.)
One that takes a `MutableArray<int> *` gets the array itself, `[Lexer read:source into:parser.tokens]`, and changes it: the compiler makes a version of the method for that. What
would change such a copy unnoticed is an error.

**An array of numbers, strings or structs that is given to a property is copied**, also where that is `strong`. In Objective-C both would be one array, and here no error says so:

```objc
MutableArray<int> *mine = [MutableArray array];
[mine addObject:1];
lexer.lines = mine;                 // a copy
[mine addObject:2];                 // lexer.lines.count is 1, and 2 in Objective-C
[lexer.lines addObject:2];          // this changes the one that the object has
```

From one property to another, `b.lines = a.lines;`, it is one array for both, and so is an array of objects everywhere.

A dictionary of objects is an object in the same way, `MutableDictionary<String *, Node *> *`, as a variable and as a property. `d[@"a"]` is `nil` where there is no such key.
The values can be arrays, `MutableDictionary<String *, MutableArray<int> *> *`. Each of these is an object of its own: after `b.d[@"x"] = b.d[@"y"];` both keys have the same array,
and what is added by one is there by the other. What comes from a variable is copied. `[b.d[@"z"] addObject:3];` makes the array if there is none, `b.d[@"z"].count` is 0 then, and
`b.d[@"z"] == nil` asks whether it is there.
There are `d[key] = n`, `objectForKey:`, `setObject:forKey:`, `removeObjectForKey:`, `removeAllObjects`, `addEntriesFromDictionary:`, `containsKey:`, `count`, `allKeys`, `allValues`, `copy`,
`mutableCopy`, `@{@"a": n}` and `for (String *key in d)`. The keys stay in the order in which they came.

So can dictionaries of strings and of numbers be properties, `@property (strong) MutableDictionary<String *, String *> *headers;`. What there is no key for is `0` or an empty
string, as in every such dictionary, and `request.headers[name] = value`, `counter.seen[word] += 1` and `for (String *key in request.headers)` are about the one that the object has.
As with arrays of numbers, a variable is not that one: `request.headers = d;` copies what `d` has, and what is done with `d` after that is not in the object, unlike in Objective-C.
`[request.headers mutableCopy]` and `Dictionary<String *, String *> *h = request.headers;` are copies the other way round, and a method that takes a `Dictionary` gets one, too. `MutableDictionary<String *, String *> *h = request.headers;` is an error: it would be a copy that nobody asked for. To
give it to a method that takes a `MutableDictionary` is an error, as that would change a copy.

And so can sets of strings, `@property (strong) MutableSet<String *> *tags;`, with `addObject:`, `removeObject:`, `containsObject:`, `addObjectsFromArray:`, `unionSet:`,
`removeAllObjects`, `count`, `allObjects`, `copy`, `mutableCopy` and `for (String *tag in post.tags)`.

The values can be structs, too, `@property (strong) MutableDictionary<String *, Player> *players;`, if these have nothing but numbers, strings and such structs in them.
`game.players[name].score += 1`, `game.players[name].name = @"Ann"` and `[game.players[name] win]` change the one in the dictionary, and make it first if there is none.

The keys can be whole numbers, `@property (strong) MutableDictionary<int, String *> *names;`, and a set can hold them, `MutableSet<int> *`. As in a variable, the last key then
takes the place of one that goes.

Not yet: whole numbers as the keys of a dictionary of objects or of arrays, structs in an object, objects in a struct, and objects in an array or a struct that an `async` method gives.

A block has the objects that it names, as they are where it is written, and they stay as long as the block can be called. In it no pool can end, neither by an
`@autoreleasepool` nor in a method that it calls. And a program with `Parallel` cannot have objects in its blocks, since what is counted on several cores at once
would be counted wrong.

## Blocks

```objc
[balls sortUsingComparator:^(Ball a, Ball b) {
    return a.speed < b.speed ? -1 : a.speed > b.speed ? 1 : 0;
}];
```

A comparator returns an `int`: less than 0 if `a` comes first, more if `b` does. What is equal stays in
its order. If the comparator contradicts itself the order is open, but every element is still there.
If it compares one whole number that it works out from each, `a.hits < b.hits` or `a % 10 < b % 10`, that
is worked out once for each element instead of once for each comparison; such an array may have at most
4,294,967,295 elements. A function of your own can take a block too:

```objc
+ (void)each:(const int *)xs count:(UInteger)n do:(void (^)(int x))body
{
    for (int x in xs) { body(x); }
}

[Table each:xs count:n do:^(int x) { if (x > low) { [found addObject:x]; } }];
```

A block sees the variables around it. As in Objective-C it gets copies of numbers, strings and structs,
and cannot change those. A `__block` variable is for the blocks that walk, further down. Arrays and dictionaries are the ones outside, and what
it finds can go there. What a block returns follows from where it is passed.

A block can get objects and return them: `- (void)each:(void (^)(Node *n))body;`, `Node *(^way)(Node *)` as a parameter. It has to be the same
type of object as is passed.

A block is written where it is passed, or given to a variable:

```objc
int (^scaled)(int) = ^(int x) { return x * factor; };
[Table each:xs map:scaled];
```

As in Objective-C it goes on with the `factor` there was when it was made. The variable cannot be given another block later.
What takes a block can call it or pass it on, but not return it, so nothing outlives what it refers to. A function that takes a block is compiled once for each it
gets, with no pointer to a function: LLVM can put the block into the loop. C cannot call such a
function. What is made for a block has no name outside of the module, so nothing is left of it where it was put in place.

A `-` method can take one as well, `[shelf each:^(int i) { … }]`. A block in a method reads `self` and `_x`: as a struct is a value, it has a copy
of what `self` is when the block is made, and cannot change it. It can return a string or a struct, too: `String *(^name)(int) = ^(int i) { … };`.

These take a block that can end the walk, as in Objective-C, and such a block can change a `__block` variable. Each is a statement of its own, and `return` goes on with the next one:

```objc
[names enumerateObjectsUsingBlock:^(String *name, UInteger i, BOOL *stop) {
    if ([name isEqualToString:@"end"]) { *stop = YES; return; }
    Log(@"%zu %@", i, name);
}];
```

There are also `enumerateKeysAndObjectsUsingBlock:` of a dictionary and `enumerateLinesUsingBlock:` of a string.

`[xs sortUsingComparator:^(int a, int b) { return a - b; }]` puts an array in order, and `sortedArrayUsingComparator:` gives a copy in order to a new
variable. Two that are the same stay as they were. `sortUsingSelector:` and `sortedArrayUsingSelector:` know `@selector(compare:)`, and for strings
`@selector(caseInsensitiveCompare:)`.

An array of objects is put in order in the same way, `[nodes sortUsingComparator:^(Node *a, Node *b) { return a.key - b.key; }]`, also where it is a property, and
`sortedArrayUsingComparator:` gives another array of the same objects. The blocks cannot have an `id<…>` as a parameter yet.

### Blocks that are kept

A block can be a property of an [object](#objects), to be called later:

```objc
@interface Download : Object
@property (copy) void (^done)(int bytes);
@end

download.done = ^(int bytes) { Log(@"%d of %@", bytes, name); };
if (download.done) { download.done(30); }
download.done = nil;
```

As in Objective-C it has copies of the numbers, strings and structs that it uses, and keeps the objects, `self` too. Two that would keep each other need a `__weak` one:

```objc
__weak typeof(self) weak = self;
self.done = ^(int bytes) { Download *me = weak; if (me) { me.total += bytes; } };
```

`weak` is `nil` once the object is gone. Calling a block that is `nil` stops the program, so ask first.

A parameter or a variable that goes to such a property is kept as well, and so is what is passed for it: `- (void)whenDone:(void (^)(int))done { self.done = done; }`. A kept block is
an object of its own, and calling it costs what a message to an `id<…>` does. All other blocks are as above, and cost neither. An array, a dictionary or a `__block` variable from
outside cannot be used in a kept block yet: put it into an object.

Only an [object](#objects) can be `nil`, and there is no variable outside a function: any other pointer always leads
somewhere, and what a function does depends on what it is passed.

## Protocols

A protocol says which messages something answers. A method with an `id<Player>` takes every struct or object that says it is a `Player`:

```objc
@protocol Player
- (float)play:(float)sample;
@end

@interface Speaker : Struct <Player>
@property (nonatomic) float gain;
@end

@implementation Speaker
- (float)play:(float)sample { return _gain * sample; }
@end

@interface Bus
+ (float)send:(float)x to:(id<Player>)to;
@end

@implementation Bus
+ (float)send:(float)x to:(id<Player>)to { return [to play:x]; }
@end

float y = [Bus send:0.5f to:speaker];
```

A type can be several, `<Player, Named>`. As in Objective-C, its `@interface` need not repeat what a protocol declares. If a method is
missing, or has other types, that is an error where the type says what it is.

A method that takes an `id<Player>` is compiled once for each type that is a `Player`, and a call goes straight to the one for
the type that it passes: no table, no search, and LLVM can put it in place. So C cannot call such a method, and `wyvec header` leaves
it out. Inside, only what `Player` declares is known: `[to play:x]`, or passing `to` on as an `id<Player>`. That is checked
once, against the protocol. The rest of the body is checked for each type, so not at all while there is none.

A struct that is passed is a copy, as always. An object, `@interface Diesel : Object <Engine>`, is the object itself: a property that the
protocol lets be set, `engine.used = 1`, is set in it. That is only allowed where no struct is an `Engine`, since there it would change the copy. An object can be
`nil`, so `if (engine)` and `engine == nil` can be asked; a message to `nil` stops the program, as elsewhere. A struct is never `nil`.

The type of what is passed has to be plain to see: a variable, an element, a property, or what a method returns.

A protocol can say `@bounds` and `@effect` of its methods. A type that declares such a method itself has to promise the same.

A protocol can have properties, `@property (nonatomic, readonly) String *name;`. A type has one if it has such a property, or a method of that name; without
`readonly`, one that can be set. `@protocol Loud <Named>` takes in what `Named` declares, so what is `Loud` is `Named` as well. And a category can say it of a
struct that is there: `@interface Dot (Names) <Named>`.

An object can also be kept as an `id<Engine>`: in a property of another object, in a variable, and as what a method returns.

```objc
@interface Car : Object
@property (strong) id<Engine> engine;
@property (weak) id<Listener> listener;
@end

car.engine = is_old ? diesel : electric;
int p = [car.engine powerAt:30];
```

Which type it is, is known as the program runs. All types that are an `Engine` are known when compiling, so the number of the type is kept beside the address, and
a message compares it and calls the method of that type: with one type that is a direct call, and with several about what a `switch` in C costs. Nothing is searched
for by name. A struct cannot be kept this way, and there is no way back from an `id<Engine>` to a `Diesel *`.

What a type does not answer itself can go to one of its properties:

```objc
@interface Counting : Object <Storage>
@property (strong) id<Storage> inner;
@property int writes;
@end

@implementation Counting
- (id)forwardingTargetForSelector:(SEL)selector { return self.inner; }
- (void)write:(int)value { self.writes += 1; [self.inner write:value]; }
@end
```

The compiler writes the missing methods of the protocols that `Counting` keeps, each a message to `inner`. So it is not asked as the program runs, and can only
return one property: an object, or in a struct also a struct. A property that can be set is not passed on to a struct, as that would set it in a copy.

What comes after `@optional` in a protocol need not be there, and is asked for first:

```objc
@protocol Listener
- (void)began;
@optional
- (void)moved:(int)by;
@end

if ([self.listener respondsToSelector:@selector(moved:)]) {
    [self.listener moved:3];
}
```

To call one that was not asked for is an error when compiling. It counts as asked for in the `if`, after `&&` and `?`, and after `if (![…]) { return; }`, until the
variable or property is set. For a parameter the answer is known when compiling, and what a type does not need leaves no code. For an `id<Listener>` that is kept, the
number of the type is compared. `nil` has no method, so the `if` above is enough for a listener that may be gone. If a method called in between puts another object
there, one without the method, the program stops.

An optional method is not passed on by `forwardingTargetForSelector:`.

Not there yet: `id<Player>` in a struct, `+` methods in a protocol, and properties that are `@optional`.

Which type is behind an `id<Expr>` can be asked, for a tree with a type for each kind of node:

```objc
if ([e isKindOfClass:[Add class]]) {
    Add *sum = (Add *)e;
    …
}
```

`(Add *)e` stops the program where `e` is another type; Objective-C goes on with the wrong one. `nil` is of no type, and stays `nil`.

## Results

What can fail returns a `Result<T> *`: a value, or an `Error` that says why there is none.

```objc
+ (Result<String *> *)cityIn:(String *)line
{
    if (line.length == 0) { return [Result error:NotFound]; }
    return [Result value:line];
}

Result<String *> *city = [Table cityIn:line];
if (!city.ok) { return; }
Log(@"%@", city.value);                                     // there is one here

if (city.ok && city.value.length > 3) { … }
String *name = [[Table cityIn:line] valueOr:@"Tokyo"];
```

- `value` can only be read where `ok` was asked and was `YES`, or `error` was 0. Anywhere else it is an error when compiling. After
  the variable got another result it has to be asked again.
- A result that nobody looks at is an error too.
- `error` is an `Error`: `NotFound`, `NotReadable`, `NotANumber`, `NotValid`, `WrongType`, `TooComplex` or `NotWritable`. A `switch` over it that forgets one, and has no `default`, does not
  compile.

It is as fast as a struct with the two in it, which is what it becomes. `T` is a type for a number, a string or a struct, or an
object: `Result<Node *> *`. That object stays as long as the variable with the result is used. A result is kept in a variable: not in a struct,
an array or a dictionary yet.

A `Result *` has no value: `ok` and `error` say all. [`[File write:to:]`](#files) gives one. A method of your own cannot return one yet.

There can be an array in it, `Result<Array<String *> *> *`, and `names.value` is that array. Such a result needs a variable of its own, and cannot be
passed on: pass the array.

## Strings and output

`@"…"` is a `String *`, which may also be written without the `*`: UTF-8, never changed and never copied. `name.length` counts bytes and
`name[i]` is a `Byte`. [`name.utf8`](#the-bytes-of-a-string) says that it is bytes that are meant.

```objc
String *part = [name substringFrom:2 length:3];
Log(@"%@ has %zu bytes", part, part.length);
```

A variable can be given another string, which copies no characters either:

```objc
String *longest = @"";
for (String *name in names) { if (name.length > longest.length) { longest = name; } }
```

What `longest` was before is not changed by that, whoever else has it. A parameter keeps the string
it was passed.

A string that was made in an `@autoreleasepool` can leave it by a variable from outside, and by `return`:

```objc
String *all = @"";
for (String *name in names) {
    @autoreleasepool { all = [all stringByAppendingString:name]; }   // what the round made is gone, `all` is not
}
```

Such a variable has one place of its own outside, as a `MutableString` has, and what it is given is copied
there: the memory does not grow with the rounds. It cannot be used in a block.

`Log` prints a line; `Print` stays on it. The compiler checks the format:

| | Takes |
|---|---|
| `%@` | `String *`, a number, an array, a dictionary, a set, or a struct or an object with a `- (String *)description` |
| `%d` | `int`, `Int64`, `UInt32`, or `BOOL` as 1 or 0 |
| `%zu`, `%u` | `UInteger`, `UInt32` |
| `%x`, `%X` | A whole number, in hexadecimal |
| `%f`, `%.2f` | `float`, `double` |
| `%g`, `%.3g` | The same with 6 or so many digits at most, as in `0.1` and `1e+06` |
| `%c` | `Byte`, or any whole number from 0 to 255, as `'a' + k`. Another one stops the program, where C takes it modulo 256 |

A number takes a width and the flags `-`, `0`, `+` and space before its letter, as in C: `%5d`,
`%-8.2f`, `%08x`. The widest is 999. A string takes a width and `-`, to put a table in columns: `%-8@`,
`%8@`. The width counts bytes, as `length` does. Foundation ignores a width for `%@`.

`%@` shows an array, a dictionary or a set as Foundation does, and so do `[xs description]` and `xs.description`:

```objc
Log(@"%@", ages);        // {
                         //     Ann = 31;
                         //     "Bo B" = 27;
                         // }
```

`[xs componentsJoinedByString:@", "]` puts numbers together as well as strings, also of an array that an object has, and a `description` need not be declared.

What is not only letters and digits is in quotes. A dictionary whose keys are strings is in their order. Letters outside of ASCII stay readable, which they do not in
Foundation. Arrays of arrays cannot be shown yet.

`stringWithFormat:` makes a string of the same, in the open pool:

```objc
String *label = [String stringWithFormat:@"%@: %zu", name, n];
```

The format has to be a literal here, too, and a value of another type than it says is an error, not
a wrong number. `%d` takes 64 bits as well; `%ld`, `%lld` and `%zd` are the same.

A program that writes to a file or a pipe collects its output, 64 kB at a time, and writes it
before it ends or a check stops it. If something else ends it, such as a signal or a call too
deep for the stack, what was collected is lost, as in C. On a terminal, and in functions
called from other languages, output is written at once. A function that prints cannot have an `@effect`. For C, a string is a
pointer and a length. `[a stringByAppendingString:b]` makes a new one, in the open pool. `substringFrom:length:`, `substringToIndex:`, `substringFromIndex:` and `stringByTrimmingWhitespace` give a part of a string, and copy nothing. `[text intValue]` and `[text doubleValue]` read the number at the start, after any spaces, or give 0; the second is
the nearest `double`, as in C. The other string methods are in [`prelude.wyv`](../selfhost/sources/prelude.wyv).

`containsString:`, `indexOfString:`, `hasPrefix:` and `hasSuffix:` look for a string, and "" is in every one.
`stringByReplacingOccurrencesOfString:withString:` replaces it from the start on, and leaves what it put there alone; it finds "" nowhere.
`uppercaseString` and `lowercaseString` change the letters of ASCII, and no others: `é` stays `é`. `[s characterAtIndex:i]` is `s[i]`, a byte
and not a character of Unicode.
`capitalizedString` and `caseInsensitiveCompare:` know the letters of ASCII as well. `[a compare:b options:NumericSearch]` puts `file9` before
`file10`; `CaseInsensitiveSearch | NumericSearch` does both. `[a isEqual:b]` is `[a isEqualToString:b]`, and `[a copy]` is `a`.

`[s stringByAppendingFormat:@": %d", n]` appends what `stringWithFormat:` makes, and `stringByPaddingToLength:withString:startingAtIndex:` fills up or cuts.

A `CharacterSet` is a struct, which can be written `CharacterSet *`, too: `[s stringByTrimmingCharactersInSet:[CharacterSet whitespaceAndNewlineCharacterSet]]`. There are also `whitespaceCharacterSet`,
`newlineCharacterSet`, `decimalDigitCharacterSet`, `letterCharacterSet`, `alphanumericCharacterSet`, `characterSetWithCharactersInString:` and `invertedSet`. It is a set
of bytes: the ones that are not ASCII are all in it, or none is.

A method without arguments can be called by a dot, as in Objective-C: `s.uppercaseString.length`, `p.name.lastPathComponent`,
`balls[i].speed`, `Clock.now`. If a struct has a field of that name, it is the field.

A `MutableString` changes:

```objc
MutableString *text = [MutableString string];               // or [name mutableCopy], or stringWithString:
[text appendString:name];
[text appendFormat:@": %d", n];
[text insertString:@"> " atIndex:0];
[text deleteCharactersInRange:MakeRange(0, 2)];
Log(@"%@ has %zu bytes", text, text.length);
```

There are also `replaceCharactersInRange:withString:` and `setString:`. It goes wherever a string is wanted. That string has the bytes of this
moment: `String *before = text;` stays as it is when `text` changes, where Objective-C needs a `copy` for that. A method can take a
`MutableString *` and change it. It cannot return one yet, nor can a struct have one. An `Object` can:

```objc
@property (strong) MutableString *text;       // empty at first

[page.text appendString:@"a"];                 // also appendFormat:, setString: and the others
page.text = [MutableString string];
String *now = page.text;                       // the bytes of this moment
```

The string is part of the object: `page.text = own;` copies what is in `own`, and so does `[page.text mutableCopy]`, which is what a variable or a method that wants a `MutableString *` needs.

`longLongValue`, `integerValue`, `floatValue` and `boolValue` read what a string starts with, as `intValue` does, and are 0 if that is no
number. `[s parseInteger]` and `[s parseDouble]` want all of it to be one, but for spaces and line breaks around it: they return a
[`Result`](#results), which is `NotANumber` for `12abc`, for an empty string, and for a number that does not fit.

`Range` is a struct with a `location` and a `length`, and `MakeRange(7, 5)` makes one, for `[s substringWithRange:r]` and
`[s stringByReplacingCharactersInRange:r withString:t]`. What `compare:` gives can be compared with `OrderedAscending`, `OrderedSame` and
`OrderedDescending`, and kept in a `ComparisonResult`.
`MaxRange(r)`, `LocationInRange(k, r)`, `EqualRanges(r, s)`, `UnionRange(r, s)` and `IntersectionRange(r, s)` are those of Foundation.

What can fail returns a [`Result`](#results). `[s rangeOfString:@"World"]` is one with a `Range`.

A string can be a path: `lastPathComponent`, `pathExtension`, `stringByAppendingPathComponent:`, `stringByDeletingPathExtension` and
`stringByDeletingLastPathComponent` do what they do in Foundation, but that `a//b` stays as it is.

All of these are written in Wyve ([`library/`](../selfhost/sources/library/)). A program has them without an `#import`, and
one that does not use them does not have them. If it declares a type or a method by one of these names, that is the one it uses.

### The letters of a string

`s.count` is how many letters one sees in `s`, as in Swift. `length` counts bytes:

```objc
Log(@"%zu %zu", @"日本語".count, @"日本語".length);       // 3 9
Log(@"%zu %zu", @"👨‍👩‍👧".count, @"🇯🇵".count);            // 1 1
```

- Where a letter ends is said by [Unicode](https://www.unicode.org/reports/tr29/), version 16. `é` is one letter, in one piece or as an `e` with a mark behind it, and so is a line break of `\r\n`.
- It goes through the string each time, so a loop keeps it: `UInteger n = s.count;`. Text that is all ASCII takes next to no time.
- The table for it has 8,000 bytes, which are only in programs that ask for `count`.
- It is there for a `MutableString` as well. A program cannot give `String` a `count` of its own.

Parts of a string have the names that they have in Swift, and count letters, too:

```objc
String *s = @"日本語.txt";
Log(@"%@ %@", [s prefix:3], [s suffix:4]);                // 日本語 .txt
Log(@"%@ %@", [s dropFirst:2], [s dropLast:4]);           // 語.txt 日本語
Log(@"%@", [@"--name" trimmingPrefix:@"--"]);             // name
```

- More than there is gives what there is: `[@"ab" prefix:9]` is `ab`.
- `trimmingPrefix:` leaves a string as it is that does not start with that. `e` is no start of an `é` that is an `e` with a mark behind it.
- `substringToIndex:` and its like go on to count bytes.

### The bytes of a string

`s.utf8` are the bytes of `s`, as in Swift. Nothing is copied for it, and it is as fast as `s[i]`:

```objc
String *s = @"日本語.txt";
Log(@"%zu %d", s.utf8.count, (int)s.utf8[0]);             // 13 230
int dots = 0;
for (Byte b in s.utf8) { if (b == '.') { dots += 1; } }
```

`prefix:`, `suffix:`, `dropFirst:` and `dropLast:` are parts of them, counted in bytes, and `.string` makes a string of a part. That copies nothing either:

```objc
Log(@"%@", [s.utf8 suffix:4].string);                     // .txt
Log(@"%@", [[s.utf8 dropFirst:3] prefix:6].string);       // 本語
```

- More than there is gives what there is: `[s.utf8 prefix:99].string` is all of `s`.
- A part may end in the middle of a character, and can be counted and read. `.string` of such a part stops the program.
- Bytes from elsewhere may be no string at all. `[String stringValidatingUTF8:bytes]` gives a [`Result`](#results), which is `NotValid` then.
- `[x sum:s.utf8]` passes them to a method that takes an `Array<Byte> *`. Another name for them, `Array<Byte> *v = s.utf8;`, is refused.
- `[s utf8]` and `[[s.utf8 prefix:3] string]` are the same in brackets. A program that has something of its own called `utf8` keeps it.

## Regular expressions

```objc
Result<RegularExpression *> *made = [RegularExpression regularExpressionWithPattern:@"(\\w+) = (\\d+)"];
if (!made.ok) { Log(@"%@", [RegularExpression mistakeInPattern:@"(\\w+) = (\\d+)"]); return 1; }
RegularExpression *pair = made.value;

Result<RegularExpressionMatches *> *all = [pair matchesInString:@"a = 1, 東京 = 23"];
if (all.ok) { for (RegularExpressionMatch *m in all.value.matches) { Log(@"%@", [m substringAtIndex:1]); } }   // a, 東京
Result<String *> *turned = [pair stringByReplacingMatchesInString:@"a = 1" withTemplate:@"$2 = $1"];
if (turned.ok) { Log(@"%@", turned.value); }   // 1 = a
```

It is `NSRegularExpression` with a few differences: nothing takes `options:0 range:…`, a match is a `RegularExpressionMatch`, and where there may be nothing,
there is a [`Result`](#results).

- `firstMatchInString:` gives the first match, or `NotFound`. `matchesInString:` gives all, and `count` says how many; `numberOfMatchesInString:` only counts.
- In a match, group 0 is all of it. `[m substringAtIndex:1]` is the text of group 1, or `@""` if it has no part in the match; `[m rangeAtIndex:1]` is
  `NotFound` then. `[m range]` is that of group 0. Ranges are in bytes, as everywhere in `String`.
- In a template, `$1` is group 1, `$0` the match, and `\\$` a `$`. `escapedPatternForString:` makes the pattern that is just a text.
- `options:` takes `RegularExpressionCaseInsensitive`, `RegularExpressionDotMatchesLineSeparators` and `RegularExpressionAnchorsMatchLines`, joined by `|`.
- A pattern that is none is `NotValid`, and `mistakeInPattern:` says why in a sentence.
- A pattern like `(a+)+b` tries more and more ways the longer the text is. After about ten million steps, and more for a long text, it is given up with
  `TooComplex`. That is an error, and not the answer that there is no match.

What a pattern can have: `.`, `[a-z]`, `[^a-z]`, `\d \w \s` and `\D \W \S`, `^ $ \A \z \Z \b \B`, `* + ? {2} {2,} {2,3}`, each with `?` behind it for as little as
possible, `(…)`, `(?:…)`, `a|b`, `\1`, `(?=…) (?!…) (?<=…) (?<!…)`, and `\n \r \t \f \x41 \u3042 \x{1F600}`. A letter of UTF-8 is one letter. What it does not have
is a mistake in the pattern: `\p{…}`, names for groups, `(?i)`, `a++`, and sets in sets.

`\d` is `0` to `9`, and not the digits of other scripts. `\w` is a letter, a digit or `_`, where all of other scripts counts as letters but for signs, emoji and
punctuation. Upper and lower case are known for Latin with accents up to `ÿ`, Greek and Cyrillic.

## Files, input and arguments

```objc
int main(void)
{
    String *path = [ProcessInfo argumentAtIndex:1];
    Result<String *> *file = [String stringWithContentsOfFile:path];
    if (!file.ok) { Log(@"cannot read %@", path); return 1; }
    if (![file.value writeToFile:@"copy.txt"]) { return 1; }
    return 0;
}
```

| | |
|---|---|
| `[String stringWithContentsOfFile:path]` | A `Result<String *> *` with the whole file, in the open pool, or `NotReadable` |
| `[File isReadableFileAtPath:path]` | Whether it can be read |
| `[File fileExistsAtPath:path]` | Whether there is a file or a folder. `[[FileManager defaultManager] fileExistsAtPath:path]` is the same, and so for the others |
| `[File contentsOfDirectoryAtPath:path]` | A `Result<Array<String *> *> *` with the names in a folder, in the order of their bytes and without `.` and `..`, or `NotReadable` |
| `[File removeItemAtPath:path]` | `NO` if it is not gone. A folder has to be empty |
| `[File createDirectoryAtPath:path]` | `NO` if it was there already, or if the folder that it is to be in is not |
| `[text writeToFile:path]`, `[text appendToFile:path]` | `NO` if not all of it could be written |
| `[Input readLine]` | The next line with its line break, or an empty string at the end. Takes one byte at a time, so that nothing is lost to other readers: use `readToEnd` for much input |
| `[Input readToEnd]` | All that is left |
| `[ProcessInfo argumentCount]`, `[ProcessInfo argumentAtIndex:i]` | The first is the program itself |
| `[ProcessInfo arguments]` | All of them, as an `Array<String *> *` |
| `[Environment valueForName:@"HOME"]` | A `Result<String *> *` with the variable, or `NotFound` |

`int main(int argc, const char *argv[])` works, too: `argv` is an `Array<String *> *` with all of them, and `argc` how many there are.

A `Date` is a moment, and a struct:

```objc
Date *start = [Date date];                             // `Date start` is the same
…
Log(@"%.3f s since %@", [[Date date] timeIntervalSinceDate:start], start.description);   // 2026-12-30 02:10:11 +0000
```

It has what an `NSDate` has: `dateWithTimeIntervalSince1970:`, `timeIntervalSince1970`, `timeIntervalSinceNow`, `dateByAddingTimeInterval:`, `compare:`,
`isEqualToDate:`, `earlierDate:`, `laterDate:` and so on. `description` is in UTC, and uses today's calendar also for days before it began in 1582, where
Foundation does not. The clock of a date can be set back while a program runs: `ProcessInfo.systemUptime` only goes
forward, and is better to measure how long something takes.

A `DateFormatter` makes a text of a date, and a date of a text:

```objc
DateFormatter *f = [[DateFormatter alloc] init];
f.dateFormat = @"yyyy-MM-dd HH:mm:ss";
f.timeZone = [TimeZone timeZoneForSecondsFromGMT:9 * 3600];   // without it, the local time of the computer
Log(@"%@", [f stringFromDate:[Date date]]);                   // 2026-12-31 21:00:00
Result<Date *> *d = [f dateFromString:@"2026-02-30 00:00:00"];
if (d.error == NotValid) { Log(@"there is no such day"); }

ISO8601DateFormatter *iso = [[ISO8601DateFormatter alloc] init];
Log(@"%@", [iso stringFromDate:[Date date]]);                 // 2026-12-31T12:00:00Z
```

| In a format | What it is |
|---|---|
| `yyyy`, `yy`, `y` | The year: with at least four digits, its last two, or as it is. `yy` is read as 1950 to 2049 |
| `MM` `dd` `HH` `mm` `ss`, and with one letter | Month, day, hour (0 to 23), minute, second: with two digits, or as they are |
| `S`, `SSS`, … | So many digits of a second's parts. A date is shown to the nearest thousandth |
| `Z`, `ZZZZZ` | `+0900`, `+09:00` (and `Z` for 0) |
| `X` `XX` `XXX`, `x` `xx` `xxx` | `+09`, `+0900`, `+09:00`. With the large letter, `Z` for 0 |
| `'at'`, `''` | Text as it is, and a `'` |

They are the letters of `NSDateFormatter`, and give what it does with the locale `en_US_POSIX`. What is not there: names of months and
days, locales, hours to 12, and time zones by their names. **Any other letter stops the program and says so**, rather than give a wrong text. `[TimeZone localTimeZone]`
follows the computer, with summer time. An hour that is left out in spring is `NotValid`, and of one that is there twice in autumn it is the later one, as in
Foundation. In WebAssembly nobody knows the local time: there a `DateFormatter` without a `timeZone` stops the program. With `--bare`, there is none of this.

An `ISO8601DateFormatter` is in UTC if it has no `timeZone`. With `f.formatOptions = ISO8601DateFormatWithInternetDateTime | ISO8601DateFormatWithFractionalSeconds`
it writes thousandths, too; it reads both. It refuses 30 February and 24:00, which Foundation's takes for the day after.

`[date componentsInTimeZone:zone]` has a date's `year`, `month`, `day`, `hour`, `minute`, `second`, `nanosecond` and `weekday` (1 is Sunday), and
`[Date dateWithComponents:c timeZone:zone]` is a `Result<Date *> *`, or `NotValid`.

`Data` is bytes that do not change, of a file or for one, with any byte in it. It is a value, too: `Data *d` and `Data d` are the same.

```objc
Result<Data *> *file = [Data dataWithContentsOfFile:@"a.png"];
if (!file.ok) { return 1; }
Data *d = file.value;                                  // copies nothing
Log(@"%zu %d", d.length, (int)d.bytes[0]);             // past the end the program stops
for (Byte b in d.bytes) { … }
Data *head = [d subdataWithRange:MakeRange(0, 8)];

MutableArray<Byte> *m = [MutableArray array];          // to change bytes, where Foundation has `NSMutableData`
[m addObjectsFromArray:head.bytes];
m[0] = 7;
BOOL wrote = [[Data dataWithBytes:m length:m.count] writeToFile:@"b.bin"];
```

| | |
|---|---|
| `[Data data]`, `[Data dataWithBytes:bytes length:n]` | None, and a copy of those |
| `[Data dataWithContentsOfFile:path]` | A `Result<Data *> *` with the whole file, `NotReadable`, or `TooComplex` for 256 MB and more |
| `[d writeToFile:path]` | `NO` if not all of it could be written |
| `[d isEqualToData:other]`, `[d subdataWithRange:range]` | |
| `[text dataUsingEncoding:UTF8StringEncoding]` | The bytes of a string |
| `[String stringWithData:d encoding:UTF8StringEncoding]` | A `Result<String *> *`, which is `NotValid` if that is no UTF-8 |
| `[d base64EncodedString]`, `[Data dataWithBase64EncodedString:text]` | Base64, with `=` at the end. The second is a `Result<Data *> *`, and `NotValid` for any other character, also a line break |
| `[d SHA256Hash]`, `[d CRC32C]` | The SHA-256 of its bytes, as a `Data` of 32 bytes: `[[d SHA256Hash] hexString]` writes it as `shasum -a 256` does. And CRC-32C as a `UInt32`, which tells of an accident but not of somebody who means to change it. Both use what the processor has for them |
| `[d hexString]`, `[Data dataWithHexString:text]` | `00ff`, as above. Foundation does not have these |

Two things are not as in Foundation. `d.bytes` is an `Array<Byte> *`, where it has a `const void *`: `d.bytes[i]` is what it is there after a cast to
`const Byte *`, and the array has all that others have. And there is no `NSMutableData`: a `MutableArray<Byte> *` does all of that, and two names for one are
the same array, as they are the same object there.

`JSON` reads and writes [JSON](https://www.rfc-editor.org/rfc/rfc8259). There is no `id`, so a value of it is an object that says what it is:

```objc
Result<JSON *> *r = [JSON JSONWithString:text];
if (!r.ok) {
    JSONError *e = [JSON errorInString:text];
    Log(@"line %zu, column %zu: %@", e.line, e.column, e.reason);   // line 1, column 16: `,` or `}` is expected here
    return 1;
}
JSON *user = r.value;
Result<String *> *name = [user stringForKey:@"name"];               // or `NotFound`, or `WrongType` if it is no string
Result<JSON *> *city = [user valueForKeyPath:@"address.city"];

JSON *out = [JSON object];
[out setString:@"Ann" forKey:@"name"];
JSON *list = [JSON array];
[list addValue:[JSON valueWithDouble:1.5]];
[out setValue:list forKey:@"list"];
Log(@"%@", [out JSONString]);                                       // {"name":"Ann","list":[1.5]}
```

| | |
|---|---|
| `type` | `JSONTypeNull`, `JSONTypeBool`, `JSONTypeNumber`, `JSONTypeString`, `JSONTypeArray` or `JSONTypeObject` |
| `asString`, `asInteger`, `asDouble`, `asBool` | A `Result` with what it is, or `WrongType` |
| `valueForKey:`, `stringForKey:`, `integerForKey:`, `doubleForKey:`, `boolForKey:` | The same for what an object has under a key, or `NotFound` |
| `valueAtIndex:`, `count`, `allValues`, `allKeys` | What is in an array or an object. The keys are in the order of the text |
| `[JSON null]`, `[JSON array]`, `[JSON object]`, `valueWithString:`, `valueWithInteger:`, `valueWithDouble:`, `valueWithBool:` | New ones |
| `addValue:`, `setValue:forKey:`, `setString:forKey:`, `setInteger:forKey:`, `setDouble:forKey:`, `setBool:forKey:`, `removeValueForKey:` | Change it. `NO` if it is no array, or no object, or has no such key |
| `JSONString`, `stringWithOptions:` | The text, with `JSONWritingPrettyPrinted`, `JSONWritingSortedKeys`, or both by a <code>&#124;</code> between them |

- A text that is no JSON gives `NotValid`, and one with more than 512 arrays and objects in each other `TooComplex`. Comments, a comma behind the last value, bytes that are no UTF-8 and half a
  surrogate pair, as `"\ud800"`, are no JSON.
- A number stays as it was written, so a large one is written again with all its digits. `integerForKey:` is for whole numbers that fit an `Integer`, `3.0` among them; others are `WrongType`.
- Of a key that is there more than once the last one counts, as in JavaScript.
- JSON has no infinity: `valueWithDouble:` makes `null` of that, and of what is no number.

What is read stays until a pool ends, as all objects do. So a loop that reads many texts needs one of its own, or it keeps them all:

```objc
for (String *line in lines) {
    @autoreleasepool {
        Result<JSON *> *r = [JSON JSONWithString:line];
        if (r.ok) { sum += [[r.value integerForKey:@"id"] valueOr:0]; }
    }
}
```

What was printed is written before a file is touched or input is read. In a function that is
called from another language there are no arguments.

## When a check stops the program

A program made by `wyvec exe` or `wyvec run` says why it was stopped, and where. What it printed before comes out first.

```
balls.wyv:14: the program was stopped: there is nothing at this place of the array or string
```

The line is the one on which the statement begins. In a method with more than 16 stops that differ it may be one close to it, as each that is told apart makes the program larger: then it says
`near line 14`. If it was a method of the language, such as `substringFromIndex:`, it says `in [String substringFromIndex:]` and no line, and does not know the call that led there. Methods that call each
other until the stack is used up say so too, but for those on a thread of a parallel loop. The program ends by a signal: 133 on a Mac and on Arm, 132 on x86.

It costs no check more. With `--debug` a debugger stops there instead, and a program made with `--bare`, for WebAssembly or as a library only stops.

## Parallel loops

```objc
[Parallel forCount:n body:^(UInteger i) { zs[i] = xs[i] + ys[i]; }];

[Parallel forCount:height body:^(UInteger y) {
    for (UInteger x = 0; x < width; x++) { pixels[y * width + x] = [Image shadeAtX:x y:y]; }
}];
```

The rounds may be done by several threads at once, and what comes out is what the plain loop gives.

- **It only compiles if no round touches what another one writes.** A round has places of its own in `x[i]`, in `x[4 * i]` to
  `x[4 * i + 3]`, and in `x[i * width + j]` where `j < width`. With anything else, such as `x[i + 1] = x[i]` or `x[order[i]] = 1`, it is an
  error.
- Two arrays that are passed may overlap. That is asked as the program runs, and then one thread does all of it in order.
- A round can read arrays, call methods that only calculate, have variables and small arrays of its own, and change what is
  `Shared`: `[Seen shared].count += 1`. It cannot print, call C, make strings or arrays, or start another parallel loop.
- **A small loop stays on its thread**, and costs one comparison more than a plain one. A longer one is started here, and shared
  out when it has taken some microseconds. So `n` can be anything.
- If a check stops one round, the program stops.

### Sums

```objc
double dot = [Parallel sumFloat64Count:n body:^double(UInteger i) { return xs[i] * ys[i]; }];
Int64 total = [Parallel sumInt64Count:n body:^Int64(UInteger i) { return (Int64)xs[i]; }];
```

**The result has the same bits with any number of threads, on any machine.** How `n` is cut up is part of the meaning, and nothing else
decides it: pieces of at most 1,024 numbers (4,096 of `Int64`), each added in eight lanes (sixteen) that are joined by halves, and then the pieces in pairs. So a sum of
`double` is not what a plain loop gives to the last bit, and is usually closer to the true one, as less is lost in rounding.

An `Int64` sum that does not fit stops the program, also where only a part of it does not fit. The block gives the value to add, and
cannot write to arrays.

### Threads

There is one thread for each fast core on a Mac, and for each core on Linux; `WYVE_THREADS=4` sets another number. They start with the
first loop that needs them and wait for the next one. With `--bare` it is a plain loop.

## Work that waits

```objc
@interface Network
+ (User)userFor:(int)number async;
@end

@implementation Network
+ (User)userFor:(int)number async
{
    await [Async sleepForTimeInterval:0.1];
    return (User){number};
}
@end

int main(void)
{
    auto user = [Network userFor:1];          // starts
    auto other = [Network userFor:2];         // starts, at the same time
    User third = await [Network userFor:3];   // starts, and waits
    Log(@"%d %d %d", (await user).id, (await other).id, third.id);
    return 0;
}
```

Any number of them go into an array:

```objc
MutableArray<Async<User> *> *users = [[MutableArray alloc] init];
for (int i = 0; i < n; i++) { [users addObject:[Network userFor:i]]; }   // all start
for (Async<User> *user in users) { Log(@"%d", (await user).id); }        // in the order of the array
```

Such an array has `addObject:`, `count`, `await users[i]` and the loop. It stays in the scope in which it was made.

`async` stands behind a method, at its declaration and at its body. The line `@async` over the declaration alone is read, too, as up to 0.9.4. A call runs until it has to wait, and then its caller goes on. What it gives is an `Async<User> *`,
which `auto` leaves out, and `await` makes a `User` of it. So a forgotten `await` is a wrong type, as any other.

- **What a scope starts ends with the scope.** Where one is left early, what still waits is stopped, with all that it started itself. A task
  that nobody waits for is an error, and it cannot be returned.
- Only an `async` method and `main` can start something and wait. While `main` waits, the others go on.
- `await` may stand anywhere in a statement, and what it waits for is done before the rest of that statement. In the condition of a loop it waits
  in each round, and on the right of `&&` and `||`, and after `?`, only if that is asked for. What is waited for after `?` is a number or a string. In a block it is refused.

All of it runs on one thread, so between two `await`s nothing else changes what a method sees. **While one waits, others go on**, and may change an object that
they have as well. What was read before the `await` may no longer be so after it:

```objc
- (void)pay:(int)price async
{
    int had = self.money;
    await [Async sleepForTimeInterval:0.1];      // another `pay:` takes money meanwhile
    self.money = had - price;                    // wrong: and this forgets it
}
```

Read it after the `await`, and change it without another one in between:

```objc
    await [Async sleepForTimeInterval:0.1];
    self.money -= price;
```

For work on many cores there are [parallel loops](#parallel-loops), which an `async` method can use.

A task gets a copy of the strings, the `Data` and the arrays of numbers, strings or structs that it is passed, so who started it may change its own meanwhile, and `await` copies those that it
gives. It makes its own in a pool of its own, so `await` may stand within `@autoreleasepool`. An object is
not copied, and neither is an array or a dictionary of objects: who started the task and the task have the same one, and it stays while the task needs it. One that a task gives, as an
`Async<Box *> *`, stays as long as the task does, and `await` gives the same one each time.
An object can have such methods itself, and the task holds it meanwhile:

```objc
@interface Store : Object
- (int)load:(int)k async;
@end
…
int n = await [store load:3];
```

### Files

```objc
auto a = [File read:@"a.txt"];                  // both are read at the same time, and others go on
auto b = [File read:@"b.txt"];
Result<String *> *one = await a;
Result<String *> *two = await b;
if (one.error || two.error) { return; }
Result *w = await [File write:[one.value stringByAppendingString:two.value] to:@"c.txt"];
if (w.error) { Log(@"it could not be written"); }
```

`read:` gives the whole file as a string, or `NotReadable`. `write:to:` writes the file anew, and gives `NotWritable` if that fails. Up to four threads of C do the work, and none
of them runs Wyve. For a single file with nothing to do meanwhile, `[String stringWithContentsOfFile:path]` takes less time. There are none of these for WebAssembly and with `--bare`.

### Other programs

```objc
auto p = await [Process run:@"/usr/bin/git" arguments:@[@"status", @"--short"]];
if (p.error) { Log(@"it did not start"); return; }
Log(@"%d %@ %@", p.value.status, p.value.output, p.value.errors);
```

It runs beside this one, and the other tasks go on. The result is a `ProcessOutput`: `output` and `errors` are all that it printed, as it came, also where that is no UTF-8. `status` is the
number that it ended with, or 128 and the signal that ended it. **A `status` other than 0 is no `error`**: that is only for a program that could not be started, `NotFound` where there
is none and `NotReadable` for any other reason. An argument with a byte 0 in it is `NotValid`.

- The path is taken as it is, and not looked for in `PATH`: `@"git"` is a file `git` in the current folder. `@"/usr/bin/env"` with `@[@"git", …]` looks there.
- No shell reads the arguments, so a space or a `*` in one is nothing special. The program gets nothing to read, and the environment of this one.
- What a scope starts ends with the scope: if nobody waits for it any more, the program is asked to end, with `SIGTERM`. **A file that it was just writing may then be there by half.** To let it finish, `await` it before the scope is left.
  Nobody waits until it has ended, and a program that does not listen to `SIGTERM` goes on.

**Not yet:** arrays of structs with objects, `Data` or arrays in them, and arrays of numbers, strings or structs that can change, as parameters and results, methods with `-` of a struct, several threads, and waiting for the network, and giving another program something to read.

## Contracts

Contracts go before a declaration in the `@interface`, except `restrict`, which is part of a
parameter's type as in C, `(float *restrict)x`, and `@layout`, which goes before a struct.

| Contract | On | Says |
|---|---|---|
| `restrict` | both | No other pointer here overlaps this one. In C that is a promise nobody looks at; here the calls are checked |
| `@align(x: 64)` | kernel | `x` begins at a multiple of 64 bytes. It is looked at in every call, and one that does not traps |
| `@effect(reads(…), writes(…))` | both | It touches nothing else, through calls either |
| `@bounds(x: n)` | both | `x` holds `n` elements, which is a parameter, a product of two, or in a function a number. A kernel must prove its subscripts; a function checks them |
| `@vectorize(require, width: 8, interleave: 4)` | kernel | The loop must be vectorized like this |
| `@vectorize(require, width: 8)` | function | Eight rounds go through an inner loop at once, though each leaves it when it is done: see [below](#rounds-that-end-at-different-times) |
| `@fp(reassoc)` | function | Its loops that only add up, `sum += …`, do so in lanes, and the order is always the same: see below |
| `@interruptible` | both | It may be stopped anywhere, so it takes no memory, by itself or through others. For programs [without a system](#without-a-system) |
| `@limit(n: 256)` | kernel | `n` is at most 256, so the loop has a ceiling |
| `@profile(airborne)` | kernel | `@effect`, a length for every array and a limit for every loop are required |
| `@product(require)` | function | Runs a whole matrix product, written as the three loops of a textbook, on Arm's matrix unit (SME2). Where there is none, on the vectors that any CPU has |
| `@outer(require)` | function | Runs blocks of a matrix product on Arm's matrix unit (SME) |
| `@transpose(require)` | function | The same for turning rows into columns |
| `@scan(require)` | function | Looks through bytes a vector at a time |
| `@peak(90%, at: 4096)` | both | `wyvec peak` fails if it does not reach 90% of what the machine can do. For a kernel of one loop, or with `@product` |
| `@layout(columns)` | struct | One array per field |
| `async` behind it, or `@async` | method with `+`, or with `-` of an object | A call only starts it, and `await` gives what it returns: see [Work that waits](#work-that-waits) |

`@product`, `@outer` and `@transpose` take exact loop shapes, shown in
[`product.wyv`](../tests/product.wyv) and [`matrix.wyv`](../tests/matrix.wyv). The
loops are the whole meaning. `@product` takes matrices of any size and copies them as it needs.
`@product(require, threads: 2)` shares the rows of a large one out among so many threads, up to
8, which then wait for the next call. More than the machine has matrix units is no use;
[`bench/accelerate`](../bench/accelerate/README.md) has its speed. Without the unit, `@product` does the same on
ordinary vectors, by one thread. Blocks too large for `@outer`, and `@outer` and `@transpose` on
machines without it, run as written. `WYVE_SME=0` or `1` overrides what `wyvec`
finds out about the machine.

`@fp(reassoc)` is for sums of `float` or `double`, which vectors can only speed up in another order.
C leaves that order to the compiler, and with it the last bits of the result. Here it is fixed:
`@vectorize(require, width: 16, interleave: 4)` next to it, or nothing, means 64 lanes. Element `i` goes to lane
`i % 64`, as long as there are 64 more; then the upper half of the lanes is added to the lower, until
one is left; that is added to the sum, and then the elements that remain, one by one. So the result is the
same on every machine, and changes only with the number of lanes.

`@scan` takes a loop that returns the first place where one or more tests hold:

```objc
for (UInteger i = 0; i < n; i++) { if (a[i] >= low && a[i] != b[i]) { return i; } }
return n;
```

Each test compares a `Byte` of an array, at `i`, with another, a variable or a constant. With `||` between all of them,
as in `if (a[i] == '"' || a[i] < 32)`, it is the first place where any of them holds; `&&` and `||` do not mix.
It runs on 64, 16 or 8 bytes at a time, on any CPU, and never reads past the arrays. Strings
compare and search with it. `indexOfString:` looks for the first and last byte of a word
together; on text made to defeat that, its time grows with both lengths multiplied.
`@scan(require, near)` is for what mostly ends within the first bytes, such as ordering two texts:
it goes 16 bytes at a time at most, and starts sooner. It is also put in place wherever it is called.

`@scan` also takes the loop that says for each of up to 64 bytes whether one of the tests holds, as a bit:

```objc
+ (UInt64)quotes:(const Byte *)a count:(UInteger)n
{
    UInt64 m = 0;
    for (UInteger i = 0; i < n; i++) { if (a[i] == '"' || a[i] < 32) { m |= (UInt64)1 << i; } }
    return m;
}
```

If `n` is 64, that is one comparison of all of them; otherwise the loop runs as it stands, and stops the program if a test holds for a byte
behind the 64th, as each shift that is too far does. To go from one bit to the next there is `__builtin_ctzll(m)`, by the name that it has in
C: how many bits there are below the lowest that is 1, as an `int`. C leaves open what it is of 0; here that stops the program.

```objc
while (m != 0) { int at = __builtin_ctzll(m); …; m &= m - 1; }
```

So a loop that looks for many short things, as a reader of JSON does, asks 64 bytes at once, and not once for each word.

## Another way for some CPUs

Most of the time there is nothing to write: where one form of a loop is faster on some CPUs, wyvec
only has forms that do the same, which is tested, and takes the one that was measured to be fastest
(with `WYVE_CPU=native`). One choice is made while the program runs: comparing two short texts, in a program
for any x86, looks at the CPU and uses masked loads if it has them. To write one yourself, ask with `@available`:

```objc
+ (Int64)total:(const int *)xs count:(UInteger)n
{
    if (@available(znver4, avx512f, tested)) {
        // for these CPUs
    } else {
        // for all others: this is what the method means
    }
}
```

`else` may be missing, as in `if (@available(…)) { return …; }` with the rest below it, and `else if` and
`!@available(…)` work too. The names are those of clang, with `_` for `-`: a CPU (`znver4`, `graniterapids`,
`apple_m4`), an architecture (`arm64`, `x86_64`) or something that a CPU has (`avx512f`, `sme2`). There is no
`*` as in Objective-C: the condition holds on the CPUs that are named, and on no other.

**A program means the same on every CPU.** Its meaning is what it does where no `@available` holds. If wyvec
cannot show that a way for a CPU does the same, that is an error. For now it can only where the two differ in
nothing but what the optimizer changes. For all others, `tested` among the names lets it through. It is then
not proven: `wyvec oracle` runs the way of every CPU and compares it with the meaning, bit for bit, on
whatever machine it runs, as no way needs the CPU that it is for. `wyvec check` and `wyvec why` say so.

Each time, the ways for all CPUs are looked at, so a mistake in one for another CPU is found on this one.
Which way is taken is settled when the program is compiled, by `WYVE_CPU=native` or `WYVE_CPU=znver4`. Without
it, only the architecture is known.

## Saying how a jump goes

LLVM decides whether an `if` becomes a jump or an instruction that picks one of two values. A jump costs nothing if
the processor foresees which way it goes, and a lot if it does not. What you know of the data can be said, in the
words that clang has:

```objc
// half of them are below 0, in no order
int size = __builtin_unpredictable(x < 0) ? -x : x;

// a comma is rare
if (__builtin_expect(c == ',', NO)) { … }
```

`__builtin_expect(…)` takes what the condition mostly is, `YES` or `NO`. Both go around the whole condition of an `if`
or of `? :`, and nowhere else: elsewhere there is no jump of their own, and wyvec says so. The condition of a loop
takes none.

`__builtin_unpredictable(…)` also holds where a side has a sum or a product that may not fit, as `n * 3 + 1`: both sides are
worked out, whether the one that is taken fits is asked once, and then one of the two is picked. Results are the same, and
so is where the program stops. That is for sides which only set up to three variables each, from variables and numbers;
a side that reads an element, or divides by something else than a power of two, keeps its jump.

Say it only of what really comes in no order. Three loops with one such `if` in a round, in ns for a round:

| how many go the other way | x86, not said | said | Arm (Neoverse N2), not said | said |
|---|---|---|---|---|
| none | 0.2–1.7 | 1.5–2.3 | 0.5–1.5 | 1.9–2.1 |
| 10 in 100 | 0.9–1.8 | 1.5–2.3 | 1.0–1.5 | 1.9–2.1 |
| 25 in 100 | 2.0–3.0 | 1.5–2.4 | 1.6–2.0 | 1.9–2.1 |
| half of them | 3.4–4.5 | 1.5–2.3 | 2.3–2.8 | 1.9–2.1 |

So below about one in five it makes a program slower, and wyvec does not do it unless you say so.

They change no result, only how long it takes. **They are no orders:** LLVM may do the same as without them. So
measure before and after.

## What a kernel can be

- One level of `for`, with `i < n` or `i + c < n`.
- `float` scalars, `float *` and `UInteger` parameters, and `float` fields of structs in columns.
- `=` and `+=`, `+ - * /`, `fma` and `exp`.
- With a contract that only kernels have, also `float e = …;` in the loop, for what is used after it. If a store
  comes between that and its use, it must not have been read from an array.
- Subscripts `i`, `i + c`, `i - c` and constants.

Anything more makes it a function. Asking for `@limit` or `@profile` there is an error, and so is
`@vectorize`, but for the form below.

## Rounds that end at different times

```objc
@vectorize(require, width: 8)
+ (Int64)row:(Int64)size at:(double)ci;

for (Int64 x = 0; x < size; x++) {
    double cr = (double)x * 0.01 - 1.5; double zr = 0.0; double zi = 0.0; Int64 it = 0;
    while (it < 200) {
        double a = zr * zr; double b = zi * zi;
        if (a + b > 4.0) { break; }
        zi = 2.0 * zr * zi + ci; zr = a - b + cr; it += 1;
    }
    total += it;
}
```

Each round of the outer loop takes another number of rounds of the inner one, so LLVM leaves such a loop as it is. With
`@vectorize(require, width: 8)` eight of them go through the inner loop together until the last is done. The answers are the
same to the last bit, every check stays, and where one fails the program stops as it would without this.

- Ask for it where the inner loop goes round many times and works with `float` or `double`. On x86 with AVX2 fifty rounds took a
  fifth to two thirds of the time. On Arm, and on x86 without AVX2, fifty may still take longer than before, and five hundred took
  three to eight tenths. With ten or fewer it is often slower, up to three times, as a processor already works on several such
  rounds side by side. Where one of eight goes on for far longer than the rest, it took up to five times as long. So measure it.
- Whole numbers with 64 bits that are multiplied in the inner loop go one after the other on Arm, and on an x86 without AVX2,
  where that is faster. So does everything in WebAssembly and on small processors, which have no vectors here. With
  `WYVE_CPU=x86-64-v3` or `native` they go eight at once: counting the steps of `n * 3 + 1` took 0.80 to 0.87 of the time, and
  from 0.64 to 1.05 with `native`. `wyvec talk` says which it is.
- The outer loop counts up by one. A round of it takes nothing from the one before, but for what is added up after the inner loop.
- In the inner loop there are variables, `if` and `break`, but no arrays, no calls but `sqrt`, `fabs`, `floor`, `ceil` and `trunc`, and
  whole numbers are multiplied, divided and shifted only by known ones. Read an array before it, and store after it, into one
  that is `restrict`.
- What does not fit this is an error that says why.
