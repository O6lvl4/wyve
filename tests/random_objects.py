"""Objects that own and see each other, by chance: random_objects.py WYVEC SEED PROGRAMS [protocol | any | blocks]

The same steps run in Python, which counts owners as Objective-C's ARC does. What is owned has to be the same. What is only seen may
stay longer than there, until a pool ends, but is never gone earlier, and never another."""
import gc, random, re, subprocess, sys, tempfile, weakref
from pathlib import Path
TOP = """@interface Node : Object
@property int key;
@property (nonatomic, strong) Node *left;
@property (nonatomic, strong) Node *right;
@property (nonatomic, weak) Node *seen;
- (instancetype)initWithKey:(int)key;
- (int)sum:(int)deep;
@end
@implementation Node
- (instancetype)initWithKey:(int)key { self = [super init]; if (self) { _key = key; } return self; }
- (int)sum:(int)deep {
    if (deep == 0) { return self.key; }
    int all = self.key * deep;
    if (self.left) { all += 3 * [self.left sum:deep - 1]; }
    if (self.right) { all += 5 * [self.right sum:deep - 1]; }
    return all % 100003;
}
@end
"""
VARS = "abcd"
def step(r, key, deep=0):
    v, w, x = (r.choice(VARS) for _ in range(3)); side, other = r.choice(["left", "right"]), r.choice(["left", "right"]); k = r.randrange(12)
    new = f"[[Node alloc] initWithKey:{key()}]"
    if k <= 1: return [f"{v} = {new};"]
    if k == 2: return [f"if ({v}) {{ {v}.{side} = {w}; }}"]
    if k == 3: return [f"if ({v}) {{ {v}.seen = {w}; }}"]
    if k == 4: return [f"{v} = {w};"]
    if k == 5: return [f"if ({v}) {{ {v} = {v}.{side}; }}"]
    if k == 6: return [f"if ({v}) {{ Node *t{key()} = {new}; {v}.{side} = t{key.n}; t{key.n}.{other} = {w}; t{key.n}.seen = {x}; }}"]
    if k == 7:   # turned around
        o = "right" if side == "left" else "left"; n = key()
        return [f"if ({v}) {{ Node *r{n} = {v}.{side}; if (r{n}) {{ {v}.{side} = r{n}.{o}; r{n}.{o} = {v}; {v} = r{n}; }} }}"]
    if k == 8: return [f"if ({v}) {{ {v}.{side} = nil; }}" if r.random() < .5 else f"{v} = nil;"]
    if k == 9: return [f"{v} = [T pick:{w} or:{x}];"]
    if deep < 2 and r.random() < .3:   # along one side, and out of it early
        n = key(); inner = [l for _ in range(r.randrange(1, 4)) for l in step(r, key, deep + 1)]
        leave = f"if ({w} {r.choice(['==', '!='])} {r.choice([x, 'nil'])}) {{ {r.choice(['break', 'continue'])}; }}"; inner.insert(r.randrange(len(inner) + 1), leave)
        if r.random() < .6: inner = ["@autoreleasepool {", *inner, "}"]
        return [f"int n{n} = 0;", f"for (Node *e{n} = {v}; e{n}; e{n} = e{n}.{side}) {{", f"n{n}++;", f"if (n{n} == 4) {{ break; }}", *inner, "}"]
    if deep < 2 and r.random() < .6:
        inner = [l for _ in range(r.randrange(1, 4)) for l in step(r, key, deep + 1)]
        return r.choice([["@autoreleasepool {", *inner, "}"], [f"for (int i{key()} = 0; i{key.n} < {r.randrange(1, 4)}; i{key.n}++) {{", *inner, "}"], [f"if ({w} == {x}) {{", *inner, "}"]])
    return [f"if ({v}) {{ {v}.{side} = nil; }}"]
class Keys:
    def __init__(self): self.n = 0
    def __call__(self): self.n += 1; return self.n
def program(seed):
    r, key, out = random.Random(seed), Keys(), []
    for i in range(r.randrange(4, 14)):
        out += ["@autoreleasepool {", *(l for _ in range(r.randrange(1, 6)) for l in step(r, key)), "}", f"[T show:a and:b and:c and:d at:{i}];"]
    return "\n".join("    " + l for l in out)
SHOW = "+ (void)show:(Node *)a and:(Node *)b and:(Node *)c and:(Node *)d at:(int)i\n{\n    @autoreleasepool {\n        int s[4]; int w[4];\n" + "".join(f"        s[{i}] = 0; w[{i}] = 0; if ({v}) {{ s[{i}] = [{v} sum:6]; if ({v}.seen) {{ w[{i}] = {v}.seen.key; }} }}\n" for i, v in enumerate(VARS)) + "        Log(@\"%d: %d %d %d %d | %d %d %d %d\", i, s[0], s[1], s[2], s[3], w[0], w[1], w[2], w[3]);\n    }\n}\n"

# the same through a protocol, with the parameters as `id<Linked>`
LINKED = """@protocol Linked
@property (readonly) int key;
@property (strong) Node *right;
@property (weak) Node *seen;
- (int)sum:(int)deep;
- (Node *)me;
@end
"""
def by_protocol(text):
    text = text.replace("@interface Node : Object\n", "@interface Node : Object <Linked>\n").replace("- (int)sum:(int)deep;\n@end", "- (int)sum:(int)deep;\n- (Node *)me;\n@end")
    text = text.replace("@implementation Node\n", "@implementation Node\n- (Node *)me { return self; }\n").replace("n.left = a;", "n.left = a ? [a me] : nil;").replace("b.right != a)", "b.right != (a ? [a me] : nil))")
    return LINKED + re.sub(r"\+ \((?:void|Node \*)\)(?:show|pick):.*", lambda m: re.sub(r":\(Node \*\)", ":(id<Linked>)", m[0]), text)
# and with two types, where every variable and property is an `id<Linked>`: which of them is made depends on the key
def of_two_types(text):
    top = TOP.replace("Node *left", "id<Linked> left").replace("Node *right", "id<Linked> right").replace("Node *seen", "id<Linked> seen").replace("Object\n", "Object <Linked>\n")
    twin = top.replace("Node", "Twin").replace("@property int key;\n", "@property BOOL isTwin;\n@property int key;\n@property double more;\n")
    protocol = "@protocol Linked\n@property int key;\n" + "".join(f"@property ({how}) id<Linked> {x};\n" for how, x in (("strong", "left"), ("strong", "right"), ("weak", "seen"))) + "- (int)sum:(int)deep;\n@end\n"
    rest = text[len(TOP):].replace("Node *a, *b = nil, *c, *d;", "Node *a; Node *b = nil; Node *c; Node *d;")
    rest = re.sub(r"\[\[Node alloc\] initWithKey:(\d+)\]", lambda m: m[0].replace("Node", "Twin") if int(m[1]) % 2 else m[0], rest)
    return protocol + top + twin + re.sub(r"Node \*(?=\w)", "id<Linked> ", rest).replace("(Node *)", "(id<Linked>)")
# and with what sets a property in a block, that is passed on or has a name
def in_blocks(text):
    count = iter(range(10 ** 6))
    def wrapped(m):
        n = next(count); return m[0] if n % 5 == 4 else f"[T run:^(int i) {{ {m[0]} }}];" if n % 2 else f"void (^g{n})(int) = ^(int i) {{ {m[0]} }}; g{n}(0);"
    text = re.sub(r"(?<=\n    )if \((\w)\) \{ \1\.\w+ = \w+; \}", wrapped, text)
    return text.replace("+ (void)p0;", "+ (void)run:(void (^)(int))body;\n+ (void)p0;", 1).replace("@implementation T\n", "@implementation T\n+ (void)run:(void (^)(int))body { @autoreleasepool { Node *n = [[Node alloc] init]; n.key = 1; body(n.key); } }\n", 1)
PICK = """+ (Node *)pick:(Node *)a or:(Node *)b
{
    @autoreleasepool {
        Node *n = [[Node alloc] initWithKey:7];
        n.left = a;
        if (b == nil) { return n; }
        if (b.right != a) { b.seen = n; }
        return b.key % 2 ? n : b.right;
    }
}
"""
class Node:
    """As in the program: `seen` does not keep what it sees."""
    __slots__ = ("key", "left", "right", "away", "__weakref__")
    def __init__(self, key): self.key, self.left, self.right, self.away = key, None, None, None
    seen = property(lambda self: self.away and self.away(), lambda self, n: setattr(self, "away", n and weakref.ref(n)))
    def __bool__(self): return True
    def sum(self, deep):
        if deep == 0: return self.key
        return (self.key * deep + 3 * (self.left.sum(deep - 1) if self.left else 0) + 5 * (self.right.sum(deep - 1) if self.right else 0)) % 100003
def pick(a, b):
    n = Node(7); n.left = a
    if not b: return n
    if b.right is not a: b.seen = n
    return n if b.key % 2 else b.right
def along(n, side):
    while n: yield n; n = getattr(n, side)
def in_python(text):
    """The steps as a function in Python. A variable of a block is gone with the block."""
    out, own, rounds = ["def go(show):", "    a = b = c = d = None"], [[]], []
    pad = lambda: "    " * len(own); gone = lambda all: [pad() + f"{x} = None" for x in all]
    text = re.sub(r"\[\[Node alloc\] initWithKey:(\d+)\]", r"Node(\1)", re.sub(r"\[T pick:(\w+) or:(\w+)\]", r"pick(\1, \2)", text)).replace("nil", "None")
    for t in re.findall(r"@autoreleasepool \{|if \([^{]*\) \{|for \([^{]*\) \{|\}|[^;{}\s][^;{}]*;", text):
        if t == "}":
            out += [pad() + "pass"] + gone(own.pop())
            if rounds and rounds[-1] == len(own): rounds.pop()
        elif t.endswith("{"):
            times, walk = re.match(r"for \(int (\w+) = 0; \w+ < (\d+)", t), re.match(r"for \(Node \*(\w+) = (\w+); .*\.(\w+)\)", t)
            out.append(pad() + (f"for {times[1]} in range({times[2]}):" if times else f"for {walk[1]} in along({walk[2]}, '{walk[3]}'):" if walk else
                                f"if {t[4:-3]}:" if t.startswith("if (n") else f"if {t[4:-3].replace('==', 'is').replace('!=', 'is not')}:" if t.startswith("if") else "if True:"))
            if times or walk: rounds.append(len(own))
            own.append([walk[1]] if walk else [])
        elif t in ("break;", "continue;"): out += gone(x for all in own[rounds[-1] + 1:] for x in all) + [pad() + t[:-1]]
        elif t.startswith("[T show:"): out.append(pad() + f"show({t[t.rindex(':') + 1:-2]}, a, b, c, d)")
        else:
            if t.startswith("Node *"): own[-1].append(t[6:].split()[0])
            out.append(pad() + t[:-1].replace("Node *", "").replace("int ", "").replace("++", " += 1"))
    return "\n".join(out)
def expected(seed):
    lines, env = [], {"Node": Node, "pick": pick, "along": along}; exec(in_python(program(seed)), env)
    env["go"](lambda i, *all: lines.append(f"{i}: {' '.join(str(n.sum(6) if n else 0) for n in all)} | {' '.join(str(n.seen.key if n and n.seen else 0) for n in all)}")); return lines
def fits(x, y):
    if x == y or "|" not in x or "|" not in y: return x == y
    (a, p), (b, q) = x.split("|"), y.split("|"); return a == b and all(j in ("0", i) for i, j in zip(p.split(), q.split()))
def check(wyvec, seed, many, protocol=False):
    """Is it the same, and what there is to say."""
    gc.disable(); names = [f"p{k}" for k in range(many)]
    heads = "+ (void)show:(Node *)a and:(Node *)b and:(Node *)c and:(Node *)d at:(int)i;\n+ (Node *)pick:(Node *)a or:(Node *)b;\n" + "".join(f"+ (void){n};\n" for n in names)
    bodies = SHOW + PICK + "".join(f"+ (void){n}\n{{\n    Node *a, *b = nil, *c, *d;\n    Log(@\"{n}\");\n{program(seed * 1000 + k)}\n}}\n" for k, n in enumerate(names))
    text = TOP + f"@interface T\n{heads}@end\n@implementation T\n{bodies}@end\nint main(void)\n{{\n    @autoreleasepool {{\n" + "".join(f"        [T {n}];\n" for n in names) + "    }\n    return 0;\n}\n"
    if protocol: text = {"any": of_two_types, "blocks": in_blocks, "protocol": by_protocol}[protocol](text)
    want = [l for k, n in enumerate(names) for l in [n, *expected(seed * 1000 + k)]]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(text); p = subprocess.run([wyvec, "run", f], capture_output=True, text=True); got = p.stdout.splitlines()
    if p.returncode == 0 and len(got) == len(want) and all(map(fits, got, want)): return True, (f"seed {seed}: {many} programs, {len(want)} lines, the same")
    at = next((i for i, (x, y) in enumerate(zip(got, want)) if not fits(x, y)), min(len(got), len(want))); name = next((x for x in reversed(want[:at + 1]) if x.startswith("p")), "p0")
    return False, (f"seed {seed}: differs in {name}, exit {p.returncode} {p.stderr[:400]}\n  Wyve   {got[at:at + 1]}\n  Python {want[at:at + 1]}\n{program(seed * 1000 + int(name[1:]))}")
if __name__ == "__main__":
    same, says = check(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), (sys.argv + [False])[4]); print(says); sys.exit(not same)
