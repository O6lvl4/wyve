#!/usr/bin/env python3
"""Rewrites .wyv files to the names without `WYV`: python3 tools/drop_prefix.py <file or folder> …

`WYVString` becomes `String`, `WYVLog` becomes `Log`, and so on, in code and comments. Texts in `@"…"` stay as they are.
`typedef WYV_ENUM(int, Color) { … };` becomes `typedef enum : int { … } Color;`, and the WYV_ASSUME_NONNULL lines go."""
import re
import sys
from pathlib import Path

NAMES = ("String Array MutableArray Dictionary MutableDictionary Integer UInteger Int32 Int64 UInt64 Byte Struct Log Print "
         "File Input ProcessInfo Bits Math").split()
WORD = re.compile(rf"\bWYV({'|'.join(NAMES)})\b")
TEXT = re.compile(r'"(?:\\.|[^"\\\n])*"' + r"|'(?:\\.|[^'\\\n])'")
ENUM = re.compile(r"\btypedef\s+WYV_ENUM\(\s*int\s*,\s*(\w+)\s*\)\s*(\{[^{}]*\})")


def rewrite(source: str) -> str:
    source = re.sub(r"^[ \t]*WYV_ASSUME_NONNULL_(?:BEGIN|END)[ \t]*\n", "", source, flags=re.M)
    source = ENUM.sub(r"typedef enum : int \2 \1", source)
    out, at = [], 0
    for text in TEXT.finditer(source):
        out += [WORD.sub(r"\1", source[at:text.start()]), text[0]]
        at = text.end()
    return "".join(out) + WORD.sub(r"\1", source[at:])


def clashes(sources: list[str]) -> list[str]:
    """The names that were both a type of the program and, with `WYV`, one of the language's."""
    own = {n for s in sources for n in re.findall(r"@interface\s+(\w+)|\}\s*(\w+)\s*;", s) for n in n if n}
    return sorted(n for n in NAMES if n in own and any(re.search(rf"\bWYV{n}\b", s) for s in sources))


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    files = [f for given in map(Path, sys.argv[1:]) for f in (sorted(given.rglob("*.wyv")) if given.is_dir() else [given])]
    sources = [f.read_text() for f in files]
    if both := clashes(sources):
        print(f"nothing is changed: these files have types of their own called {', '.join(both)}, and use the language's too.")
        print("Give your own other names first.")
        return 1
    for file, old in zip(files, sources):
        new = rewrite(old)
        if new != old:
            file.write_text(new)
            print(f"rewritten: {file}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
