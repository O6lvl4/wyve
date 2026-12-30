"""Random programs with strings in structs, and what Python says they print."""
import copy, random

HEAD = """typedef struct { String tag; int n; } In;
@interface P : Struct
@property String name;
@property In part;
@property int score;
- (void)rename:(String)to;
- (void)take:(P)other;
- (P)with:(String)tag;
@end
@implementation P
- (void)rename:(String)to { self.name = to; self.score += 1; }
- (void)take:(P)other { self.part = other.part; }
- (P)with:(String)tag { P p = self; p.part.tag = tag; return p; }
@end
@interface T
+ (P)make:(String)name tag:(String)tag;
+ (P)pick:(Array<P> *)xs at:(UInteger)i;
+ (void)add:(P)p to:(MutableArray<P> *)xs;
+ (BOOL)long:(String)s;
+ (String)same:(String)s;
+ (void)both:(P)p to:(MutableArray<P> *)xs and:(String)s;
@bounds(xs: n)
+ (void)turn:(P *)xs count:(UInteger)n;
@bounds(xs: n)
+ (void)mark:(P *)xs count:(UInteger)n with:(String)s;
@end
@implementation T
+ (P)make:(String)name tag:(String)tag { return (P){name, (In){tag, 5}, 0}; }
+ (P)pick:(Array<P> *)xs at:(UInteger)i { return xs[i]; }
+ (void)add:(P)p to:(MutableArray<P> *)xs { [xs addObject:p]; }
+ (BOOL)long:(String)s { return s.length > 2; }
+ (String)same:(String)s { return s; }
+ (void)both:(P)p to:(MutableArray<P> *)xs and:(String)s { P q = p; q.name = s; [xs addObject:q]; [xs addObject:p]; }
+ (void)turn:(P *)xs count:(UInteger)n
{
    for (UInteger i = 0; i < n / 2; i++) { P p = xs[i]; xs[i] = xs[n - 1 - i]; xs[n - 1 - i] = p; }
}
+ (void)mark:(P *)xs count:(UInteger)n with:(String)s { for (UInteger i = 0; i < n; i++) { if (i % 2 == 0) { xs[i].part.tag = s; } } }
@end
"""

class P:
    def __init__(s, name, tag, n, score): s.name, s.tag, s.n, s.score = name, tag, n, score

def program(seed):
    r = random.Random(seed)
    out, code, count = [], [], [0]
    def new(): count[0] += 1; return f"v{count[0]}"
    def text(vals, arrs):
        """An expression for a string, and its value."""
        k = r.randrange(5)
        if k == 0 and vals: x = r.choice(list(vals)); f = r.choice(["name", "part.tag"]); return f"{x}.{f}", (vals[x].name if f == "name" else vals[x].tag)
        full = [a for a in arrs if arrs[a]]
        if k in (1, 2) and full:
            a = r.choice(full); i = r.randrange(len(arrs[a])); f = r.choice(["name", "part.tag"]); p = arrs[a][i]
            return f"{a}[{i}].{f}", (p.name if f == "name" else p.tag)
        t = r.choice(["", "a", "bc", "def", "longer text", "x" * r.randrange(1, 60)]); return f'@"{t}"', t
    def struct(vals, arrs):
        k = r.randrange(6); full = [a for a in arrs if arrs[a]]
        if k == 0 and vals: x = r.choice(list(vals)); return x, copy.copy(vals[x])
        if k in (1, 2) and full: a = r.choice(full); i = r.randrange(len(arrs[a])); return (f"{a}[{i}]" if k == 1 else f"[T pick:{a} at:{i}]"), copy.copy(arrs[a][i])
        (e, v), (f, w) = text(vals, arrs), text(vals, arrs)
        if k == 3: return f"[T make:{e} tag:{f}]", P(v, w, 5, 0)
        if k == 4 and vals: x = r.choice(list(vals)); q = copy.copy(vals[x]); q.tag = v; return f"[{x} with:{e}]", q
        return f"(P){{{e}, (In){{{f}, 2}}, 7}}", P(v, w, 2, 7)
    def show(ind, e, p): code.append(f'{ind}Log(@"%@|%@|%d|%d|%zu", {e}.name, {e}.part.tag, {e}.part.n, {e}.score, {e}.name.length);'); out.append(f"{p.name}|{p.tag}|{p.n}|{p.score}|{len(p.name)}")
    def loop(ind, arrs, mine):
        """Each element by a name, whose strings are passed on, while the array may change; and one of them is there after the loop."""
        a, b, x, kept, field = r.choice(mine), r.choice(mine), new(), new(), r.choice(["name", "part.tag"]); xs = arrs[a]; n = len(xs); of = lambda p: p.name if field == "name" else p.tag
        do = r.choice(["", "", f"[{a}[i] rename:[T same:{x}.part.tag]];", f"{a}[i].name = @\"other\";", f"[T add:{x} to:{b}];", f"[{a} addObject:(P){{{x}.name, (In){{{x}.part.tag, 3}}, 1}}];", f"[{b} addObject:{x}];", f"[T turn:{a} count:{a}.count];"])
        each = not do or do == f"[{b} addObject:{x}];" and a != b
        head = f"for (P {x} in {a}) {{" if each and r.random() < .7 else f"for (UInteger i = 0; i < {n}; i++) {{ P {x} = {a}[i];"
        code.append(f'{ind}String {kept} = @"-"; {head} BOOL is = [T long:{x}.{field}]; if (is) {{ {kept} = {x}.{field}; }} {do} Log(@"%d %@ %@ %@", is, {x}.name, [T same:{x}.part.tag], {kept}); }}')
        last = "-"
        for i in range(n):
            p = copy.copy(xs[i]); is_long = len(of(p)) > 2
            if is_long: last = of(p)
            if "rename" in do: xs[i].name = p.tag; xs[i].score += 1
            elif "other" in do: xs[i].name = "other"
            elif "(P){" in do: xs.append(P(p.name, p.tag, 3, 1))
            elif "turn" in do: xs.reverse()
            elif do: arrs[b].append(copy.copy(p))
            out.append(f"{int(is_long)} {p.name} {p.tag} {last}")
        if r.random() < .5: xs.clear(); xs += [P("fresh", "new", 1, 1) for _ in range(4)]; code.append(f'{ind}[{a} removeAllObjects]; for (int i = 0; i < 4; i++) {{ [{a} addObject:(P){{@"fresh", (In){{@"new", 1}}, 1}}]; }}')
        code.append(f'{ind}Log(@"%@", {kept});'); out.append(last)
    # `mine` can get new strings here; what is from a pool outside is only read
    def block(ind, vals, arrs, depth, steps):
        mine_v, mine_a = [], []
        for _ in range(steps):
            k = r.randrange(19)
            if k == 0 or not mine_a:
                a = new(); code.append(f"{ind}MutableArray<P> *{a} = [MutableArray<P> array];"); arrs[a] = []; mine_a.append(a)
            elif k <= 2: (e, p), x = struct(vals, arrs), new(); code.append(f"{ind}P {x} = {e};"); vals[x] = p; mine_v.append(x)
            elif k <= 5: a = r.choice(mine_a); e, p = struct(vals, arrs); arrs[a].append(p); code.append(f"{ind}[{a} addObject:{e}];")
            elif k == 6 and mine_v: x = r.choice(mine_v); e, p = struct(vals, arrs); vals[x] = p; code.append(f"{ind}{x} = {e};")
            elif k == 7 and mine_v:
                x = r.choice(mine_v); e, v = text(vals, arrs); f = r.choice(["name", "part.tag"]); setattr(vals[x], "name" if f == "name" else "tag", v); code.append(f"{ind}{x}.{f} = {e};")
            elif k == 8 and mine_v: x = r.choice(mine_v); e, v = text(vals, arrs); vals[x].name = v; vals[x].score += 1; code.append(f"{ind}[{x} rename:{e}];")
            elif k == 9 and arrs[a := r.choice(mine_a)]:
                i = r.randrange(len(arrs[a])); e, v = text(vals, arrs)
                if r.random() < .5: arrs[a][i].tag = v; code.append(f"{ind}{a}[{i}].part.tag = {e};")
                else: arrs[a][i].name = v; arrs[a][i].score += 1; code.append(f"{ind}[{a}[{i}] rename:{e}];")
            elif k == 10 and arrs[a := r.choice(mine_a)]: i = r.randrange(len(arrs[a])); e, p = struct(vals, arrs); arrs[a][i] = p; code.append(f"{ind}{a}[{i}] = {e};")
            elif k == 11 and vals:
                a, x = r.choice(mine_a), r.choice(list(vals)); p = vals[x]
                if r.random() < .5: arrs[a].append(copy.copy(p)); code.append(f"{ind}[T add:{x} to:{a}];")
                else: e, v = text(vals, arrs); q = copy.copy(p); q.name = v; arrs[a] += [q, copy.copy(p)]; code.append(f"{ind}[T both:{x} to:{a} and:{e}];")
            elif k == 12:
                a = r.choice(mine_a)
                if r.random() < .5: arrs[a].reverse(); code.append(f"{ind}[T turn:{a} count:{a}.count];")
                else:
                    e, v = text(vals, arrs); code.append(f"{ind}[T mark:{a} count:{a}.count with:{e}];")
                    for p in arrs[a][::2]: p.tag = v
            elif k == 13:
                a = r.choice(mine_a); arrs[a].sort(key=lambda p: p.name.encode()); code.append(f"{ind}[{a} sortUsingComparator:^(P x, P y) {{ return [x.name compare:y.name]; }}];")
            elif k == 14 and depth < 2:
                code.append(f"{ind}@autoreleasepool {{"); block(ind + "    ", dict(vals), dict(arrs), depth + 1, r.randrange(2, 9)); code.append(ind + "}")
            elif k == 15 and mine_v and vals: x, y = r.choice(mine_v), r.choice(list(vals)); vals[x].tag, vals[x].n = vals[y].tag, vals[y].n; code.append(f"{ind}[{x} take:{y}];")
            elif k >= 16: loop(ind, arrs, mine_a)
        for x in vals: show(ind, x, vals[x])
        for a in arrs:
            for i, p in enumerate(arrs[a]): show(ind, f"{a}[{i}]", p)
    block("        ", {}, {}, 0, r.randrange(4, 24))
    return HEAD + "int main(void)\n{\n    @autoreleasepool {\n" + "\n".join(code) + "\n    }\n    return 0;\n}\n", "".join(l + "\n" for l in out)
