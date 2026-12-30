# The compiler in Wyve

The front half of `wyvec`, from the text to the checked types, is being written in Wyve here. The plan is in #512. `wyvec` does not use it yet.

| | Does what this does |
|---|---|
| [`Lexer.wyv`](Lexer.wyv) | [`lex.rt`](../rattle/wyve/src/lex.rt), up to `lexed` |
| [`Names.wyv`](Names.wyv) | what comes after it there: the names of the language, and one way to write what can be written in several |
| [`Regiven.wyv`](Regiven.wyv) | [`regiven.rt`](../rattle/wyve/src/regiven.rt): variables that are given another array |

[`compare.py`](compare.py) holds it against the compiler in Rattle: `tokens.wyv` here and `rattle/dump` print the tokens of all programs, of the library's own files, of
texts that are broken at random, and of programs that are made to give variables other arrays in right and wrong ways, and what they print has to be the same, down to the words and lines of the mistakes.
