"""Makes small.txt: programs that test.py gave to the compiler, without those that are nearly the same as others.

    python3 selfhost/collect.py FOLDER        with the programs, as a script in the place of wyvec (WYVEC=…) can keep them
"""
import re, sys
from pathlib import Path

seen, kept = set(), []
# the short ones first: what a long one has that is new is in few of them
for t in sorted({f.read_text(errors="replace") for f in Path(sys.argv[1]).glob("*.wyv")}, key=lambda t: (len(t), t)):
    if '#import "' in t or len(t) > 4000 or "////////" in t: continue
    words = re.findall(r"\w+|\S", t); three = set(zip(words, words[1:], words[2:])); new = three - seen
    if len(new) >= 4: kept.append(t.rstrip("\n")); seen |= three
(Path(__file__).parent / "small.txt").write_text("\n//////// \n".join(kept) + "\n")
print(f"{len(kept)} programs, {sum(map(len, kept))} bytes")
