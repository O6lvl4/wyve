# The compiler in Wyve

The front half of `wyvec`, from the text to the checked types, is being written in Wyve here. The plan is in #512. `wyvec` does not use it yet.

| | Does what this does |
|---|---|
| [`Lexer.wyv`](Lexer.wyv) | [`lex.rt`](../rattle/wyve/src/lex.rt), up to `lexed`. Not yet what comes after it: the names of the language, and `regiven.rt` |

[`compare.py`](compare.py) holds it against the compiler in Rattle: `tokens.wyv` here and `rattle/dump` print the tokens of all programs, of the library's own files, and of
texts that are broken at random, and what they print has to be the same, down to the words and lines of the mistakes.
