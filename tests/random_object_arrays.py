"""Arrays of objects, by chance: random_object_arrays.py WYVEC SEED PROGRAMS

The same steps run in Python, whose lists count what they have as those of Wyve do. What is owned has to be the same. What is only
seen may stay until a pool ends, and may be gone if it is only a variable that has it; but it is never another."""
import gc, random, subprocess, sys, tempfile, weakref
from pathlib import Path
TOP = """@protocol Item
@property int key;
@property (strong) MutableArray<id<Item>> *kids;
@property (weak) id<Item> seen;
- (int)sum:(int)deep;
@end
""" + "".join(f"""@interface {n} : Object <Item>
@property int key;
{more}@property (strong) MutableArray<id<Item>> *kids;
@property (weak) id<Item> seen;
@end
@implementation {n}
- (int)sum:(int)deep {{
    int all = self.key * (deep + 1);
    if (deep > 0 && self.kids) {{ for (id<Item> k in self.kids) {{ all = (all * 3 + [k sum:deep - 1]) % 100003; }} }}
    return all;
}}
@end
""" for n, more in (("Even", ""), ("Odd", "@property double x;\n@property (copy) String *name;\n")))
HEAD = """@interface T
+ (id<Item>)make:(int)key;
+ (MutableArray<id<Item>> *)some:(int)key;
+ (void)show:(MutableArray<id<Item>> *)xs and:(id<Item>)a;
"""
BODY = """+ (id<Item>)make:(int)key
{
    if (key % 2) { Odd *o = [[Odd alloc] init]; o.key = key; o.name = @"odd"; return o; }
    Even *e = [[Even alloc] init];
    e.key = key;
    return e;
}
+ (MutableArray<id<Item>> *)some:(int)key
{
    @autoreleasepool {
        MutableArray<id<Item>> *all = [MutableArray array];
        for (int i = 0; i < 3; i++) { [all addObject:[T make:key + i]]; }
        [all removeObjectAtIndex:1];
        return all;
    }
}
+ (void)show:(MutableArray<id<Item>> *)xs and:(id<Item>)a
{
    @autoreleasepool {
        int s = 0;
        if (xs) { for (id<Item> x in xs) { s = (s * 7 + [x sum:3]) % 100003; } }
        int t = a ? [a sum:3] : 0;
        int w = 0;
        if (a) { if (a.seen) { w = a.seen.key; } }
        Log(@"%d %d %d | %d", xs ? (int)xs.count : -1, s, t, w);
    }
}
"""
class Item:
    __slots__ = ("key", "kids", "away", "__weakref__")
    def __init__(self, key): self.key, self.kids, self.away = key, None, None
    def sum(self, deep):
        all = self.key * (deep + 1)
        if deep > 0 and self.kids is not None:
            for k in self.kids: all = (all * 3 + k.sum(deep - 1)) % 100003
        return all
class Many(list): __slots__ = ("__weakref__",)
def program(seed):
    """The steps as (lines of Wyve, lines of Python)."""
    r, out, n = random.Random(seed), [], [0]
    def key(): n[0] += 1; return n[0]
    def step(deep, pad):
        a, b = r.choice("abc"), r.choice("abc"); x, y = r.choice(["xs", "ys", "zs"]), r.choice(["xs", "ys", "zs"]); k = r.randrange(16); i = r.randrange(6)
        W = lambda s: out.append(("w", s)); P = lambda s: out.append(("p", pad + s))
        def both(cond_w, cond_p, w, p): W(f"if ({cond_w}) {{ {w} }}"); P(f"if {cond_p}: {p}")
        if k == 0: c = key(); W(f"{a} = [T make:{c}];"); P(f"{a} = Item({c})")
        elif k == 1: W(f"{x} = [MutableArray array];"); P(f"{x} = Many()")
        elif k == 2: both(f"{x} && {a}", f"{x} is not None and {a}", f"[{x} addObject:{a}];", f"{x}.append({a})")
        elif k == 3: c = key(); both(x, f"{x} is not None", f"[{x} addObject:[T make:{c}]];", f"{x}.append(Item({c}))")
        elif k == 4: both(f"{x} && {a} && {i} <= {x}.count", f"{x} is not None and {a} and {i} <= len({x})", f"[{x} insertObject:{a} atIndex:{i}];", f"{x}.insert({i}, {a})")
        elif k == 5: both(f"{x} && {i} < {x}.count", f"{x} is not None and {i} < len({x})", f"[{x} removeObjectAtIndex:{i}];", f"del {x}[{i}]")
        elif k == 6: both(f"{x} && {a} && {i} < {x}.count", f"{x} is not None and {a} and {i} < len({x})", f"{x}[{i}] = {a};", f"{x}[{i}] = {a}")
        elif k == 7: both(f"{x} && {i} < {x}.count", f"{x} is not None and {i} < len({x})", f"{a} = {x}[{i}];", f"{a} = {x}[{i}]")
        elif k == 8: both(a, a, f"{a}.kids = {x};", f"{a}.kids = {x}")
        elif k == 9: both(a, a, f"{x} = {a}.kids;", f"{x} = {a}.kids")
        elif k == 10: both(f"{a} && {b}", f"{a} and {b}", f"{a}.seen = {b};", f"{a}.away = weakref.ref({b})")
        elif k == 11: both(x, f"{x} is not None", f"[{x} removeAllObjects];" if i < 2 else f"{y} = [{x} mutableCopy];", f"{x}.clear()" if i < 2 else f"{y} = Many({x})")
        elif k == 12: c = key(); key(); key(); W(f"{x} = [T some:{c}];"); P(f"{x} = Many([Item({c}), Item({c + 2})])")
        elif k == 13: v = r.choice([a, x]); W(f"{v} = nil;"); P(f"{v} = None")
        elif deep < 2:
            c = key(); how = r.randrange(3)
            if how == 0: W("@autoreleasepool {"); P("if True:")
            elif how == 1: W(f"for (int i{c} = 0; i{c} < 2; i{c}++) {{"); P(f"for i{c} in range(2):")
            else: W(f"if ({x} != nil) {{"); P(f"if {x} is not None:")
            for _ in range(r.randrange(1, 4)): step(deep + 1, pad + "    ")
            P("    pass"); W("}")
        else: both(f"{x} && {y} && {x} != {y} && {x}.count < 20", f"{x} is not None and {y} is not None and {x} is not {y} and len({x}) < 20", f"[{x} addObjectsFromArray:{y}];", f"{x}.extend({y})")
    for _ in range(r.randrange(6, 16)):
        out.append(("w", "@autoreleasepool {"))
        for _ in range(r.randrange(1, 6)): step(0, "    ")
        x, a = r.choice(["xs", "ys", "zs"]), r.choice("abc"); out.append(("w", "}")); out.append(("w", f"[T show:{x} and:{a}];")); out.append(("p", f"    show({x}, {a})"))
    return "\n".join(l for w, l in out if w == "w"), "def go(show):\n    a = b = c = xs = ys = zs = None\n" + "\n".join(l for w, l in out if w == "p")
def reaches(all, w):
    """Is `w` owned by one of these, or by what they own?"""
    todo, seen = [x for x in all if x], set()
    while todo:
        x = todo.pop()
        if x is w: return True
        if id(x) in seen: continue
        seen.add(id(x)); todo += x if isinstance(x, Many) else [x.kids] if x.kids else []
    return False
def expected(seed):
    lines, env = [], {"Item": Item, "Many": Many, "weakref": weakref}; exec(program(seed)[1], env)
    def show(xs, a):
        s = 0
        for x in xs or []: s = (s * 7 + x.sum(3)) % 100003
        w = a and a.away and a.away(); lines.append(f"{-1 if xs is None else len(xs)} {s} {a.sum(3) if a else 0} | {w.key if w else 0}{'' if reaches([xs, a], w) else '?'}")
    env["go"](show); return lines
def fits(x, y):
    # what only a variable has (`5?`) may be gone, as Wyve does not keep it for one that is not used any more
    if x == y or "|" not in x or "|" not in y: return x == y
    (a, p), (b, q) = x.split("|"), y.split("|"); return a == b and (q.strip() in ("0?", p.strip() + "?") or q.endswith("?") and p.strip() == "0")
def check(wyvec, seed, many):
    gc.disable(); names = [f"p{k}" for k in range(many)]
    text = TOP + HEAD + "".join(f"+ (void){n};\n" for n in names) + "@end\n@implementation T\n" + BODY
    text += "".join(f"+ (void){n}\n{{\nid<Item> a;\nid<Item> b;\nid<Item> c;\nMutableArray<id<Item>> *xs;\nMutableArray<id<Item>> *ys;\nMutableArray<id<Item>> *zs;\nLog(@\"{n}\");\n{program(seed * 1000 + k)[0]}\n}}\n" for k, n in enumerate(names))
    text += "@end\nint main(void)\n{\n    @autoreleasepool {\n" + "".join(f"        [T {n}];\n" for n in names) + "    }\n    return 0;\n}\n"
    want = [l for k, n in enumerate(names) for l in [n, *expected(seed * 1000 + k)]]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(text); p = subprocess.run([wyvec, "run", f], capture_output=True, text=True); got = p.stdout.splitlines()
    if p.returncode == 0 and len(got) == len(want) and all(map(fits, got, want)): return True, f"seed {seed}: {many} programs, {len(want)} lines, the same"
    at = next((i for i, (x, y) in enumerate(zip(got, want)) if not fits(x, y)), min(len(got), len(want))); name = next((x for x in reversed(want[:at + 1]) if x.startswith("p")), "p0")
    return False, f"seed {seed}: differs in {name}, exit {p.returncode} {p.stderr[:400]}\n  Wyve   {got[at:at + 1]}\n  Python {want[at:at + 1]}\n{program(seed * 1000 + int(name[1:]))[0]}"
if __name__ == "__main__":
    same, says = check(sys.argv[1], int(sys.argv[2]), int(sys.argv[3])); print(says); sys.exit(not same)
