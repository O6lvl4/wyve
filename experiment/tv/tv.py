#!/usr/bin/env python3
"""Hold clang's output for a kernel against the IR wyvec gave it, for chosen lengths.

    python3 experiment/tv/tv.py examples/saxpy.wyv [--n 0,1,33,67] [--broken]

Two checks for each length n, both on the whole function, loops and remainder included:
  ir    wyvec's IR  ->  clang -O2's IR
  asm   wyvec's IR  ->  clang -O2's assembly, lifted by arm-tv
fadd and fmul are replaced on every side by NAND and NOR on 32-bit words. Exact floats are
too much for the solver. README.md says what that leaves unchecked.
--broken damages clang's output on purpose; every damaged version must be refused."""
import argparse, concurrent.futures as cf, os, re, struct, subprocess, sys, tempfile, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WYVEC = os.environ.get("WYVEC", ROOT / "lean/.lake/build/bin/wyvec")
CLANG = os.environ.get("WYVE_CLANG", "clang")
IMAGE = os.environ.get("WYVE_TV_IMAGE", "wyve-tv")
TARGET = 'target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"\n' \
         'target triple = "aarch64-unknown-linux-gnu"\n'

class Unsupported(Exception): pass

def run(*cmd):
    r = subprocess.run([str(c) for c in cmd], capture_output=True, text=True)
    if r.returncode: sys.exit(f"{cmd[0]} failed:\n{r.stdout}{r.stderr}")
    return r.stdout

# --- LLVM IR -----------------------------------------------------------------

def bits(lit):
    """A float literal of LLVM's (the bits of a double, or decimal) as a 32-bit word."""
    v = struct.unpack(">d", bytes.fromhex(lit[2:].zfill(16)))[0] if lit.startswith("0x") else float(lit)
    return struct.unpack(">I", struct.pack(">f", v))[0]

NUM = r"0x[0-9A-F]{16}|-?\d+\.\d+(?:e[+-]\d+)?"

def fold(text):
    """x / y of two literals, as wyvec prints 1.0f / 3.0f. Dividing doubles and rounding to
    float gives the correctly rounded quotient of floats."""
    val = lambda l: struct.unpack(">f", struct.pack(">I", bits(l)))[0]
    while m := re.search(rf"^\s*(%\S+) = fdiv float ({NUM}), ({NUM})\n", text, re.M):
        if not val(m[3]): raise Unsupported("a literal divided by zero")
        q = struct.pack(">d", struct.unpack(">f", struct.pack(">f", val(m[2]) / val(m[3])))[0]).hex().upper()
        text = re.sub(re.escape(m[1]) + r"(?![\w.])", "0x" + q, text.replace(m[0], ""))
    return text

def standins(text):
    """fadd -> NAND, fmul -> NOR, float -> i32. Both commute, as fadd and fmul do; neither is
    associative, so sums done in another order show."""
    out = []
    for i, l in enumerate(fold(text).split("\n")):
        if m := re.match(r"\s*(%\S+) = f(add|mul) (float|<\d+ x float>) (.*)$", l):
            ones = "-1" if m[3] == "float" else "splat (i32 -1)"
            out += [f"  %op{i} = {'and' if m[2] == 'add' else 'or'} {m[3]} {m[4]}", f"  {m[1]} = xor {m[3]} %op{i}, {ones}"]
        else: out.append(l)
    text = "\n".join(out)
    if m := re.search(r"= (f[a-z]+|call|[su]itofp) .*", text): raise Unsupported(m[0][2:])
    text = re.sub(rf"\b(?:{NUM})", lambda m: str(bits(m[0])), text)
    return re.sub(r"\bfloat\b", "i32", text)

class Fn:
    def __init__(self, text):
        text = re.sub(r" captures\(\w+\)", "", text)
        m = re.search(r"^define void @(\S+)\((.*?)\)[^{\n]*\{\n(.*?)^\}", text, re.S | re.M)
        self.name, self.body = m[1], m[3]
        self.params = [(p.split()[0], p.split()[-1]) for p in m[2].split(", ")]
        if sum(t == "i64" for t, _ in self.params) != 1: raise Unsupported("anything but one usize parameter")

def closed(fn, n, floats_as_words=True):
    """The function with its length fixed, and every pointer an array of exactly n elements.
    Arrays of their own are what @noalias promises; touching anything outside is an error."""
    body, glob, sig, pre = fn.body, "", [], ""
    for k, (ty, name) in enumerate(fn.params):
        use = re.escape(name) + r"(?![\w.])"
        if ty == "ptr":
            glob += f"@m{k} = external global [{n} x i32], align 4\n"; body = re.sub(use, f"@m{k}", body)
        elif ty == "i64": body = re.sub(use, str(n), body)
        else:
            sig.append(f"float %fp{k}")
            if floats_as_words: pre += f"  {name} = bitcast float %fp{k} to i32\n"
            else: body = re.sub(use, f"%fp{k}", body)
    body = re.sub(r", ![\w.]+ !\d+", "", body)
    first, rest = (body.split("\n", 1) if re.match(r"\S+:", body) else ("start:", body))
    return TARGET + glob + f"define void @k({', '.join(sig)}) {{\n{first}\n{pre}{rest}}}\n"

# --- assembly ----------------------------------------------------------------

def elf(asm, name):
    """Apple's directives and names, as the ELF assembler wants them."""
    out = []
    for l in asm.split("\n"):
        l = l.split(";")[0].rstrip()
        if not l or re.match(r"\s*\.(build_version|section|globl|p2align|subsections_via_symbols)", l): continue
        out.append(re.sub(r"\bLBB", ".LBB", l).replace(f"_{name}:", f"{name}:"))
    if any("@PAGE" in l for l in out): raise Unsupported("constants loaded from memory")
    return f"\t.text\n\t.globl\t{name}\n\t.p2align\t2\n\t.type\t{name},@function\n" + "\n".join(out) + \
           f"\n.Lend:\n\t.size\t{name}, .Lend-{name}\n"

def standins_asm(asm):
    used = {int(r) for r in re.findall(r"\b[vqds](\d+)\b", asm)}
    spare = next((r for r in [*range(16, 32), *range(8)] if r not in used), None)
    out = []
    for l in asm.split("\n"):
        op = lambda o: "and" if o == "add" else "orr"
        if m := re.match(r"\tf(add|mul)\.4s\tv(\d+), v(\d+), v(\d+)$", l):
            d, a, b = m[2], m[3], m[4]
            out += [f"\t{op(m[1])}\tv{d}.16b, v{a}.16b, v{b}.16b", f"\tmvn\tv{d}.16b, v{d}.16b"]
        elif m := re.match(r"\tfmul\.4s\tv(\d+), v(\d+), v(\d+)\[(\d)\]$", l):
            if spare is None: raise Unsupported("no spare register for a multiplication by element")
            d, a, b, i = m.groups()
            out += [f"\tdup\tv{spare}.4s, v{b}.s[{i}]", f"\torr\tv{d}.16b, v{a}.16b, v{spare}.16b", f"\tmvn\tv{d}.16b, v{d}.16b"]
        elif m := re.match(r"\tf(add|mul)\ts(\d+), s(\d+), s(\d+)$", l):  # clears the rest of the register, as fadd does
            d, a, b = m[2], m[3], m[4]
            out += [f"\t{op(m[1])}\tv{d}.8b, v{a}.8b, v{b}.8b", f"\tmvn\tv{d}.8b, v{d}.8b", f"\tfmov\ts{d}, s{d}"]
        elif re.match(r"\tf(?!mov\b)", l): raise Unsupported(l.strip())
        else: out.append(l)
    return "\n".join(out)

# --- damage ------------------------------------------------------------------

def damaged(text, asm):
    """clang's output with one thing wrong in it. (what, text)"""
    rules = [("a store left out", r"^\s*st[pr]\t(?!d).*\n", ""), ("a store 16 bytes off", r"(st[pr]\t[qs].*, #)(-?\d+)(\])", lambda m: f"{m[1]}{int(m[2]) + 16}{m[3]}"),
             ("fadd for fmul", r"\tfmul(\.4s\tv\d+, v\d+, v\d+$|\ts)", r"\tfadd\1"), ("vector loop steps too far", r"(add\tx\d+, x\d+, #)128", r"\g<1>144"),
             ("remainder entered wrongly", r"b\.eq\t", "b.ne\t"), ("length test one too low", r"(cmp\tx\d+, #)(32)", r"\g<1>31")] if asm else \
            [("a store left out", r"^\s*store <8 x float>.*\n", ""), ("a load 4 bytes off", r"(getelementptr[^\n]* i8, ptr %\d+, i64 )(\d+)", lambda m: f"{m[1]}{int(m[2]) + 4}"),
             ("fadd for fmul", r"= fmul <", "= fadd <"), ("vector loop steps too far", r"(%index\.next = add nuw i64 %index, )32", r"\g<1>64"),
             ("a sum in another order", r"(%(\d+) = fadd <8 x float> %\S+, )(%\S+)((?:\n.*)*?\n.*fadd <8 x float> %\2, )(%\S+)", r"\1\5\4\3"),
             ("remainder left out", r"br i1 %cmp\.n, label", "br i1 true, label"),
             ("remainder starts late", r"(%\.n0|%\.a0) = add nuw i64 (%\S+), 1", r"\1 = add nuw i64 \2, 2")]
    for what, old, new in rules:
        t = re.sub(old, new, text, count=1, flags=re.M)
        if t != text: yield what, t

# --- checking ----------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("file"); ap.add_argument("--n", default="0,1,2,3,31,32,33,34,35,67"); ap.add_argument("--broken", action="store_true")
    ap.add_argument("--jobs", type=int, default=4); ap.add_argument("--timeout", type=int, default=50, help="seconds for each check"); ap.add_argument("--keep", help="keep the files here")
    a = ap.parse_args(); lengths = [int(x) for x in a.n.split(",")]
    tmp = tempfile.TemporaryDirectory(); d = Path(a.keep or tmp.name).resolve(); d.mkdir(parents=True, exist_ok=True)
    run(WYVEC, "build", a.file, "-o", d / "k.ll")
    flags = ["-O2", "-Wno-override-module", "-S"]
    run(CLANG, *flags, "-emit-llvm", "-o", d / "opt.ll", d / "k.ll"); run(CLANG, *flags, "-o", d / "k.s", d / "k.ll")
    text, opt, asm = ((d / f).read_text() for f in ("k.ll", "opt.ll", "k.s"))
    if len(re.findall(r"^define ", text, re.M)) != 1: sys.exit("one kernel to a file, for now")
    box = run("docker", "run", "-d", "--rm", "--memory", "6g", "-v", f"{d}:/w", IMAGE, "sleep", "3600").strip()
    inside = lambda *c: subprocess.run(["docker", "exec", "-w", "/w", box, *c], capture_output=True, text=True)

    def lift(tag, asm):
        """assembly -> IR, by arm-tv; for all lengths at once"""
        w = Fn(text); (d / tag).mkdir(exist_ok=True)
        sig = ", ".join(f"{t} %p{i}" for i, (t, _) in enumerate(w.params))
        (d / tag / "in.ll").write_text(TARGET + f"define void @{w.name}({sig}) {{\n  ret void\n}}\n")
        (d / tag / "k.s").write_text(standins_asm(elf(asm, w.name)))
        r = inside("bash", "-c", f"cd {tag} && timeout {a.timeout} backend-tv --skip-verification --save-lifted-ir --optimize-tgt=sroa,dce --asm-input=k.s in.ll")
        f = d / tag / "in.lifted.ll"
        if not f.exists(): raise Unsupported("arm-tv could not lift it: " + (r.stdout + r.stderr)[-300:])
        # what the lifter wants to hold: false is undefined behaviour here, which the check refuses
        s = f.read_text().replace("@llvm.assert(", "@llvm.assume(")
        return Fn(s), "\n".join(re.findall(r"^declare .*?(?= #\d+$|$)", s, re.M))

    def check(name, n, src, tgt, asm_side):
        base = re.sub(r"\W+", "_", f"{name}_{n}")
        (d / f"{base}.src.ll").write_text(src); (d / f"{base}.tgt.ll").write_text(tgt)
        t = time.time()
        r = inside("timeout", str(a.timeout), "alive-tv", "--disable-undef-input", f"--smt-to={a.timeout * 1000}",
                   f"--src-unroll={n + 2}", f"--tgt-unroll={n + 2}", *(["--tgt-is-asm"] if asm_side else []), f"{base}.src.ll", f"{base}.tgt.ll")
        o = r.stdout + r.stderr; (d / f"{base}.txt").write_text(o)
        why = (re.search(r"ERROR: .*", o) or re.search(r"error: .*", o) or [""])[0]
        v = "correct" if "1 correct transformations" in o else "refused" if "1 incorrect transformations" in o else "undecided"
        return name, n, v, why, time.time() - t

    try:
        jobs, skipped = [], []
        src = {n: closed(Fn(standins(text)), n) for n in lengths}
        cases = [("ir", "clang's own", opt), ("asm", "clang's own", asm)]
        if a.broken: cases += [("ir", w, t) for w, t in damaged(opt, False)] + [("asm", w, t) for w, t in damaged(asm, True)]
        for i, (side, what, t) in enumerate(cases):
            try:
                if side == "ir": f, extra = Fn(standins(t)), ""
                else: f, extra = lift(f"lift{i}", t)
                for n in lengths: jobs.append((f"{side}: {what}", n, src[n], closed(f, n, side == "ir") + extra, side == "asm"))
            except Unsupported as e: skipped.append((f"{side}: {what}", str(e)))
        with cf.ThreadPoolExecutor(a.jobs) as pool: done = list(pool.map(lambda j: check(*j), jobs))
    except Unsupported as e: sys.exit(f"not covered: {e}")
    finally: subprocess.run(["docker", "rm", "-f", box], capture_output=True)

    ok = not skipped
    for name in dict.fromkeys(r[0] for r in done):
        rs = [r for r in done if r[0] == name]; by = lambda v: [str(r[1]) for r in rs if r[2] == v]
        good = len(by("correct")) == len(rs) if name.endswith("clang's own") else bool(by("refused"))
        ok &= good
        print(f"{'ok  ' if good else 'FAIL'} {name:36}" + "".join(f"  {v}: n = {', '.join(by(v))}" for v in ("correct", "refused", "undecided") if by(v)) + f"  ({max(r[4] for r in rs):.1f} s at most)")
        if not good:
            for w in sorted({r[3] for r in rs if r[3]}): print("       " + w)
    for name, why in skipped: print(f"FAIL {name:36}  not covered: {why}")
    sys.exit(not ok)

if __name__ == "__main__": main()
