"""Random programs with arrays as properties, and what they print: each struct has arrays of its own, whatever it was copied from."""
import copy, random

HEAD = """typedef struct { int k; double d; } I;
@interface P : Struct
@property MutableArray<int> *xs;
@property Array<int> *ys;
@property int n;
@property MutableArray<I> *is;
@end
@interface Q : Struct
@property P p;
@property MutableArray<int> *zs;
@end
@interface P ()
- (void)add:(int)x;
- (void)other;
- (int)both:(P)o;
- (P)with:(int)x;
- (int)among:(MutableArray<P> *)ps;
- (int)counted:(MutableArray<P> *)ps;
- (int)take:(Array<int> *)l x:(int)x;
- (int)give:(Array<int> *)l to:(MutableArray<P> *)ps;
@end
@interface T
+ (P)same:(P)p;
+ (void)all:(MutableArray<P> *)ps add:(int)x;
+ (int)sum:(Array<int> *)xs;
+ (int)kinds:(P)p;
@end
@implementation P
- (void)add:(int)x { [self.xs addObject:x]; self.n += 1; }
- (void)other { MutableArray<int> *m = self.xs; for (UInteger i = 0; i < m.count; i++) { m[i] += 1; } self.ys = self.xs; }
- (int)both:(P)o { [self.xs addObject:7]; self.xs[0] = 5; return (int)o.xs.count * 1000 + [T sum:o.xs]; }
- (P)with:(int)x { P p = self; [p.xs addObject:x]; return p; }
- (int)among:(MutableArray<P> *)ps { P old = self; int s = 0; for (int x in self.xs) { ps[0].xs[0] = 9; [ps[1].xs addObject:x]; s += x; } return s * 100 + [T sum:old.xs] + self.xs[0]; }
- (int)counted:(MutableArray<P> *)ps { int s = 0; for (UInteger i = 0; i < self.ys.count; i++) { s += self.ys[i]; if (i == 0) { ps[0].ys = @[1, 2]; } } return s; }
- (int)take:(Array<int> *)l x:(int)x { if (self.xs.count > 0) { self.xs[0] = x; } [self.xs addObject:x]; return [T sum:l]; }
- (int)give:(Array<int> *)l to:(MutableArray<P> *)ps { self.xs = @[3, 1]; ps[0].xs = l; [ps[1].xs removeAllObjects]; return [T sum:l]; }
@end
@implementation T
+ (P)same:(P)p { return p; }
+ (void)all:(MutableArray<P> *)ps add:(int)x { for (UInteger i = 0; i < ps.count; i++) { [ps[i].xs addObject:x]; } }
+ (int)kinds:(P)p { int s = 0; for (I i in p.is) { s += i.k; } return s; }
+ (int)sum:(Array<int> *)xs { int s = 0; for (int x in xs) { s += x; } return s; }
@end
"""

def program(seed):
    r = random.Random(seed); new = lambda: {"xs": [], "ys": [], "n": 0, "is": []}
    env = {"a": new(), "b": new(), "ps": [new(), new()], "q": {"p": new(), "zs": []}}
    lines, out, depth = [], [], 0
    def place():
        k = r.choice(["a", "b", "ps[0]", "ps[1]", "q.p"]); return k, {"a": env["a"], "b": env["b"], "q.p": env["q"]["p"]}.get(k) or env["ps"][int(k[3]) if k[0] == "p" else 0]
    def put(k, v):
        if k in ("a", "b"): env[k] = v
        elif k == "q.p": env["q"]["p"] = v
        else: env["ps"][int(k[3])] = v
    def place_of(k): return env[k] if k in ("a", "b") else env["q"]["p"] if k == "q.p" else env["ps"][int(k[3])]
    def show():
        k, v = place(); lines.append(f'Log(@"%zu %d %d %d %d", {k}.xs.count, [T sum:{k}.xs], [T sum:{k}.ys], {k}.n, [T kinds:{k}]);'); out.append(f'{len(v["xs"])} {sum(v["xs"])} {sum(v["ys"])} {v["n"]} {sum(v["is"])}')
    for i in range(r.randint(8, 30)):
        (k, v), (l, w), x, how = place(), place(), r.randint(0, 9), r.choice([*range(26), 24, 24, 25, 25, 25, 26, 26, 3, 15, *range(27, 34), 6, 8, 30, 31])
        if how <= 2: lines.append(f"[{k}.xs addObject:{x}];"); v["xs"].append(x)
        elif how == 3: lines.append(f"{k} = {l};"); put(k, copy.deepcopy(w))
        elif how == 4: lines.append(f"if ({k}.xs.count > 0) {{ {k}.xs[{k}.xs.count - 1] = {x}; }}"); v["xs"][-1:] = [x] if v["xs"] else []
        elif how == 5: lines.append(f"if ({k}.xs.count > 0) {{ [{k}.xs removeLastObject]; }}"); v["xs"][-1:] = []
        elif how == 6: lines.append(f"{k}.xs = {l}.xs;"); v["xs"] = list(w["xs"])
        elif how == 7: lines.append(f"{k}.ys = {l}.xs;"); v["ys"] = list(w["xs"])
        elif how == 8: lines.append(f"{k}.xs = {l}.ys;"); v["xs"] = list(w["ys"])
        elif how == 9: lines.append(f"[{k} add:{x}];"); v["xs"].append(x); v["n"] += 1
        elif how == 10: lines.append(f"[{k} other];"); v["xs"] = [y + 1 for y in v["xs"]]; v["ys"] = list(v["xs"])
        elif how == 11:
            lines.append(f"{{ int t = [{k} both:{l}]; Log(@\"%d\", t); }}"); out.append(str(len(w["xs"]) * 1000 + sum(w["xs"]))); v["xs"].append(7); v["xs"][0] = 5
        elif how == 12: lines.append(f"{k} = [{l} with:{x}];"); put(k, {**copy.deepcopy(w), "xs": w["xs"] + [x]})
        elif how == 13: lines.append(f"{k} = [T same:{l}];"); put(k, copy.deepcopy(w))
        elif how == 14: lines.append(f"[T all:ps add:{x}];"); [p["xs"].append(x) for p in env["ps"]]
        elif how == 15: lines.append(f"[ps addObject:{l}];"); env["ps"].append(copy.deepcopy(w))
        elif how == 16:
            if len(env["ps"]) > 2: lines.append("[ps removeLastObject];"); env["ps"].pop()
        elif how == 17:
            lines.append(f"for (P p in ps) {{ int s = [T sum:p.xs]; [q.zs addObject:s]; {'[p.xs addObject:1]; ' if x < 3 else ''}{'ps[0].xs = p.xs; ' if x > 7 else ''}}}")
            for i, p in enumerate(env["ps"]):
                env["q"]["zs"].append(sum(p["xs"]))
                if x > 7: env["ps"][0]["xs"] = list(p["xs"])
        elif how == 18:
            lines.append(f"for (int x in {k}.xs) {{ [{l}.xs addObject:x]; }}")
            w["xs"].extend(list(v["xs"]))
        elif how == 19:
            lines.append(f"{{ P t = {k}; Array<int> *old = {l}.xs; [{l}.xs addObject:{x}]; {k}.n += 1; Log(@\"%d %d\", [T sum:t.xs], [T sum:old]); {k} = t; }}")
            before, old = copy.deepcopy(v), sum(w["xs"]); w["xs"].append(x); out.append(f'{sum(before["xs"])} {old}'); put(k, before)
        elif how in (21, 22):
            k = r.choice([0, 1]); p, first = env["ps"][k], env["ps"][0]
            if how == 22:
                lines.append(f'{{ int t = [ps[{k}] counted:ps]; Log(@"%d", t); }}'); i = s = 0
                while i < len(p["ys"]):
                    s += p["ys"][i]
                    if i == 0: first["ys"] = [1, 2]
                    i += 1
                out.append(str(s))
            elif p["xs"] and first["xs"]:
                lines.append(f'{{ int t = [ps[{k}] among:ps]; Log(@"%d", t); }}'); old = list(p["xs"])
                for y in old: first["xs"][0] = 9; env["ps"][1]["xs"].append(y)
                out.append(str(sum(old) * 100 + sum(old) + p["xs"][0]))
        elif how == 23: lines.append(f'{{ int t = [{k} both:{k}]; Log(@"%d", t); }}'); out.append(str(len(v["xs"]) * 1000 + sum(v["xs"]))); v["xs"].append(7); v["xs"][0] = 5
        elif how == 24: lines.append(f"{{ I i = {{{x}, 1.0}}; [{k}.is addObject:i]; }}"); v["is"].append(x)
        elif how == 25:
            if v["is"]: lines.append(f"{k}.is[0].k += {x};"); v["is"][0] += x
        elif how == 26:
            if v["is"]: lines.append(f"[{k}.is removeLastObject]; {{ I i = {{{x}, 2.0}}; [{k}.is addObject:i]; }}"); v["is"][-1] = x
        elif how == 27: lines.append(f"{k}.xs = @[{x}, 1, 2];"); v["xs"] = [x, 1, 2]
        elif how == 28: lines.append(f"{k}.xs = @[];"); v["xs"] = []
        elif how == 29: lines.append(f"{{ P t = {k}; {k} = {l}; {l} = t; [{k}.xs addObject:{x}]; }}"); a, b = copy.deepcopy(v), copy.deepcopy(w); put(k, b); put(l, a); place_of(k)["xs"].append(x)
        elif how == 30:
            lines.append(f'{{ int t = [{k} take:{l}.xs x:{x}]; Log(@"%d", t); }}'); out.append(str(sum(w["xs"])))
            if v["xs"]: v["xs"][0] = x
            v["xs"].append(x)
        elif how == 31:
            lines.append(f'{{ int t = [{k} give:{l}.xs to:ps]; Log(@"%d", t); }}'); old = list(w["xs"]); out.append(str(sum(old)))
            v["xs"] = [3, 1]; env["ps"][0]["xs"] = old; env["ps"][1]["xs"] = []
        elif how == 32: lines.append(f"{{ Array<int> *old = {k}.xs; {k}.xs = {l}.xs; {k}.xs = {l}.ys; {k}.xs = old; }}")
        elif how == 33 and l[0] != "p": lines.append(f"{{ MutableArray<int> *m = [{l}.xs mutableCopy]; [m addObject:{x}]; {k}.xs = m; m[0] = 0; }}"); v["xs"] = w["xs"] + [x]
        else: lines.append("{ Q r = q; [r.zs addObject:1]; [r.p.xs addObject:1]; }")
        if r.random() < .5: show()
    for _ in range(4): show()
    lines.append('Log(@"%zu %d", q.zs.count, [T sum:q.zs]);'); out.append(f'{len(env["q"]["zs"])} {sum(env["q"]["zs"])}')
    first = "P a = [P new]; P b = [P new]; Q q = [Q new]; MutableArray<P> *ps = [MutableArray array]; [ps addObject:a]; [ps addObject:b];"
    # an array that all copies of a struct have together, and one for each, come to the same
    head = HEAD.replace("@property Array<int> *ys", "@property (strong) Array<int> *ys") if seed % 3 == 0 else HEAD
    return head + "int main(void)\n{\n    " + "\n    ".join([first, *lines, "return 0;"]) + "\n}\n", "\n".join(out) + "\n"
