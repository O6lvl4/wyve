"""Random programs with dictionaries that are properties: of a variable, of `self` and of an element, copied and changed, and what they print."""
import random

HEAD = """@interface P : Struct
@property int k;
@property MutableDictionary<int> *n;
@property MutableDictionary<String *> *s;
- (void)bump:(String *)key by:(int)v;
- (int)total;
@end
@implementation P
- (void)bump:(String *)key by:(int)v { self.n[key] += v; self.k += 1; }
- (int)total { int t = 0; for (int v in self.n.allValues) { t += v; } return t; }
@end
int main(void) {
    P a = [P new]; P b = [P new];
    MutableArray<P> *ps = [MutableArray array];
"""


def program(seed):
    r = random.Random(seed); out = []; want = []
    new = lambda: {"k": 0, "n": {}, "s": {}}
    env = {"a": new(), "b": new()}; ps = []
    keys = ["", "a", "bb", "key", "é", "a longer key than the others"] + [f"k{i}" for i in range(12)]
    copy = lambda p: {"k": p["k"], "n": dict(p["n"]), "s": dict(p["s"])}

    def place():
        if ps and r.random() < 0.5: i = r.randrange(len(ps)); return f"ps[{i}]", ps[i]
        x = r.choice("ab"); return x, env[x]

    def text(): return r.choice(["", "x", "some text", "ü" * r.randrange(1, 9), "0123456789" * r.randrange(1, 4)])

    for _ in range(90):
        x, p = place(); k = r.choice(keys); q = f'@"{k}"'
        op = r.choice(["set", "set", "add", "less", "string", "string", "bump", "drop", "copy", "push", "whole", "clear", "show", "show", "strings", "count", "out", "pool", "move"])
        if op == "set": v = r.randrange(100); out.append(f"{x}.n[{q}] = {v};"); p["n"][k] = v
        elif op == "add": v = r.randrange(9); out.append(f"{x}.n[{q}] += {v};"); p["n"][k] = p["n"].get(k, 0) + v
        elif op == "less": out.append(f"{x}.n[{q}] -= 2;"); p["n"][k] = p["n"].get(k, 0) - 2
        elif op == "string": v = text(); out.append(f'{x}.s[{q}] = @"{v}";'); p["s"][k] = v
        elif op == "bump": v = r.randrange(9); out.append(f"[{x} bump:{q} by:{v}];"); p["n"][k] = p["n"].get(k, 0) + v; p["k"] += 1
        elif op == "drop": f = r.choice("ns"); out.append(f"[{x}.{f} removeObjectForKey:{q}];"); p[f].pop(k, None)
        elif op == "copy": y = r.choice("ab"); out.append(f"{y} = {x};") if y != x else None; env[y] = copy(p) if y != x else env[y]
        elif op == "push" and len(ps) < 5: out.append(f"[ps addObject:{x}];"); ps.append(copy(p))
        elif op == "whole": y, o = place(); out.append(f"{x}.n = {y}.n;") if y != x else None; p["n"] = dict(o["n"])
        elif op == "clear" and r.random() < 0.3: f = r.choice("ns"); out.append(f"[{x}.{f} removeAllObjects];"); p[f].clear()
        elif op == "show": out.append(f'for (String *k in {x}.n.allKeys) {{ Print(@"%@=%d ", k, {x}.n[k]); }} Log(@"%d %d", [{x} total], {x}.k);'); want.append("".join(f"{a}={b} " for a, b in p["n"].items()) + f"{sum(p['n'].values())} {p['k']}")
        elif op == "strings": out.append(f'for (String *k in {x}.s.allKeys) {{ Print(@"%@=%@;", k, {x}.s[k]); }} Log(@"%@ %d", {x}.s[{q}], [{x}.s containsKey:{q}]);'); want.append("".join(f"{a}={b};" for a, b in p["s"].items()) + f"{p['s'].get(k, '')} {int(k in p['s'])}")
        elif op == "count": out.append(f'Log(@"%lu %lu %d", {x}.n.count, {x}.s.count, {x}.n[{q}]);'); want.append(f"{len(p['n'])} {len(p['s'])} {p['n'].get(k, 0)}")
        elif op == "out": out.append(f'{{ MutableDictionary<int> *d = [{x}.n mutableCopy]; d[@"out"] = 1; Log(@"%lu %lu %d", d.count, {x}.n.count, d[{q}]); b.n = d; }}'); d = dict(p["n"]); d["out"] = 1; want.append(f"{len(d)} {len(p['n'])} {d.get(k, 0)}"); env["b"]["n"] = d
        elif op == "pool": out.append(f'@autoreleasepool {{ {x}.s[[String stringWithFormat:@"p%d", 3]] = [String stringWithFormat:@"%d", {len(out)}]; {x}.n[@"p"] = 1; }}'); p["s"]["p3"] = str(len(out) - 1); p["n"]["p"] = 1
        elif op == "move": o = r.choice(keys); out.append(f'{x}.s[{q}] = {x}.s[@"{o}"];'); p["s"][k] = p["s"].get(o, "")
    return HEAD + "".join(f"    {l}\n" for l in out) + "    return 0;\n}\n", "".join(w + "\n" for w in want)
