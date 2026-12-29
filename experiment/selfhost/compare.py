#!/usr/bin/env python3
"""Hold lexer.wyv against the lexer of wyvec, which is in Lean: every .wyv file of the repository,
and texts put together at random from pieces that are easy to get wrong.

    python3 experiment/selfhost/compare.py [how many random texts] [seed]"""
import concurrent.futures as cf, random, subprocess, sys, tempfile
from pathlib import Path

HERE, ROOT = Path(__file__).resolve().parent, Path(__file__).resolve().parents[2]
WYVEC = ROOT / "lean/.lake/build/bin/wyvec"
PIECES = ["_Nonnull", "__nullable", "WYV_ASSUME_NONNULL_END", "nonnull", "nullable", "(nonnull ", "instancetype", "(instancetype)", "- (id)init", "+ (id)init", "-(id)f", "WYVString *", "const", "@implementation B ", "int", "usize", "self", "_x1", "e5", "f", "x", "YES", "@", "@YES", "@1", "@1a", "@interface", "@[", "@{", '@"', '"', "'", "''", "'a'", "'é'", "'あ'",
          r"'\n'", r"'\''", r"'\q'", r"'\é'", "'\\'", "\\", r"\n", r"\"", r"\é", '@"a b"', '@"é\\t"', '@""', "é", "波", "😀", "$", "`", "\n", "\n\n", " ", "  ", "\t", "\r\n",
          "#pragma mark", "#pragma mark - a", "#pragma  mark b\n", "#pragma markx", "#pragma", "//", "/*", "*/", "/", "*", "/**/", "/* a\nb */", "// c\n", "#", "#import", '#import "a.wyv"', '#import ""', '#import"b"', "#x", "#import \"c", ".", "..", "?", ":", ";", ",",
          "0", "00", "007", "08", "0179", "01777777777777777777777", "02000000000000000000000", "0.5F", "1F", ".5e3", ".5f", "@\"a\" @\"b\"", "1", "12", "0x", "0X1f", "0xg", "0xffffffffffffffff", "0x10000000000000000", "0x00000000000000000001", "18446744073709551615", "18446744073709551616",
          "00099999999999999999999", "1.", ".5", "1.5", "1.5f", "1f", "1e5", "1e", "1e+", "1E-3f", "1e400", "1e39f", "1e-400", "1.2.3", "3.4028235e38f", "3.4028236e38f", "1x", "1.5fx", "1u", "7UL", "3ull", "2lul", "2luL", "9uu", "5lll", "017L", "0xffuL", "0x1ulx", "0xul", "1.5u", "2e3L", "L", "@(", "@'a'", "@2x", "@NOT", "#define", "#if", "#ifdef", "#else", "#endif", "#iff",
          *"+-*/%<>=(){}[];,:&|^!~.?", "++", "--", "<<=", ">>", "&&", "||", "^=", "!=", "==", "=="]

def number(r):
    """Anything that reads as a number with a point."""
    digits = "".join(r.choice("0123456789") for _ in range(r.randint(1, r.choice([3, 9, 20, 40]))))
    cut = r.randint(1, len(digits))
    return digits[:cut] + "." + digits[cut:] + r.choice(["", f"e{r.randint(-330, 310)}", f"e{r.randint(-46, 39)}"]) + r.choice(["", "f"])

def main():
    n, seed = int(sys.argv[1]) if len(sys.argv) > 1 else 3000, int(sys.argv[2]) if len(sys.argv) > 2 else 1
    r = random.Random(seed)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); texts = []
        subprocess.run([WYVEC, "exe", HERE / "tokens.wyv", "-o", d / "lexer"], check=True)
        for f in sorted(p for top in ("lean/tests", "examples", "bench", "experiment") for p in (ROOT / top).rglob("*.wyv")): texts.append((str(f.relative_to(ROOT)), f.read_bytes()))
        files = len(texts)
        for i in range(n):
            t = "".join(r.choice(PIECES) + r.choice(["", "", " "]) for _ in range(r.randint(1, 9))) if i % 3 else " ".join(number(r) for _ in range(20))
            texts.append((f"random {i}", t.encode()))
        for i, (_, t) in enumerate(texts): (d / f"{i}.wyv").write_bytes(t)
        (d / "list").write_text("".join(f"{d}/{i}.wyv\n" for i in range(len(texts))))
        subprocess.run(["lake", "env", "lean", "--run", HERE / "Dump.lean", d / "list"], check=True, cwd=ROOT / "lean")
        def one(i):
            p = subprocess.run([d / "lexer", d / f"{i}.wyv"], capture_output=True, timeout=20)
            return p.returncode, p.stdout.decode(errors="replace").splitlines(), (d / f"{i}.wyv.lean").read_bytes().decode(errors="replace").splitlines()
        bad = tokens = mistakes = 0
        with cf.ThreadPoolExecutor(8) as pool: got = list(pool.map(one, range(len(texts))))
        for (name, text), (code, wyve, lean) in zip(texts, got):
            wrong = " error " in lean[-1] and lean[-1].split(" ")[1] == "error"
            mistakes += wrong; tokens += len(lean)
            # Lean says only the mistake; lexer.wyv prints the tokens before it, too
            if (wyve[-1:] if wrong else wyve) == lean and code == wrong: continue
            bad += 1
            if bad <= 12:
                at = next((k for k, (a, b) in enumerate(zip(wyve, lean)) if a != b), min(len(wyve), len(lean))) if not wrong else -1
                print(f"{name}: {text[:120]!r}\n  wyve ({code}): {wyve[at:][:1]}\n  lean:     {lean[at:][:1]}")
        print(f"{files} files and {n} random texts: {tokens} tokens, {mistakes} with a mistake in them, {bad} differ")
        sys.exit(bad > 0)

if __name__ == "__main__": main()
