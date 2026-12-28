# Wyve in Wyve

A first step towards a compiler that is written in its own language: the lexer.
[`lexer.wyv`](lexer.wyv) does what `lex` in [`Parse.lean`](../../lean/Wyve/Parse.lean) does, down to
the words of its error messages. `wyvec` does not use it.

```console
$ wyvec exe experiment/selfhost/lexer.wyv -o lexer && ./lexer examples/saxpy.wyv
$ python3 experiment/selfhost/compare.py 3000
```

`compare.py` holds the two against each other, on every `.wyv` file here and on random texts made
of pieces that are easy to get wrong. It needs a built `wyvec` and Lean.

Ten megabytes of Wyve, 2.5 million tokens, take it 45 ms on an M4 Pro, reading the file included. The
one in Lean takes about 475 ms for the same tokens. It builds a list and a string for each, though; this
one only notes where they are.

## The plan

The way in would be Wyve, and what has to be believed would stay in Lean: the checker, its proofs and
the lowering. The lexer and the parser are not proven now either, so nothing is lost by moving them.
A compiler in Wyve keeps to what the release before it can compile.

## What the language lacked

Nothing stood in the way for good. What was missed, the most annoying first:

- **Methods are told apart by their first label only.** `isSymbol:` and `isSymbol:with:` clash, as C
  sees one name for both.
- **An array that grows cannot be passed as `const`.** `Show token:` only reads it, and cannot say so.
- **The bits of a `double` cannot be seen.** `Bits` works them out by halving and doubling. A compiler
  needs them for every literal.
- **An enumeration is an `int`.** A `switch` that forgets a kind of token is not noticed.
- **A function cannot return a struct.** Each part adds its token to the array and returns where to go on, which turned
  out to be a good shape; a parser will miss it more.
- **There is no `floatValue`.** `(float)[text doubleValue]` rounds twice, which can be off by one bit in rare cases.
