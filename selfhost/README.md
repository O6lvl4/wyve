# The compiler in Wyve

The front half of `wyvec`, from the text to the checked types, is being written in Wyve here. The plan is in #512. `wyvec` does not use it yet.

| | Does what this does |
|---|---|
| [`Lexer.wyv`](Lexer.wyv) | [`lex.rt`](../rattle/wyve/src/lex.rt), up to `lexed` |
| [`Names.wyv`](Names.wyv) | what comes after it there: the names of the language, and one way to write what can be written in several |
| [`Regiven.wyv`](Regiven.wyv) | [`regiven.rt`](../rattle/wyve/src/regiven.rt): variables that are given another array |
| [`Tree.wyv`](Tree.wyv) | [`tree.rt`](../rattle/wyve/src/tree.rt): types, expressions and statements so far |
| [`Format.wyv`](Format.wyv) | [`format.rt`](../rattle/wyve/src/format.rt): formats taken apart and filled in |
| [`Parser.wyv`](Parser.wyv) | [`parse.rt`](../rattle/wyve/src/parse.rt): types and expressions |
| [`Statements.wyv`](Statements.wyv) | the same file: statements. The declarations of a file, from `@interface` to `main`, are not here yet |

[`compare.py`](compare.py) holds it against the compiler in Rattle: `tokens.wyv` here and `rattle/dump` print the tokens of all programs, of the library's own files, of
texts that are broken at random, and of programs that are made to give variables other arrays in right and wrong ways, and what they print has to be the same, down to the words and lines of the mistakes.

`exprs.wyv` reads an expression, a type and a statement from every single token of a file on, whether one begins there or not, and prints the tree or the mistake, as `dump exprs` does.
