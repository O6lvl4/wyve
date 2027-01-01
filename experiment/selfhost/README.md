# Wyve in Wyve

First steps towards a compiler that is written in its own language. `wyvec` does not use any of it.

| | Does what this does |
|---|---|
| [`lexer.wyv`](lexer.wyv) | [`lex.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/lex.rt) |
| [`parser.wyv`](parser.wyv) | [`parse.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/parse.rt): a whole file, as a tree |
| [`program.wyv`](program.wyv) | [`load.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/load.rt): the files that a program imports, and what a name in each stands for. Without packages |
| [`constants.wyv`](constants.wyv) | [`constants.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/constants.rt): what `const int BYTES = 4 * WORDS;` comes to |

They followed the compiler as it was in Lean, down to the words and lines of its error messages, and were held against it.
That compiler and the scripts that compared them are gone (`a40ae89` has them). Grammar that came later is not here.

```console
$ wyvec exe experiment/selfhost/tokens.wyv -o tokens && ./tokens examples/saxpy.wyv
$ wyvec exe experiment/selfhost/trees.wyv -o trees && ./trees examples/saxpy.wyv
$ wyvec exe experiment/selfhost/files.wyv -o files && ./files --constants tests/outside.wyv
```

Ten megabytes of Wyve, 2.5 million tokens, take the lexer 45 ms on an M4 Pro, reading the file included.
This one only notes where they are.

A tree is an array of nodes that know each other by their place in it, as pointers cannot be stored.
A mistake is noted in the parser, which then finds itself at the end of the file, where nothing fits;
so all that is under way comes to its end without a check after each call.

## What the language lacked

Nothing stood in the way for good. Three things are mended since: `isSymbol:` and `isSymbol:with:`
clashed, as only the first label counted; a function could not say that it only reads an array, as
`Show token:` does; and the bits of a `double`, which a compiler needs for every literal, had to be
worked out by halving and doubling. A function can return a struct since, too. What is still missed:

- **An enumeration is an `int`.** A `switch` that forgets a kind of token is not noticed.
- **There is no `floatValue`.** `(float)[text doubleValue]` rounds twice, which can be off by one bit in rare cases.

From the parser:

- **A group of arrays cannot be passed as one.** The text, the tokens, the strings and the nodes go along with
  nearly every call, as a struct cannot hold an array.

Where the language had rules that Objective-C does not have, it was changed, not worked around: `break`
anywhere in a `switch`, bodies without braces, any `for`, arrays read beside calls, calls in the index of a struct,
arrays declared anywhere, `const` variables, octal numbers, constants that are worked out, methods without a
declaration, and `f:big ? 1 : 0` for a `WYVUInteger`.

`constants.wyv` has a sign and 64 bits, and asks before each step whether the result still fits those; overflow would stop it.

Packages are not here.
