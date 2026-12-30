#!/usr/bin/env python3
"""Hold clang's output for a kernel against the IR wyvec gave it, for chosen lengths.

    python3 experiment/tv/tv.py examples/saxpy.wyv [--n 0,1,33,67] [--broken]
    python3 experiment/tv/tv.py DIR      # what `wyvec evidence f.wyv -o DIR` wrote

Two checks for each length n, both on the whole function, loops and remainder included:
  ir    wyvec's IR  ->  clang -O2's IR
  obj   wyvec's IR  ->  the machine code in the object file, lifted by arm-tv
Given a DIR, the object is the very kernels.o in it, and DIR/validation.json gets the results.
Float operations are replaced on every side by bit operations on 32-bit words. Exact floats
are too much for the solver. README.md says what that leaves unchecked.
--exact 1,3 checks these lengths once more with floats as they are, rounding and all. The solver often gives up, which
says nothing. Lengths for which nothing is computed are left out: a stencil takes 3.
--broken damages clang's output on purpose; every damaged version must be refused."""
import argparse, concurrent.futures as cf, hashlib, json, os, re, struct, subprocess, sys, tempfile, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WYVEC = os.environ.get("WYVEC", ROOT / "build/wyvec")
CLANG = os.environ.get("WYVE_CLANG", "clang")
IMAGE = os.environ.get("WYVE_TV_IMAGE", "wyve-tv")
TARGET = 'target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"\n' \
         'target triple = "aarch64-unknown-linux-gnu"\n'

class Unsupported(Exception): pass

def sha(f): return hashlib.sha256(Path(f).read_bytes()).hexdigest()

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

SIGN = -(1 << 31)

def standins(text):
    """float -> i32, and each operation by one of bits:
        fadd a b    ~(a & b)            fmul a b    ~(a | b)
        fneg a      a ^ sign            fsub a b    fadd a (fneg b), which it also is for floats
        fma a b c   ~((a | b) & c)      so it differs from fadd (fmul a b) c, which rounds twice
    What commutes for floats commutes here. Nothing is associative, so another order shows.
    Of two operands that commute, one that is the same in every lap goes last: the meaning is
    unchanged, and the solver need not find out that a * x is x * a."""
    out, fixed = [], set(re.findall(r"\bfloat (%[\w.]+)(?=[,)])", text.split("{")[0]))
    still = lambda v: v in fixed or "broadcast.splat" in v or not v.startswith("%")
    order = lambda a, b: (b, a) if still(a) and not still(b) else (a, b)
    for i, l in enumerate(fold(text).split("\n")):
        k = lambda ty, v: str(v) if ty == "float" else f"splat (i32 {v})"
        nand = lambda r, ty, a, b, op="and": [f"  %op{i} = {op} {ty} {a}, {b}", f"  {r} = xor {ty} %op{i}, {k(ty, -1)}"]
        l = re.sub(r"^(\s*%\S+ = )(?:tail )?call (\S+|<\d+ x float>) @llvm\.fma\.\w+\((.*?)\)(?: #\d+)?$",
                   lambda m: f"{m[1]}fma {m[2]} " + m[3].replace(m[2] + " ", "", 3), l)
        m = re.match(r"\s*(%\S+) = f(add|sub|mul|neg|ma) (float|<\d+ x float>) (.*)$", l)
        if not m: out.append(l); continue
        res, op, ty = m[1], m[2], m[3]
        args = re.split(r", (?![^<(]*[>)])", m[4])
        if len(args) != {"neg": 1, "ma": 3}.get(op, 2): raise Unsupported(l.strip())
        if op == "neg": out.append(f"  {res} = xor {ty} {args[0]}, {k(ty, SIGN)}")
        elif op == "add": out += nand(res, ty, *order(*args))
        elif op == "mul": out += nand(res, ty, *order(*args), op="or")
        elif op == "sub": out += [f"  %neg{i} = xor {ty} {args[1]}, {k(ty, SIGN)}", *nand(res, ty, args[0], f"%neg{i}")]
        else: out += [f"  %mul{i} = or {ty} {', '.join(order(*args[:2]))}", *nand(res, ty, f"%mul{i}", args[2])]
    text = "\n".join(out)
    if m := re.search(r"= (f[a-z]+|(?:tail )?call|[su]itofp) .*", text): raise Unsupported(m[0][2:])
    text = re.sub(rf"(?<![\w.])(?:{NUM})", lambda m: str(bits(m[0])), text)
    return re.sub(r"\bfloat\b", "i32", text)

def kernels(text):
    """name -> the text of its definition alone"""
    return {m[1]: m[0] for m in re.finditer(r"^define [^@\n]*@([\w.]+)\(.*?^\}\n", text, re.S | re.M)}

class Fn:
    def __init__(self, text):
        text = re.sub(r" captures\(\w+\)", "", text)
        m = re.search(r"^define void @(\S+)\((.*?)\)[^{\n]*\{\n(.*?)^\}", text, re.S | re.M)
        self.name, self.body = m[1], m[3]
        self.params = [(p.split()[0], p.split()[-1]) for p in m[2].split(", ")]
        if sum(t == "i64" for t, _ in self.params) != 1: raise Unsupported("anything but one WYVUInteger parameter")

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

LLVM = "/usr/lib/llvm-24/bin/"

def functions(symbols, listing):
    """name -> [(address, word, instruction)], from llvm-nm and llvm-objdump -d -r"""
    prefix = "_" if "file format mach-o" in listing else ""
    starts = {int(a, 16): n for a, n in re.findall(rf"^([0-9a-f]+) [Tt] {prefix}([A-Za-z]\S*)$", symbols, re.M) if n != "ltmp0"}
    out, cur = {}, None
    for l in listing.split("\n"):
        if m := re.match(r"\s*([0-9a-f]+): ([0-9a-f]{8})\s+(\S.*)$", l):
            at = int(m[1], 16)
            if at in starts: cur = out.setdefault(starts[at], [])
            if cur is not None: cur.append((at, m[2], re.split(";|//", m[3])[0].rstrip()))
        elif cur is not None and re.search(r"_RELOC_|R_AARCH64_", l): cur.append((None, None, l.strip()))
    return out

def assembly(name, code):
    """The listing as assembler source: labels for addresses, immediates in decimal, and Apple's
    spelling (`fadd.4s v0, v1, v2`) for operations on floats, whatever the listing uses."""
    for at, _, l in code:
        if at is None: raise Unsupported("code that refers outside itself: " + l)
    here, targets, lines = {at for at, _, _ in code}, set(), []
    def label(m):
        at = int(m[1], 16)
        if at not in here: raise Unsupported("a jump out of the function")
        targets.add(at); return f".LBB0_{at:x}"
    for at, _, l in code:
        l = re.sub(r"\b0x([0-9a-f]+) <[^>]*>", label, l)
        if m := re.match(r"(f(?:add|sub|mul|mla|neg))\t(v\d+\.4s.*)$", l):
            l = f"{m[1]}.4s\t" + re.sub(r"\.s\[", "[", m[2].replace(".4s", ""))
        lines.append((at, "\t" + re.sub(r"#(-?)0x([0-9a-f]+)", lambda m: f"#{m[1]}{int(m[2], 16)}", l)))
    body = "\n".join((f".LBB0_{at:x}:\n" if at in targets else "") + l for at, l in lines)
    return f"\t.text\n\t.globl\t{name}\n\t.p2align\t2\n\t.type\t{name},@function\n{name}:\n{body}\n" \
           f".Lend:\n\t.size\t{name}, .Lend-{name}\n"

def standins_asm(asm):
    """The same bit operations, with one register that the function leaves alone to work in."""
    used = {int(r) for r in re.findall(r"\b[vqdsb](\d+)\b", asm)}
    spare = next((r for r in [*range(16, 32), *range(8)] if r not in used), None)
    if spare is None:  # borrow one that belongs to the caller, and give it back at every return
        spare = next((r for r in range(8, 16) if r not in used), None)
        hold = next((r for r in range(9, 18) if not re.search(rf"\b[xw]{r}\b", asm)), None)
        if spare is None or hold is None: raise Unsupported("no spare register")
        asm = re.sub(r"^(\w+:)$", rf"\1\n\tfmov\tx{hold}, d{spare}", asm, count=1, flags=re.M)
        asm = re.sub(r"^\tret$", f"\tfmov\td{spare}, x{hold}\n\tret", asm, flags=re.M)
    out = []
    for l in asm.split("\n"):
        m = re.match(r"\tf(add|sub|mul|mla|neg|madd)(\.4s)?\t([vs]\d+(?:, [vs]\d+)+)(?:\[(\d)\])?$", l)
        if not m:
            if re.match(r"\tf(?!mov\b)", l): raise Unsupported(l.strip())
            out.append(l); continue
        op, vec, regs, lane = m[1], m[2], [int(r[1:]) for r in m[3].split(", ")], m[4]
        if (vec is None) != (m[3][0] == "s") or (lane and op not in ("mul", "mla")) or (op == "mla" and not vec): raise Unsupported(l.strip())
        w, d = ("16b" if vec else "8b"), regs[0]
        o = lambda f, *r: out.append(f"\t{f}\t" + ", ".join(f"v{x}.{w}" for x in r))
        if lane: out.append(f"\tdup\tv{spare}.4s, v{regs[2]}.s[{lane}]"); regs[2] = spare
        if op in ("sub", "neg"):
            out.append(f"\tmovi\tv{spare}.4s, #128, lsl #24"); o("eor", spare, regs[-1], spare)
        if op == "add": o("and", *regs)
        elif op == "mul": o("orr", *regs)
        elif op == "sub": o("and", d, regs[1], spare)
        elif op == "mla": o("orr", spare, regs[1], regs[2]); o("and", d, d, spare)
        elif op == "madd": o("orr", spare, regs[1], regs[2]); o("and", d, regs[3], spare)
        if op == "neg": o("mov", d, spare)
        else: o("mvn", d, d)
        if not vec: out.append(f"\tfmov\ts{d}, s{d}")  # clears the rest of the register, as the original does
    return "\n".join(out)

# --- damage ------------------------------------------------------------------

def damaged(text, asm):
    """clang's output with one thing wrong in it. (what, text)"""
    rules = [("a store left out", r"^\s*st[pr]\t(?!d).*\n", ""), ("a store 16 bytes off", r"(st[pr]\t[qs].*, #)(-?\d+)(\])", lambda m: f"{m[1]}{int(m[2]) + 16}{m[3]}"),
             ("fadd for fmul", r"\tfmul(\.4s\tv\d+, v\d+, v\d+$|\ts)", r"\tfadd\1"), ("vector loop steps too far", r"(add\tx\d+, x\d+, #)128", r"\g<1>144"),
             ("remainder entered wrongly", r"b\.eq\t", "b.ne\t"), ("length test one too low", r"(cmp\tx\d+, #)(8|16|32)$", lambda m: f"{m[1]}{int(m[2]) - 1}"),
             ("subtraction the wrong way round", r"(\tfsub\S*\t\w+, )(\w+), (\w+)$", r"\1\3, \2"), ("fma rounded twice", r"\tfmla\.4s\t(v\d+), (v\d+), (v\d+)$", r"\tfmul.4s\t\2, \2, \3\n\tfadd.4s\t\1, \1, \2")] if asm else \
            [("a store left out", r"^\s*store <\d+ x float>.*\n", ""), ("a load 4 bytes off", r"(getelementptr[^\n]* i8, ptr %\S+, i64 )(\d+)", lambda m: f"{m[1]}{int(m[2]) + 4}"),
             ("fadd for fmul", r"= fmul <", "= fadd <"), ("vector loop steps too far", r"(%index\.next = add nuw i64 %index, )(\d+)", lambda m: f"{m[1]}{2 * int(m[2])}"),
             ("a sum in another order", r"(%(\d+) = fadd <\d+ x float> %\S+, )(%\S+)((?:\n.*)*?\n.*fadd <\d+ x float> %\2, )(%\S+)", r"\1\5\4\3"),
             ("remainder left out", r"br i1 %cmp\.n, label", "br i1 true, label"),
             ("remainder starts late", r"(%\.n0|%\.a0) = add nuw i64 (%\S+), 1", r"\1 = add nuw i64 \2, 2"),
             ("subtraction the wrong way round", r"(= fsub \S+ x float> )(%\S+), (%\S+)", r"\1\3, \2"),
             ("fma rounded twice", r"(%\S+) = (?:tail )?call (<\d+ x float>) @llvm\.fma\.\w+\(\2 (%\S+), \2 (%\S+), \2 (%\S+)\)", r"%twice = fmul \2 \3, \4\n  \1 = fadd \2 %twice, \5")]
    for what, old, new in rules:
        t = re.sub(old, new, text, count=1, flags=re.M)
        if t != text: yield what, t

WRONG = "every sum and product another"

def all_wrong(text, asm):
    """With other arithmetic everywhere. A length for which that passes too computes nothing, so it says nothing of rounding."""
    if asm: other = {"fadd": "fsub", "fsub": "fadd", "fmul": "fnmul", "fmadd": "fmsub"}; return re.sub(r"^\t(fadd|fsub|fmul|fmadd)(?=\ts)", lambda m: "\t" + other[m[1]], text, flags=re.M)
    text = re.sub(r"(@llvm\.fma\.f32\(float [^,]+, float [^,]+, float )[^)]+\)", r"\g<1>0.000000e+00)", text)
    other = {"fadd": "fsub", "fsub": "fadd", "fmul": "fadd"}; return re.sub(r"= (fadd|fsub|fmul) ", lambda m: f"= {other[m[1]]} ", text)

# --- checking ----------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("file"); ap.add_argument("--n", default="0,1,2,3,7,8,9,10,11,15,16,17,18,19,31,32,33,34,35,67"); ap.add_argument("--broken", action="store_true")
    ap.add_argument("--exact", default="", help="lengths to check with exact floats", metavar="N,.."); ap.add_argument("--exact-timeout", type=int, default=120)
    ap.add_argument("--jobs", type=int, default=4); ap.add_argument("--timeout", type=int, default=50, help="seconds for each check"); ap.add_argument("--keep", help="keep the files here")
    a = ap.parse_args(); lengths = [int(x) for x in a.n.split(",")]; exact = [int(x) for x in a.exact.split(",") if x]
    tmp = tempfile.TemporaryDirectory(); d = Path(a.keep or tmp.name).resolve(); d.mkdir(parents=True, exist_ok=True)
    flags, given = ["-O2", "-Wno-override-module"], Path(a.file)
    if given.is_dir():
        for f in ("kernels.ll", "kernels.o"): (d / f).write_bytes((given / f).read_bytes())
        said = json.loads((given / "evidence.json").read_text())
        for part, f in (("ir", "kernels.ll"), ("object", "kernels.o")):
            if said[part]["sha256"] != sha(d / f): sys.exit(f"{f} is not the one evidence.json speaks of")
    else:
        run(WYVEC, "build", a.file, "-o", d / "kernels.ll"); run(CLANG, *flags, "-c", "-o", d / "kernels.o", d / "kernels.ll")
    run(CLANG, *flags, "-S", "-emit-llvm", "-o", d / "opt.ll", d / "kernels.ll")
    text, opt = (kernels((d / f).read_text()) for f in ("kernels.ll", "opt.ll"))
    box = run("docker", "run", "-d", "--rm", "--memory", "6g", "-v", f"{d}:/w", IMAGE, "sleep", "3600").strip()
    inside = lambda *c: subprocess.run(["docker", "exec", "-w", "/w", box, *c], capture_output=True, text=True)

    def machine_code():
        """name -> assembler source, which must assemble back to the bytes in kernels.o"""
        nm, dis = inside(LLVM + "llvm-nm", "kernels.o"), inside(LLVM + "llvm-objdump", "-d", "-r", "kernels.o")
        if nm.returncode or dis.returncode: sys.exit("cannot read kernels.o:\n" + nm.stderr + dis.stderr)
        for name, code in functions(nm.stdout, dis.stdout).items():
            if name not in text: continue
            try: src = assembly(name, code)
            except Unsupported as e: yield name, e; continue
            (d / f"{name}.s").write_text(src)
            r = inside("bash", "-c", f"{LLVM}llvm-mc -triple=aarch64 -mattr=+all -filetype=obj {name}.s -o {name}.o && {LLVM}llvm-objdump -d {name}.o")
            words = re.findall(r"^\s*[0-9a-f]+: ([0-9a-f]{8})\s", r.stdout, re.M)
            same = not r.returncode and words == [w for _, w, _ in code]
            yield name, src if same else Unsupported("reading it back does not give the same bytes " + r.stderr[:200])

    def lift(tag, asm, kernel, words=True):
        """assembly -> IR, by arm-tv; for all lengths at once"""
        w = Fn(text[kernel]); (d / tag).mkdir(exist_ok=True)
        sig = ", ".join(f"{t} %p{i}" for i, (t, _) in enumerate(w.params))
        (d / tag / "in.ll").write_text(TARGET + f"define void @{w.name}({sig}) {{\n  ret void\n}}\n")
        (d / tag / "k.s").write_text(standins_asm(asm) if words else asm)
        r = inside("bash", "-c", f"cd {tag} && timeout {a.timeout} backend-tv --skip-verification --save-lifted-ir --optimize-tgt=sroa,dce --asm-input=k.s in.ll")
        f = d / tag / "in.lifted.ll"
        if not f.exists(): raise Unsupported("arm-tv could not lift it: " + (r.stdout + r.stderr)[-300:])
        # what the lifter wants to hold: false is undefined behaviour here, which the check refuses
        s = f.read_text().replace("@llvm.assert(", "@llvm.assume(")
        return Fn(s), "\n".join(re.findall(r"^declare .*?(?= #\d+$|$)", s, re.M))

    def check(name, n, src, tgt, asm_side, limit=a.timeout):
        base = re.sub(r"\W+", "_", f"{name}_{n}")
        (d / f"{base}.src.ll").write_text(src); (d / f"{base}.tgt.ll").write_text(tgt)
        t = time.time()
        r = inside("timeout", str(limit), "alive-tv", "--disable-undef-input", f"--smt-to={limit * 1000}",
                   f"--src-unroll={n + 2}", f"--tgt-unroll={n + 2}", *(["--tgt-is-asm"] if asm_side else []), f"{base}.src.ll", f"{base}.tgt.ll")
        o = r.stdout + r.stderr; (d / f"{base}.txt").write_text(o)
        why = (re.search(r"ERROR: .*", o) or re.search(r"error: .*", o) or [""])[0]
        v = "correct" if "1 correct transformations" in o else "refused" if "1 incorrect transformations" in o else "undecided"
        return name, n, v, why, time.time() - t

    try:
        jobs, skipped = [], []
        cases, objects = [], dict(machine_code())
        for k in text:
            try:
                f = Fn(standins(text[k])); src = {n: closed(f, n) for n in lengths}
                one = objects.get(k, Unsupported("not in kernels.o"))
                if isinstance(one, Unsupported): raise one
                cases += [(k, src, "ir", "clang's own", opt[k]), (k, src, "obj", "clang's own", one)]
                if a.broken: cases += [(k, src, s, w, t) for s, whole in (("ir", opt[k]), ("obj", one)) for w, t in damaged(whole, s == "obj")]
            except Unsupported as e: skipped.append((k, str(e)))
        for i, (k, src, side, what, t) in enumerate(cases):
            try:
                if side == "ir": f, extra = Fn(standins(t)), ""
                else: f, extra = lift(f"lift{i}", t, k)
                for n in lengths: jobs.append((f"{k} {side}: {what}", n, src[n], closed(f, n, side == "ir") + extra, side == "obj"))
            except Unsupported as e: skipped.append((f"{k} {side}: {what}", str(e)))
        for i, k in enumerate(text if exact else ()):
            for side, whole in (("exact-ir", opt.get(k)), ("exact-obj", objects.get(k))):
                if whole is None or isinstance(whole, Unsupported): skipped.append((f"{k} {side}", str(whole or "not there"))); continue
                wrong = all_wrong(whole, side == "exact-obj")
                if wrong == whole: continue   # nothing in it rounds
                for j, (what, t) in enumerate([("clang's own", whole), (WRONG, wrong)]):
                    try:
                        f, extra = (Fn(t), "") if side == "exact-ir" else lift(f"exact{i}-{j}", t, k, words=False)
                        for n in exact: jobs.append((f"{k} {side}: {what}", n, closed(Fn(text[k]), n, False), closed(f, n, False) + extra, side == "exact-obj", a.exact_timeout))
                    except Unsupported as e: skipped.append((f"{k} {side}: {what}", str(e)))
        with cf.ThreadPoolExecutor(a.jobs) as pool: done = list(pool.map(lambda j: check(*j), jobs))
    finally: subprocess.run(["docker", "rm", "-f", box], capture_output=True)

    idle = {(r[0].split(":")[0], r[1]) for r in done if r[0].endswith(WRONG) and r[2] == "correct"}
    for k, n in sorted(idle): print(f"     {k}: nothing is computed for n = {n}, so that is left out")
    done = [r for r in done if (r[0].split(":")[0], r[1]) not in idle]
    ok = all(" exact-" in k for k, _ in skipped)
    for name in dict.fromkeys(r[0] for r in done):
        rs = [r for r in done if r[0] == name]; by = lambda v: [str(r[1]) for r in rs if r[2] == v]
        # with exact floats the solver may give up, which says nothing
        good = (not by("refused") or not name.endswith("clang's own")) if " exact-" in name else len(by("correct")) == len(rs) if name.endswith("clang's own") else bool(by("refused"))
        ok &= good
        print(f"{'ok  ' if good else 'FAIL'} {name:52}" + "".join(f"  {v}: n = {', '.join(by(v))}" for v in ("correct", "refused", "undecided") if by(v)) + f"  ({max(r[4] for r in rs):.1f} s at most)")
        if not good:
            for w in sorted({r[3] for r in rs if r[3]}): print("       " + w)
    for name, why in skipped: print(f"FAIL {name:52}  not covered: {why}")
    if given.is_dir():
        verdicts = {}
        for name, n, v, _, _ in done:
            if not name.endswith("clang's own"): continue
            kernel, side = name.split(":")[0].rsplit(" ", 1)
            verdicts.setdefault(kernel, {}).setdefault(side, {}).setdefault(v, []).append(n)
        (given / "validation.json").write_text(json.dumps({
            "object": {"file": "kernels.o", "sha256": sha(d / "kernels.o")}, "ir": {"file": "kernels.ll", "sha256": sha(d / "kernels.ll")},
            "claim": "for these lengths and any contents of the arrays, the code loads, combines and stores the values the IR says",
            "not shown": ["other lengths", "floating-point rounding, but where it says `exact`: elsewhere operations are replaced by bit operations"],
            "assumed": ["@noalias", "arrays of exactly n elements"],
            "trusted": ["Alive2", "Z3", "arm-tv's reading of instructions", "LLVM's sroa and dce", "tv.py"],
            "kernels": verdicts, "not covered": dict(skipped)}, indent=1, ensure_ascii=False) + "\n")
    sys.exit(not ok)

if __name__ == "__main__": main()
