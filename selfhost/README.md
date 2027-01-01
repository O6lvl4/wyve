# The compiler in Wyve

This is `wyvec`, since 0.7.0: from the text of a program to LLVM IR, and all commands. [`main.wyv`](main.wyv) is where it begins. It was carried over from the
one in Rattle, file by file. That one is at the tag [`rattle-last`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/README.md), where the links to `.rt` files below go.

Up to 0.8.1 CI held the two against each other. Now the one in Wyve goes on alone. What is said below of comparing is how it was
carried over; those scripts are still there, but need the programs `wyvec` and `dump` of that tag. The small programs that they compared are kept with what became of
them, in [`kept.txt`](kept.txt): `wyvec exe selfhost/scripts/kept.wyv -o kept && ./kept <wyvec> [1/6 | --write]`.

## Building it

The `wyvec` of the release before builds it: [`before.txt`](before.txt) has its version and hashes. In the folder of the repository, for `macos-arm64`,
`linux-x86_64` or `linux-arm64`:

```console
$ .github/generations.sh macos-arm64 out
```

That fetches the last release, builds this one with it, builds it again with what came out, and once more. The second and the third have to be the same,
byte for byte. It takes some minutes and 4 GB of memory. While working on it, one generation is enough:

```console
$ wyvec run selfhost/scripts/build.wyv --release -- wyvec out/wyvec
```

## What is in which file

| | Does what this does |
|---|---|
| [`Lexer.wyv`](Lexer.wyv) | [`lex.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/lex.rt), up to `lexed` |
| [`Files.wyv`](Files.wyv), [`Library.wyv`](Library.wyv) | [`load.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/load.rt) up to `read`: the files that a program imports, its packages, and what it uses of the library |
| [`Join.wyv`](Join.wyv) | `parsed` in the same file, and `at_places` in [`lists.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/lists.rt) and [`protocols.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/protocols.rt): one module of all files |
| [`Program.wyv`](Program.wyv) | `join` in the same file: what each file sees of the constants, a `switch` that lacks a case, a name of another enumeration, and constant arrays |
| [`Constants.wyv`](Constants.wyv) | [`constants.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/constants.rt): what constants come to |
| [`Written.wyv`](Written.wyv) | `mistake` in [`lex.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/lex.rt): the names in a message as the program has them |
| [`Scan.wyv`](Scan.wyv) | the first part of [`load.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/load.rt), what is declared in a file going by its tokens, and [`closed.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/closed.rt). |
| [`Loops.wyv`](Loops.wyv) | [`enumerate.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/enumerate.rt): `enumerateObjectsUsingBlock:` and the like as loops |
| [`Results.wyv`](Results.wyv) | the first part of [`results.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/results.rt): `Result<T> *` as a struct |
| [`Held.wyv`](Held.wyv) | `spelled` and `source` of [`fixed.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/fixed.rt), [`groups.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/groups.rt), [`records.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/records.rt), [`nested.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/nested.rt) and [`maps.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/maps.rt): structs for the dictionaries, sets and arrays that a property, an array or a dictionary holds |
| [`Manifest.wyv`](Manifest.wyv), [`Hash.wyv`](Hash.wyv) | [`packages.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/packages.rt): what `Package.wyv` and `Package.lock` say. What fetches and writes a lock is in [`Fetching.wyv`](Fetching.wyv) |
| [`Paths.wyv`](Paths.wyv) | the paths in [`load.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/load.rt) |
| [`Names.wyv`](Names.wyv) | what comes after it there: the names of the language, and one way to write what can be written in several |
| [`Regiven.wyv`](Regiven.wyv) | [`regiven.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/regiven.rt): variables that are given another array |
| [`Tree.wyv`](Tree.wyv) | [`tree.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/tree.rt): types, expressions and statements |
| [`Module.wyv`](Module.wyv) | the same file: what is in a file |
| [`Format.wyv`](Format.wyv) | [`format.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/format.rt): formats taken apart and filled in |
| [`Parser.wyv`](Parser.wyv) | [`parse.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/parse.rt): types and expressions |
| [`Statements.wyv`](Statements.wyv) | the same file: statements |
| [`Declarations.wyv`](Declarations.wyv) | the same file: what stands outside of methods, from `@interface` to `main` |
| [`Flat.wyv`](Flat.wyv) | `Program` in [`program.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/program.rt), which the passes work on, and how it is written down and read back |
| [`Ways.wyv`](Ways.wyv), [`Scope.wyv`](Scope.wyv) | what many passes use: `way_of`, `with_field`, `declare`, `renamed_all`, `any_expr` and the like |
| [`Bindings.wyv`](Bindings.wyv) | nothing there: a number for each declaration of a method, and which one each use of a name means. No pass uses it yet; [`scripts/bindings.wyv`](scripts/bindings.wyv) tests it |
| [`Syntax.wyv`](Syntax.wyv) | nothing there: expressions, statements, types, methods and declarations as data that does not change, with the numbers of `Bindings`. They are read from the tree, copied with new numbers, and built into a tree again. No pass uses it yet; [`scripts/syntax.wyv`](scripts/syntax.wyv) tests it |
| [`passes/`](passes) | the passes of [`flatten.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/wyve/src/flatten.rt), a file for each |

[`scripts/compare.wyv`](scripts/compare.wyv) holds it against the compiler in Rattle: `tokens.wyv` here and `rattle/dump` print the tokens of all programs, of the library's own files, of
texts that are broken at random, and of programs that are made to give variables other arrays in right and wrong ways, and what they print has to be the same, down to the words and lines of the mistakes.

The texts at random come from rules, and [`scripts/Shapes.wyv`](scripts/Shapes.wyv) says how one is written: `~[a~|b~]` is one of two, `~(a~|b~)` mostly the first. [`Broken.wyv`](scripts/Broken.wyv) has those
for the first parts of the compiler, and [`Loops.wyv`](scripts/Loops.wyv) those for the optimizer. What is new in the grammar goes there as well.

CI does so for each pull request, so what changes `lex.rt`, `load.rt`, `constants.rt`, the tables of the library in `sources.rt`, `closed.rt`, `enumerate.rt`, `packages.rt`, the first parts of `fixed.rt`, `groups.rt`, `records.rt`, `nested.rt` and `maps.rt`, `regiven.rt`, `parse.rt`, `tree.rt` or `format.rt` in what they make or say changes the file here, too.

`exprs.wyv` reads an expression, a type and a statement from every single token of a file on, whether one begins there or not, and prints the tree or the mistake, as `dump exprs` does.
`modules.wyv` reads a file as a whole, as `dump modules` does. A program that uses what is made simpler before the parser sees it, `Result` for instance, ends with the same mistake in both.
`passes.wyv` prints what `Scan`, `Loops`, `Results` and `Held` make of a file, as `dump passes` does. It is given the folder with the library's texts first.
`packages.wyv` reads a file as a `Package.wyv` and as a `Package.lock`, and each of its lines as a path, an address and a version, as `dump packages` does.
`loads.wyv` reads a program with all that it imports, as `dump loads` does. It is given the folder with the library's texts first, too.
`joined.wyv` prints the one module that a program with all its files makes, and what its constants come to, as `dump joined` does.

## The passes

After the parser about forty passes make a program simpler, one after the other (`settled` and `unfolded` in `flatten.rt`). Each is written and compared by itself, so
they can be written in any order, and by several people: `dump stage PASS,PASS… FOLDER FILE…` writes down each program as it was before and after a pass, the pass in Wyve
is run on what was before, and has to make of it what is after, down to the mistakes. `surfaced` looks names up in a second program, which is written down behind the first. [`scripts/stages.wyv`](scripts/stages.wyv) does that with all programs, with the small ones in
`small.txt`, which the tests once gave to the compiler ([`scripts/collect.wyv`](scripts/collect.wyv)), with those in `aimed.txt` and other files `aimed-….txt`, which are written for the passes, and with those with a word changed. A pass that none of them is changed by has not been compared, and that is an error.

To write one:

1. Say on #512 which one you take. Its name is the one in [`stages.rt`](https://github.com/wyve-lang/wyve/blob/rattle-last/rattle/dump/stages.rt).
2. Write `passes/Name.wyv`, with `+ (void)run:(Flat *)p`. It imports no other pass: what two of them need is in a file of its own beside `passes`, and [`scripts/rooms.wyv`](scripts/rooms.wyv) holds them to that. Add it to `Stage` in [`stage.wyv`](stage.wyv), in the order of the names, so that two of these do not conflict.
   [`Computed.wyv`](passes/Computed.wyv) is one that works on declarations, [`Called.wyv`](passes/Called.wyv) one on statements, and
   [`Aliased.wyv`](passes/Aliased.wyv) one that has to know the variables.
3. An `Expr` or a `Stmt` is in several places at once: make a new one instead of changing it (`[Walk copy:s]`, `[Ways rebuilt:e parts:parts]`).
   A mistake is told by `[p wrong:… line:…]`, and the first one counts.
4. Put programs that the pass changes into `aimed-name.txt`, and one for each mistake that it tells of.
5. `wyvec exe selfhost/stage.wyv -o stage && wyvec exe selfhost/scripts/stages.wyv -o stages && ./stages stage dump 1 3000 name`

Shared by several passes are [`Walk.wyv`](Walk.wyv), [`Ways.wyv`](Ways.wyv), [`Scope.wyv`](Scope.wyv), [`Holds.wyv`](Holds.wyv) and [`Subscripts.wyv`](Subscripts.wyv).


## The type check

`dump typed` writes down what the check gets, the program after all passes, and what each function becomes. [`funs.wyv`](funs.wyv) reads that into [`Typed.wyv`](Typed.wyv) and writes it again, and
[`scripts/funs.wyv`](scripts/funs.wyv) holds it against what was there. [`Ready.wyv`](Ready.wyv) is what comes before the types of a method: whether its contracts name what is there, its constants, its arrays, and
whether it is a kernel. `funs.wyv` writes what that works out in place of what it read. To write the next part, do the same: work it out from the program, and write that.
Its programs are in `aimed-ready.txt`.

[`Visible.wyv`](Visible.wyv) is what is in reach at a place in a function, [`Context.wyv`](Context.wyv) what else is known there, [`Valued.wyv`](Valued.wyv) makes
typed values of expressions, [`Handover.wyv`](Handover.wyv) takes the arguments of a call step by step to what the callee gets, [`Functions.wyv`](Functions.wyv) goes through the statements,
and [`Looping.wyv`](Looping.wyv) has loops, blocks, pools, the arrays at the top, and what is asked of the function as a whole. What is not written yet sets `later`, and that function is left out
of the comparison:
[`Kernels.wyv`](Kernels.wyv) is the check of kernels, which have no types to find: `mayRun` decides, and `explain` says why not. [`Matrix.wyv`](Matrix.wyv) knows the loops for a matrix unit.

[`Emitted.wyv`](Emitted.wyv) writes the text of a checked function for LLVM, before the optimizer: what `flow.rt` and the first half of `emit.rt` do. [`scripts/funs.wyv`](scripts/funs.wyv) holds that against
`<n>.typed.text`. [`EmittedKernel.wyv`](EmittedKernel.wyv) does the same for kernels. [`EmittedScan.wyv`](EmittedScan.wyv) writes searches on vectors, as `emit_scan.rt` does. [`Waiting.wyv`](Waiting.wyv) cuts tasks where they wait. [`Products.wyv`](Products.wyv) has what is done for products of matrices, and [`EmittedProducts.wyv`](EmittedProducts.wyv) spells it for vectors and for a matrix unit. They leave out what `wyvec why` tells. What changes the text in `emit.rt` changes it here, too.

[`Assembled.wyv`](Assembled.wyv) puts the text of a module together, with what it needs of the parts of the language that are written in LLVM's words, and [`Cutting.wyv`](Cutting.wyv) cuts a
program into pieces for several clangs. `dump module` writes both down for whole programs, and [`scripts/whole.wyv`](scripts/whole.wyv) holds [`whole.wyv`](whole.wyv) against that. There is no WebAssembly and no
bare processor yet, and a piece with something that `Emitted.wyv` leaves out is left out as a whole.

    rattle/dump typed <folder> <file>…            what the check gets and what comes of it, for each program
    wyvec exe selfhost/scripts/funs.wyv -o functions
    ./functions funs dump                         holds the check in Wyve against that, for all programs and some made at random
    rattle/dump module <folder> <file>…           whole programs before the optimizer, and the text of their pieces
    wyvec exe selfhost/scripts/whole.wyv -o compare
    ./compare whole dump                          holds that text in Wyve against the one in Rattle
    ./compare whole dump wyvec by-rattle          and that of `wyvec.wyv`, from the files on; some programs are made by both and run

[`Proved.wyv`](Proved.wyv) is the last check, of a whole program: every access is checked against the length that the caller vouches for, and every call is allowed. A program that has come so far has nothing
wrong in it, so `dump proved` changes one thing in some of its functions, and [`scripts/last.wyv`](scripts/last.wyv) asks both about these, too.

After that a program is one [`Linked`](Linked.wyv), all that has a symbol. [`Unused.wyv`](Unused.wyv) leaves out what is passed and never read, [`Alone.wyv`](Alone.wyv) finds the arrays that
have one name only, [`Threads.wyv`](Threads.wyv) shows that the rounds of a parallel loop do not meet, and [`Wide.wyv`](Wide.wyv) is for machines with 32 bits. The same script compares these, too.

## The optimizer

[`Rounds.wyv`](Rounds.wyv) looks at each loop and asks who takes it. [`Halves.wyv`](Halves.wyv), [`Carried.wyv`](Carried.wyv), [`Freed.wyv`](Freed.wyv) and [`Smalls.wyv`](Smalls.wyv) take some, and the sweeps the rest: these write a loop over
arrays so that nothing in its rounds can stop the program, and LLVM can do several at once.

- [`Sweep.wyv`](Sweep.wyv) has what is known of a loop, and makes a round of it that cannot stop.
- [`Sweeping.wyv`](Sweeping.wyv) has the loops: what is asked before one, and how sums, searches, and loops that go down or by two are written.
- [`Bounding.wyv`](Bounding.wyv) is for places that are asked about once, as the largest they can be is known.
- [`Nests.wyv`](Nests.wyv) is for rows: short ones that are added up, and those that are nothing but one long row. [`Placed.wyv`](Placed.wyv) finds where the largest number is.
  [`RowSums.wyv`](RowSums.wyv) is for tables on Arm, whose rows are added up by one function.
- [`Packing.wyv`](Packing.wyv) takes sixteen rounds at a time by a function whose name says what it does, as `wyve_packed_x0_x1_add`. [`Worded.wyv`](Worded.wyv) finds the words, and
  [`EmittedPacked.wyv`](EmittedPacked.wyv) and [`EmittedPlaces.wyv`](EmittedPlaces.wyv) write the functions.
- [`Signs.wyv`](Signs.wyv) comes last: a place that a number with a sign says is asked about once.

[`scripts/swept.wyv`](scripts/swept.wyv) holds each of these ways against `sweep.rt`, loop by loop, on the programs of the repository and on some made at random by [`Rows.wyv`](scripts/Rows.wyv):

    wyvec exe selfhost/swept.wyv -o swept
    wyvec exe selfhost/scripts/swept.wyv -o compare
    ./compare swept dump 4000

## The whole way

[`wyvec.wyv`](wyvec.wyv) goes from the files to the checked functions, and needs nothing from Rattle but the texts of the library in `selfhost/sources`. [`Parsed.wyv`](Parsed.wyv) makes the
program for the passes of what the parser gave, [`Chain.wyv`](Chain.wyv) runs them in their order, and [`Overall.wyv`](Overall.wyv) checks all methods of the program, and of the library's those that
are called. As in Rattle it first reads only what the program names of the library, and all of it if there is a mistake.

A method with an `@autoreleasepool` needs a name that no other method has: whoever calls one by that name counts as calling a pool, and may not do so in the condition of a loop.

    rattle/dump checked <file>…                   what comes of each function, or the mistakes
    wyvec selfhost/sources <file>…         the same, from `wyvec.wyv`
    rattle/dump said <file>…                      only what is wrong, as `wyvec check` prints it
    wyvec selfhost/sources --said <file>…  the same, by `Said.wyv`
    wyvec selfhost/sources --ir=mac-arm <file>     the text for LLVM, of which `clang` makes a program; also mac-x86, linux-arm, linux-x86
    ./functions funs dump wyvec                   holds them against each other as well

With `--said` and `--ir` a program that asks `@available` is looked at for each CPU on which it differs: [`Machines.wyv`](Machines.wyv) says which these are, and whether a method does the same there. For that both versions go through [`Facts.wyv`](Facts.wyv), the first step of the optimizer. [`Rounds.wyv`](Rounds.wyv) is the rest of `opt.rt`, with `bits.rt`, and [`Spans.wyv`](Spans.wyv) is `range.rt`. `--ir` uses all of it, and [`Opening.wyv`](Opening.wyv), which is `opened` in `parallel.rt`. `scripts/last.wyv` holds each against Rattle, `Rounds.wyv` against `improved` in `opt.rt`.

The notes of a mistake are in one string, one below the other. Its code, `WVN050` and the like, is next to it. [`Said.wyv`](Said.wyv) makes the text of both, with the names as the program has them.

## `wyvec` itself

[`main.wyv`](main.wyv) is the program with its commands, in [`Commands.wyv`](Commands.wyv). 

    wyvec run selfhost/scripts/build.wyv --release -- <wyvec> <out>     builds it in one file, by any `wyvec` that can
    wyvec run selfhost/scripts/itself.wyv --release -- <wyvec>          it compiles itself, and the result does so again: both have to be the same

In the repository the program has none of the library's texts: [`TextsInside.wyv`](TextsInside.wyv) says so, and `WYVE_SOURCES` or a folder `sources` beside the
program has to have them. `build.wyv` writes them into a copy of that file, so that the finished `wyvec` needs no folder.
