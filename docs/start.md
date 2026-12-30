# A first program

For those who know Objective-C and have not written any Wyve. It takes about ten minutes, and goes from an empty file to a program
with a class, an array and a dictionary. How to install `wyvec` is in the [README](../README.md).

## Hello

Put this into `books.wyv`:

```objc
int main(void)
{
    Log(@"Hello");
    return 0;
}
```

```console
$ wyvec run books.wyv
Hello
```

`Log` is `NSLog` without the date in front. There is nothing to import: `String`, `Array`, `Dictionary` and `Log` are always there, and
have no `NS`.

`wyvec run` compiles the file and runs it. `wyvec exe books.wyv -o books` makes a program, `./books`, that needs nothing else.
`run` is quick to build. `exe` takes longer, and what it makes can be faster: measure that, or `wyvec run --release books.wyv`.

## A class

```objc
@interface Book : Struct
@property (copy) String *title;
@property int pages;
@property BOOL done;
- (String *)line;
- (void)finish;
@end

@implementation Book
- (String *)line { return [String stringWithFormat:@"%@, %d pages%@", self.title, self.pages, self.done ? @", read" : @""]; }
- (void)finish { self.done = YES; }
@end

int main(void)
{
    @autoreleasepool {
        Book emma = [[Book alloc] init];
        emma.title = @"Emma";
        emma.pages = 474;
        Book copy = emma;
        [emma finish];
        Log(@"%@", [emma line]);
        Log(@"%@", [copy line]);
    }
    return 0;
}
```

```console
Emma, 474 pages, read
Emma, 474 pages
```

Two things are not as you know them:

- **It is `Book emma`, without a `*`.** A class is a `Struct`, and what you have is the book itself and no pointer to one.
- **So `copy` is another book.** It does not change when `emma` does. Nothing is shared, nothing is retained, and nothing can be `nil`.

`@autoreleasepool` is where strings and arrays live. Their memory is free again at its `}`.

## An array

An array says what is in it, and holds the books themselves:

```objc
@interface Book : Struct
@property (copy) String *title;
@property int pages;
@property BOOL done;
- (void)finish;
@end

@implementation Book
- (void)finish { self.done = YES; }
@end

int main(void)
{
    @autoreleasepool {
        MutableArray<Book> *books = [MutableArray array];
        [books addObject:(Book){.title = @"Emma", .pages = 474}];
        [books addObject:(Book){@"Dracula", 418, YES}];
        [books addObject:(Book){@"Ulysses", 730, NO}];

        [books[0] finish];
        [books sortUsingComparator:^(Book a, Book b) { return a.pages - b.pages; }];

        int pages = 0;
        for (Book book in books) {
            if (book.done) { pages += book.pages; }
            Log(@"%@", book.title);
        }
        Log(@"%zu books, %d pages read", books.count, pages);
    }
    return 0;
}
```

```console
Dracula
Emma
Ulysses
3 books, 892 pages read
```

- `(Book){…}` makes a book, with its values in the order of the properties or by their names. What is left out is 0, `NO` or an empty string.
- `[books[0] finish]` changes the book in the array. `for (Book book in books)` gives you copies: to change one, go by its number.
- An array of numbers is an `Array<int> *`. There is no `NSNumber`.
- `books[3]` would stop the program here, as it does in Objective-C.

## A dictionary

```objc
int main(void)
{
    @autoreleasepool {
        String *text = @"the cat and the dog and the bird";
        MutableDictionary<String *, int> *counts = [MutableDictionary dictionary];
        for (String *word in [text componentsSeparatedByString:@" "]) {
            counts[word] += 1;
        }
        for (String *word in counts) {
            Log(@"%@: %d", word, counts[word]);
        }
        if (![counts containsKey:@"cow"]) { Log(@"no cow, so that is %d", counts[@"cow"]); }
    }
    return 0;
}
```

```console
the: 3
cat: 1
and: 2
dog: 1
bird: 1
no cow, so that is 0
```

- The keys stay in the order in which they came.
- **A key that is not there gives 0**, or an empty string or struct, as there is no `nil`. `containsKey:` tells the two apart.

## What can go wrong

What may fail gives a `Result`. It is `ok` or has an `error`, and the compiler makes you ask before you take the `value`:

```objc
int main(void)
{
    @autoreleasepool {
        Result<String *> *file = [String stringWithContentsOfFile:@"no such file.txt"];
        if (file.ok) {
            Log(@"%zu bytes", file.value.length);
        } else {
            Log(@"it cannot be read");
        }

        MutableArray<int> *pages = [@[474, 418, 730] mutableCopy];
        Log(@"%zu", [[pages indexOfObject:418] valueOr:99]);
    }
    return 0;
}
```

```console
it cannot be read
1
```

There is no `NSNotFound` and no `NSError **`. `valueOr:` is for when another value will do.

What must not happen stops the program at once, and does not go on with a wrong number: a subscript past the end, an `int` that is
too large, a division by zero.

## From here

- [Wyve next to Objective-C](objc.md): all that is the same, and what is different on purpose
- [The language](language.md): everything there is
- [Xcode](xcode.md), [other editors](editors.md) and [debugging](debugging.md)
- [`examples/`](../examples): `account.wyv` has several classes, `route.wyv` finds a way through a map, `life.wyv` is a game
