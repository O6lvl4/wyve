# The compiler in Wyve

The front half of `wyvec`, from the text to the checked types, is being written in Wyve here. The plan is in #512. `wyvec` does not use it yet.

| | Does what this does |
|---|---|
| [`Lexer.wyv`](Lexer.wyv) | [`lex.rt`](../rattle/wyve/src/lex.rt), up to `lexed` |
| [`Files.wyv`](Files.wyv), [`Library.wyv`](Library.wyv) | [`load.rt`](../rattle/wyve/src/load.rt) up to `read`: the files that a program imports, its packages, and what it uses of the library |
| [`Join.wyv`](Join.wyv) | `parsed` in the same file, and `at_places` in [`lists.rt`](../rattle/wyve/src/lists.rt) and [`protocols.rt`](../rattle/wyve/src/protocols.rt): one module of all files |
| [`Program.wyv`](Program.wyv) | `join` in the same file: what each file sees of the constants, a `switch` that lacks a case, a name of another enumeration, and constant arrays |
| [`Constants.wyv`](Constants.wyv) | [`constants.rt`](../rattle/wyve/src/constants.rt): what constants come to |
| [`Written.wyv`](Written.wyv) | `mistake` in [`lex.rt`](../rattle/wyve/src/lex.rt): the names in a message as the program has them |
| [`Scan.wyv`](Scan.wyv) | the first part of [`load.rt`](../rattle/wyve/src/load.rt), what is declared in a file going by its tokens, and [`closed.rt`](../rattle/wyve/src/closed.rt). |
| [`Loops.wyv`](Loops.wyv) | [`enumerate.rt`](../rattle/wyve/src/enumerate.rt): `enumerateObjectsUsingBlock:` and the like as loops |
| [`Results.wyv`](Results.wyv) | the first part of [`results.rt`](../rattle/wyve/src/results.rt): `Result<T> *` as a struct |
| [`Held.wyv`](Held.wyv) | `spelled` and `source` of [`fixed.rt`](../rattle/wyve/src/fixed.rt), [`groups.rt`](../rattle/wyve/src/groups.rt), [`records.rt`](../rattle/wyve/src/records.rt), [`nested.rt`](../rattle/wyve/src/nested.rt) and [`maps.rt`](../rattle/wyve/src/maps.rt): structs for the dictionaries, sets and arrays that a property, an array or a dictionary holds |
| [`Manifest.wyv`](Manifest.wyv), [`Hash.wyv`](Hash.wyv) | [`packages.rt`](../rattle/wyve/src/packages.rt): what `Package.wyv` and `Package.lock` say. What writes a lock stays in Rattle for now |
| [`Paths.wyv`](Paths.wyv) | the paths in [`load.rt`](../rattle/wyve/src/load.rt) |
| [`Names.wyv`](Names.wyv) | what comes after it there: the names of the language, and one way to write what can be written in several |
| [`Regiven.wyv`](Regiven.wyv) | [`regiven.rt`](../rattle/wyve/src/regiven.rt): variables that are given another array |
| [`Tree.wyv`](Tree.wyv) | [`tree.rt`](../rattle/wyve/src/tree.rt): types, expressions and statements |
| [`Module.wyv`](Module.wyv) | the same file: what is in a file |
| [`Format.wyv`](Format.wyv) | [`format.rt`](../rattle/wyve/src/format.rt): formats taken apart and filled in |
| [`Parser.wyv`](Parser.wyv) | [`parse.rt`](../rattle/wyve/src/parse.rt): types and expressions |
| [`Statements.wyv`](Statements.wyv) | the same file: statements |
| [`Declarations.wyv`](Declarations.wyv) | the same file: what stands outside of methods, from `@interface` to `main` |

[`compare.py`](compare.py) holds it against the compiler in Rattle: `tokens.wyv` here and `rattle/dump` print the tokens of all programs, of the library's own files, of
texts that are broken at random, and of programs that are made to give variables other arrays in right and wrong ways, and what they print has to be the same, down to the words and lines of the mistakes.

CI does so for each pull request, so what changes `lex.rt`, `load.rt`, `constants.rt`, the tables of the library in `sources.rt`, `closed.rt`, `enumerate.rt`, `packages.rt`, the first parts of `fixed.rt`, `groups.rt`, `records.rt`, `nested.rt` and `maps.rt`, `regiven.rt`, `parse.rt`, `tree.rt` or `format.rt` in what they make or say changes the file here, too.

`exprs.wyv` reads an expression, a type and a statement from every single token of a file on, whether one begins there or not, and prints the tree or the mistake, as `dump exprs` does.
`modules.wyv` reads a file as a whole, as `dump modules` does. A program that uses what is made simpler before the parser sees it, `Result` for instance, ends with the same mistake in both.
`passes.wyv` prints what `Scan`, `Loops`, `Results` and `Held` make of a file, as `dump passes` does. It is given the folder with the library's texts first.
`packages.wyv` reads a file as a `Package.wyv` and as a `Package.lock`, and each of its lines as a path, an address and a version, as `dump packages` does.
`loads.wyv` reads a program with all that it imports, as `dump loads` does. It is given the folder with the library's texts first, too.
`joined.wyv` prints the one module that a program with all its files makes, and what its constants come to, as `dump joined` does.
