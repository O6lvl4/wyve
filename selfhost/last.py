"""Holds the last check of functions, `Proved.wyv`, against `verify.rt`. `dump proved` writes down each program as it is when it is checked, and 60 of its
functions with one thing changed: a name for another one, a type, or something left out. For each both have to say the same three times: is every array used as what
it holds, do the fields of structs go to a call together, and is every access and every call allowed.

And it holds what is done after the check, `Unused.wyv`, `Alone.wyv`, `Threads.wyv` and `Wide.wyv`, against their counterparts: `dump after` writes down each
program, and three more with a few functions changed like that, and what each of these steps makes of it.

    wyvec exe selfhost/last.wyv -o last        and rattle/dump, built as rattle/wyvec is
    python3 selfhost/last.py last dump
"""
import random, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAST, DUMP = (str(Path(p).resolve()) for p in sys.argv[1:3])
EACH = 50

def parallel(seed):
    """A program with one parallel loop, whose rounds read and write at places that may be their own or not"""
    r = random.Random(seed); often = lambda x, *more: x if r.random() < .75 else r.choice(more); names, lines = [], []
    def place(j):
        k = r.choice(["2", "3", "4", "8"]); c = r.choice(["0", "1", "2", "3", "7"]); one = r.choice(["i", "i", f"(UInteger)(UInt32)i", *names]); q = r.random()
        if j and q < .6: return r.choice([f"{one} * w + {j}", f"{one} * w + {j}", f"{j} + w * {one}", f"{one} * {k} + {j}", f"{one} * h + {j}", f"{one} * w + {j} + {c}", f"{j} * w + {one}"])
        return often(r.choice([one, one, f"{one} + {c}", f"{one} * {k}", f"{one} * {k} + {c}", f"{c} + {k} * {one}", f"({one} + {c}) * {k}", f"{k} * {one} + {k} - {c}", f"({one} * {k} + 1) * 2"]),
                     f"{one} - {c}", c, "w", f"{one} * w", f"{one} * {one}", f"{one} * {k} + {one}", f"w - {one}", f"(UInteger)xs[{one}]", f"{one} % 4", f"{one} * 0", f"(UInteger)(int){one}", f"{one} * 1000003")
    def put(j=None):
        a = often(r.choice(["out", "out", "more"]), "xs"); return f"{a}[{place(j)}] {often('=', '+=')} {often(f'xs[{place(j)}]', '1', f'out[{place(j)}]', f'more[{place(j)}]', '[Calm twice:3]', '[Calm slow:4]')};"
    def some(deep):
        q = r.random()
        if q < .45 or deep == 0: return put()
        if q < .6: names.append(f"k{len(names)}"); return f"UInteger {names[-1]} = {place(None)};"
        if q < .7 and names: x = r.choice(names); return f"{often(f'if (xs[i] > 2) {{ {x} = {place(None)}; }}', f'if (xs[i] > 2) {{ {x} = {place(None)}; }} else {{ {x} = {place(None)}; }}', f'{x} += 1;')}"
        if q < .9: return f"for (UInteger j = {often('0', '1')}; j < {r.choice(['w', 'w', '3', '4', 'h', 'w + 1', 'i'])}; j++) {{ {put('j')} {put('j') if r.random() < .4 else ''} }}"
        return often(put(), "@autoreleasepool { " + put() + " }", 'Log(@"%zu", i);', "String *s = [NSString stringWithFormat:@\"%zu\", i]; out[i] = (int)s.length;", "[Calm fill:out count:n];", "int one[2]; one[0] = 1; out[i] = one[0];",
                     "MutableArray<int> *made = [MutableArray array]; [made addObject:1]; out[i] = made[0];", "return;", "[Parallel forCount:2 body:^(UInteger z) { }];")
    body = " ".join(some(2) for _ in range(r.randint(1, 3)))
    loop = f"[Parallel forCount:n body:^(UInteger i) {{ {body} }}];" if r.random() < .85 else f"out[0] = (int)[Parallel sumInt64Count:n body:^Int64(UInteger i) {{ {body} return (Int64)xs[{place(None)}]; }}];"
    return f"""@interface Calm
+ (int)twice:(int)a;
+ (int)slow:(int)a;
@bounds(a: n)
+ (void)fill:(int *)a count:(UInteger)n;
@end
@implementation Calm
+ (int)twice:(int)a {{ return a * 2; }}
+ (int)slow:(int)a {{ int s = 0; for (int i = 0; i < a; i++) {{ s += [Calm twice:i]; }} return s; }}
+ (void)fill:(int *)a count:(UInteger)n {{ for (UInteger i = 0; i < n; i++) {{ a[i] = 1; }} }}
@end
@interface T
@bounds(xs: n, out: n, more: n)
+ (void)go:(int *)xs out:(int *)out more:(int *)more w:(UInteger)w h:(UInteger)h count:(UInteger)n;
@end
@implementation T
+ (void)go:(int *)xs out:(int *)out more:(int *)more w:(UInteger)w h:(UInteger)h count:(UInteger)n {{ {loop} }}
@end
int main(void) {{ return 0; }}
"""

def steps(n, files, d):
    """What is different after the check, and how many programs there are, with those where threads are refused"""
    folder = Path(d) / f"after{n}"; folder.mkdir(); programs = refused = 0
    subprocess.run([DUMP, "after", str(folder), *map(str, files)], check=True, timeout=600)
    for i, f in enumerate(files):
        before, after = folder / f"{i}.after.before", folder / f"{i}.after.after"
        if not before.exists(): continue
        got = subprocess.run([LAST, str(before)], capture_output=True, timeout=600); mine, there = got.stdout.rstrip(b"\n").split(b"\n"), after.read_bytes().rstrip(b"\n").split(b"\n")
        if mine != there:
            at = next((k for k in range(min(len(mine), len(there))) if mine[k] != there[k]), min(len(mine), len(there)))
            part = next((l.decode() for l in reversed(there[:at + 1]) if l.startswith(b"== ")), ""); shown = lambda x: b" / ".join(x[max(0, at - 5):at + 4]).decode()[:500]
            return f"{part}, line {at + 1} for {f}\n  Wyve:   {shown(mine)}\n  Rattle: {shown(there)}\n{got.stderr.decode()[-300:]}", (0, 0)
        programs += there.count(b"== threads"); refused += sum(l.startswith(b"wrong ") for l in there)
        before.unlink(); after.unlink()
    return None, (programs, refused)

def held(n, files, d):
    """What is different, and how many programs, functions, and answers that are a no there are"""
    folder = Path(d) / f"out{n}"; folder.mkdir(); total = [0] * 5
    subprocess.run([DUMP, "proved", str(folder), *map(str, files)], check=True, timeout=600)
    for i, f in enumerate(files):
        before, after = folder / f"{i}.proved.before", folder / f"{i}.proved.after"
        if not before.exists(): continue
        got = subprocess.run([LAST, str(before)], capture_output=True, timeout=600); mine, there = got.stdout.decode().splitlines(), after.read_text().splitlines()
        if mine != there:
            at = next((k for k in range(min(len(mine), len(there))) if mine[k] != there[k]), min(len(mine), len(there)))
            return f"answer {at + 1} for {f}\n  Wyve:   {mine[at:at + 1]}\n  Rattle: {there[at:at + 1]}\n{got.stderr.decode()[-300:]}", total
        said = [l.split()[-3:] for l in there]
        total = [a + b for a, b in zip(total, [1, len(there), *(sum(s[k] == "0" for s in said) for k in range(3))])]
        before.unlink(); after.unlink()
    return None, total

with tempfile.TemporaryDirectory() as d:
    files = sorted(p for x in ("tests", "examples", "bench") for p in (ROOT / x).rglob("*.wyv") if not {"invalid", "planned"} & set(p.parts))
    small = [t for f in [*sorted((ROOT / "selfhost").glob("aimed*.txt")), ROOT / "selfhost/small.txt"] for t in f.read_text().rstrip("\n").split("\n//////// \n")]
    for i, t in enumerate(small):
        f = Path(d) / f"small{i}.wyv"; f.write_text(t, newline=""); files.append(f)
    total, parts = [0] * 5, len(files) // EACH + 1
    with ThreadPoolExecutor(4) as pool:
        for other, seen in pool.map(lambda n: held(n, files[n::parts], d), range(parts)):
            if other: sys.exit(other)
            total = [a + b for a, b in zip(total, seen)]
        print(f"{total[0]} programs with {total[1]} functions, the same. A no: {total[2]} for what arrays hold, {total[3]} for fields together, {total[4]} for accesses and calls")
        # those with threads or objects, one in six of the others, and loops at random
        some = [f for i, f in enumerate(files) if i % 6 == 0 or "Parallel" in f.read_text() or ": Object" in f.read_text() and i % 2 == 0]
        for i in range(1500):
            f = Path(d) / f"parallel{i}.wyv"; f.write_text(parallel(i)); some.append(f)
        programs = refused = 0; parts = len(some) // EACH + 1
        for other, seen in pool.map(lambda n: steps(n, some[n::parts], d), range(parts)):
            if other: sys.exit(other)
            programs += seen[0]; refused += seen[1]
    print(f"{programs} programs after the steps that come after the check, the same; {refused} with a loop that threads may not share")
