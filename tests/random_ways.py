"""Random programs that read and change what is several arrays down, as in `v[0].mids[1].leaves[2].xs[3]`; what is right, Python says."""
import copy, random

HEAD = """@interface Leaf : Struct
@property int k;
@property MutableArray<int> *xs;
@property MutableArray<MutableArray<int> *> *rows;
@end
@implementation Leaf
@end
@interface Mid : Struct
@property MutableArray<Leaf> *leaves;
@property Leaf own;
@end
@implementation Mid
@end
@interface Top : Struct
@property MutableArray<Mid> *mids;
@end
@implementation Top
@end
@interface Tell
+ (void)leaf:(Leaf)p;
+ (void)all:(Array<Top> *)v;
+ (int)add:(int)x to:(MutableArray<int> *)xs;
+ (void)from:(MutableArray<int> *)a to:(MutableArray<int> *)b;
+ (void)order:(MutableArray<int> *)xs;
@end
@implementation Tell
+ (void)leaf:(Leaf)p {
    Print(@"%d(", p.k); for (int x in p.xs) { Print(@"%d,", x); }
    for (Array<int> *w in p.rows) { Print(@"["); for (int x in w) { Print(@"%d,", x); } Print(@"]"); } Print(@")");
}
+ (void)all:(Array<Top> *)v {
    for (Top t in v) { for (Mid m in t.mids) { [Tell leaf:m.own]; Print(@":"); for (Leaf p in m.leaves) { [Tell leaf:p]; } Print(@";"); } Print(@"/"); }
    Log(@"%zu", v.count);
}
+ (int)add:(int)x to:(MutableArray<int> *)xs { [xs addObject:x]; xs[0] += 1; if (x % 7 == 0) { return [Tell add:x + 1 to:xs]; } return xs.lastObject; }
+ (void)from:(MutableArray<int> *)a to:(MutableArray<int> *)b { for (int x in a) { [b addObject:x]; } [a removeAllObjects]; [a addObject:(int)b.count]; }
+ (void)order:(MutableArray<int> *)xs { [xs sort]; }
@end
"""


def leaf_text(p):
    return f"{p['k']}(" + "".join(f"{x}," for x in p["xs"]) + "".join("[" + "".join(f"{x}," for x in w) + "]" for w in p["rows"]) + ")"


def told(tops):
    return "".join("".join(leaf_text(m["own"]) + ":" + "".join(leaf_text(p) for p in m["leaves"]) + ";" for m in t) + "/" for t in tops) + str(len(tops))


def program(seed):
    r = random.Random(seed)
    new = lambda: {"k": 0, "xs": [], "rows": []}
    body, out = [], []
    v, d = [], {}
    n = [0]

    def make_leaf(x):
        p = new(); p["k"] = r.randrange(9); body.append(f"Leaf {x}; {x}.k = {p['k']};")
        for _ in range(r.randint(1, 3)):
            e = r.randrange(50); p["xs"].append(e); body.append(f"[{x}.xs addObject:{e}];")
        for _ in range(r.randint(1, 2)):
            w = [r.randrange(50) for _ in range(r.randint(1, 3))]; p["rows"].append(w); body.append(f"[{x}.rows addObject:@[{', '.join(map(str, w))}]];")
        return p

    def make_top(x):
        mids = []; body.append(f"Top {x};")
        for a in range(r.randint(1, 2)):
            m = f"{x}m{a}"; body.append(f"Mid {m};"); mid = {"leaves": []}
            mid["own"] = make_leaf(m + "o"); body.append(f"{m}.own = {m}o;")
            for b in range(r.randint(1, 2)):
                mid["leaves"].append(make_leaf(f"{m}p{b}")); body.append(f"[{m}.leaves addObject:{m}p{b}];")
            mids.append(mid); body.append(f"[{x}.mids addObject:{m}];")
        return mids

    for i in range(2):
        v.append(make_top(f"t{i}")); body.append(f"[v addObject:t{i}];")
    d["a"] = copy.deepcopy(v[0]); body.append('d[@"a"] = v[0];')
    d["b"] = copy.deepcopy(v[1]); body.append('d[@"b"] = t1;')

    def sub(xs):
        """A subscript of `xs`, written in one of several ways."""
        i = r.randrange(len(xs)); how = r.randrange(5)
        return i, f"i{i}" if how == 0 and i < 3 else f"{i} + zero" if how == 1 else str(i)

    def a_leaf():
        if r.random() < 0.4:
            key = r.choice("ab"); top, way = d[key], f'd[@"{key}"]'
        else:
            i, s = sub(v); top, way = v[i], f"v[{s}]"
        if not top:
            return None
        i, s = sub(top); mid = top[i]; way += f".mids[{s}]"
        if not mid["leaves"] or r.random() < 0.3:
            return mid["own"], way + ".own", mid
        i, s = sub(mid["leaves"])
        if r.random() < 0.15:
            return mid["leaves"][-1], way + ".leaves.lastObject", None
        return mid["leaves"][i], f"{way}.leaves[{s}]", mid

    first = len(body)
    for step in range(r.randint(25, 45)):
        got = a_leaf()
        if not got:
            continue
        p, way, mid = got; s = None; what = r.randrange(24); x = r.randrange(50); reads = ".lastObject" in way
        if r.random() < 0.4 and p["rows"]:
            i, t = sub(p["rows"]); xs, ys = p["rows"][i], f"{way}.rows[{t}]"
        else:
            xs, ys = p["xs"], way + ".xs"
        if reads:
            if xs:
                i, t = sub(xs); s = f'Log(@"%d %zu", {ys}[{t}], {ys}.count);'; out.append(f"{xs[i]} {len(xs)}")
        elif what < 3:
            s = f"[{ys} addObject:{x}];"; xs.append(x)
        elif what == 3 and xs:
            i, t = sub(xs); s = f"{ys}[{t}] = {x};"; xs[i] = x
        elif what == 4 and xs:
            i, t = sub(xs); s = f"{ys}[{t}] += {x};"; xs[i] += x
        elif what == 5 and xs:
            i, t = sub(xs); s = f"{ys}[{t}]++;"; xs[i] += 1
        elif what == 6 and xs:
            i, t = sub(xs); s = f"[{ys} removeObjectAtIndex:{t}];"; del xs[i]
        elif what == 7:
            i = r.randint(0, len(xs)); s = f"[{ys} insertObject:{x} atIndex:{i}];"; xs.insert(i, x)
        elif what == 8 and xs:
            s = f"[{ys} removeLastObject];"; xs.pop()
        elif what == 9 and xs:
            s = f'Log(@"%d %d %d", {ys}.firstObject, {ys}.lastObject, [{ys} containsObject:{x}]);'; out.append(f"{xs[0]} {xs[-1]} {int(x in xs)}")
        elif what == 10:
            s = f'int s{step} = 0; for (int x in {ys}) {{ s{step} += x; }} Log(@"%d", s{step});'; out.append(str(sum(xs)))
        elif what == 11 and xs:
            i, t = sub(xs); s = f'Log(@"%d %zu", {ys}[{t}], {ys}.count);'; out.append(f"{xs[i]} {len(xs)}")
        elif what == 12:
            s = f"{way}.k += {x};"; p["k"] += x
        elif what == 13:
            w = [r.randrange(50) for _ in range(r.randint(1, 3))]; s = f"[{way}.rows addObject:@[{', '.join(map(str, w))}]];"; p["rows"].append(w)
        elif what == 14 and p["rows"]:
            i, t = sub(p["rows"]); s = f"[{way}.rows removeObjectAtIndex:{t}];"; del p["rows"][i]
        elif what == 15:
            w = [r.randrange(50) for _ in range(r.randint(1, 3))]; s = f"{way}.xs = @[{', '.join(map(str, w))}];"; p["xs"][:] = w
        elif what == 16 and mid and mid["leaves"] and len(mid["leaves"]) < 5:
            up = way.rsplit(".", 1)[0]; q = copy.deepcopy(p); s = f"{{ Leaf c = {way}; [{up}.leaves addObject:c]; }}"; mid["leaves"].append(q)
        elif what == 17 and xs:
            i, t = sub(xs); s = f"[{ys} addObject:{ys}[{t}]];"; xs.append(xs[i])
        elif what == 18:
            s = f"{{ Leaf c = {way}; [c.xs addObject:{x}]; c.k = 7; Log(@\"%zu %zu\", c.xs.count, {way}.xs.count); }}"; out.append(f"{len(p['xs']) + 1} {len(p['xs'])}")
        elif what == 19:
            i = r.randrange(len(v)); s = f'v[{i}] = d[@"a"];'; v[i] = copy.deepcopy(d["a"])
        elif what in (20, 21):
            s = f'Log(@"%d", [Tell add:{x} to:{ys}]);'
            while True:
                xs.append(x); xs[0] += 1
                if x % 7:
                    break
                x += 1
            out.append(str(xs[-1]))
        elif what == 22 and xs is not p["xs"]:
            s = f"[Tell from:{way}.xs to:{ys}];"; xs.extend(p["xs"]); p["xs"][:] = [len(xs)]
        elif what == 23:
            s = f"[Tell order:{ys}];"; xs.sort()
        if s:
            body.append("@autoreleasepool { %s }" % s if r.random() < 0.3 else s)
        if step % 9 == 8:
            body.append("[Tell all:v];"); out.append(told(v))
    body.append("[Tell all:v];"); out.append(told(v))
    body.append('MutableArray<Top> *all = [MutableArray array]; [all addObject:d[@"a"]]; [all addObject:d[@"b"]]; [Tell all:all];'); out.append(told([d["a"], d["b"]]))
    # The first ones are in `main`, on variables, and the others in methods, on what these are passed: a compiler takes longer for one
    # function with all of them than for several with a few each.
    few, own = 8, first + 12
    last = len(body) - 2
    parts = [body[k:min(k + few, last)] for k in range(own, last, few)]
    names = "int i0 = 0, i1 = 1, i2 = 2, zero = 0;"
    takes = lambda k: f"+ (void)part{k}:(MutableArray<Top> *)v d:(MutableDictionary<Top> *)d"
    steps = "@interface Steps\n" + "".join(takes(k) + ";\n" for k in range(len(parts))) + "@end\n@implementation Steps\n"
    steps += "".join(takes(k) + " {\n    " + "\n    ".join([names] + b) + "\n}\n" for k, b in enumerate(parts)) + "@end\n"
    body = body[:min(own, last)] + [f"[Steps part{k}:v d:d];" for k in range(len(parts))] + body[last:]
    return HEAD + steps + "int main(void) {\n    MutableArray<Top> *v = [MutableArray array];\n    MutableDictionary<Top> *d = [MutableDictionary dictionary];\n    " + names + "\n    " + "\n    ".join(body) + "\n    return 0;\n}\n", "\n".join(out) + "\n"
