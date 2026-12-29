# Wyve in Wyve

First steps towards a compiler that is written in its own language. `wyvec` does not use any of it.

| | Does what this does | Held against it by |
|---|---|---|
| [`lexer.wyv`](lexer.wyv) | `lex` in [`Parse.lean`](../../lean/Wyve/Parse.lean) | `compare.py` |
| [`parser.wyv`](parser.wyv) | `parseModule` and all it needs: a whole file, as a tree | `compare_trees.py` |
| [`program.wyv`](program.wyv) | `loadAll` and `Files.parsed` in [`Load.lean`](../../lean/Wyve/Load.lean): the files that a program imports, and what a name in each stands for. Without packages | `compare_files.py` |
| [`constants.wyv`](constants.wyv) | [`Constants.lean`](../../lean/Wyve/Constants.lean): what `const int BYTES = 4 * WORDS;` comes to | `compare_constants.py` |

All follow the ones in Lean down to the words and lines of their error messages.

```console
$ wyvec exe experiment/selfhost/tokens.wyv -o tokens && ./tokens examples/saxpy.wyv
$ wyvec exe experiment/selfhost/trees.wyv -o trees && ./trees examples/saxpy.wyv
$ python3 experiment/selfhost/compare.py 3000
$ python3 experiment/selfhost/compare_trees.py 12000
$ wyvec exe experiment/selfhost/files.wyv -o files && ./files --constants lean/tests/outside.wyv
$ python3 experiment/selfhost/compare_constants.py 3000
```

The scripts take every `.wyv` file here, and random texts made of pieces that are easy to get wrong.
`compare_trees.py` has both parsers read an expression, then statements, and then all to the end of the file, from
every token on, wherever that is: most places are no beginning of one, which tries the messages. They need a built `wyvec` and Lean.

`.github/workflows/selfhost.yml` runs all four when `Parse.lean`, `Load.lean`, `Constants.lean` or something here changes. Where the two
differ it leaves a warning on the pull request and passes: the grammar may change in Lean first, and here afterwards.

Ten megabytes of Wyve, 2.5 million tokens, take the lexer 45 ms on an M4 Pro, reading the file included.
The one in Lean takes about 475 ms for the same tokens. It builds a list and a string for each, though;
this one only notes where they are.

A tree is an array of nodes that know each other by their place in it, as pointers cannot be stored.
A mistake is noted in the parser, which then finds itself at the end of the file, where nothing fits;
so all that is under way comes to its end without a check after each call.

## The plan

The way in would be Wyve, and what has to be believed would stay in Lean: the checker, its proofs and
the lowering. The lexer and the parser are not proven now either, so nothing is lost by moving them.
A compiler in Wyve keeps to what the release before it can compile.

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

Lean works out constants with whole numbers of any size. `constants.wyv` has a sign and 64 bits, and asks before each
step whether the result still fits those; overflow would stop it.

What comes next is packages (`Packages.lean`). They are not here.

`compare_files.py` stops a program that takes more than ten seconds or a gigabyte, see `guarded.py`. A broken loader
can go on reading files for ever, so keep to that when trying one.
