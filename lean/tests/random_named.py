"""Random programs with strings in structs, and what Python says they print."""
import copy, random

HEAD = """typedef struct { WYVString tag; int n; } In;
@interface P : WYVStruct
@property WYVString name;
@property In part;
@property int score;
- (void)rename:(WYVString)to;
- (void)take:(P)other;
- (P)with:(WYVString)tag;
@end
@implementation P
- (void)rename:(WYVString)to { self.name = to; self.score += 1; }
- (void)take:(P)other { self.part = other.part; }
- (P)with:(WYVString)tag { P p = self; p.part.tag = tag; return p; }
@end
@interface T
+ (P)make:(WYVString)name tag:(WYVString)tag;
+ (P)pick:(WYVArray<P> *)xs at:(WYVUInteger)i;
+ (void)add:(P)p to:(WYVMutableArray<P> *)xs;
+ (void)both:(P)p to:(WYVMutableArray<P> *)xs and:(WYVString)s;
@bounds(xs: n)
+ (void)turn:(P *)xs count:(WYVUInteger)n;
@bounds(xs: n)
+ (void)mark:(P *)xs count:(WYVUInteger)n with:(WYVString)s;
@end
@implementation T
+ (P)make:(WYVString)name tag:(WYVString)tag { return (P){name, (In){tag, 5}, 0}; }
+ (P)pick:(WYVArray<P> *)xs at:(WYVUInteger)i { return xs[i]; }
+ (void)add:(P)p to:(WYVMutableArray<P> *)xs { [xs addObject:p]; }
+ (void)both:(P)p to:(WYVMutableArray<P> *)xs and:(WYVString)s { P q = p; q.name = s; [xs addObject:q]; [xs addObject:p]; }
+ (void)turn:(P *)xs count:(WYVUInteger)n
{
    for (WYVUInteger i = 0; i < n / 2; i++) { P p = xs[i]; xs[i] = xs[n - 1 - i]; xs[n - 1 - i] = p; }
}
+ (void)mark:(P *)xs count:(WYVUInteger)n with:(WYVString)s { for (WYVUInteger i = 0; i < n; i++) { if (i % 2 == 0) { xs[i].part.tag = s; } } }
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
    def show(ind, e, p): code.append(f'{ind}WYVLog(@"%@|%@|%d|%d|%zu", {e}.name, {e}.part.tag, {e}.part.n, {e}.score, {e}.name.length);'); out.append(f"{p.name}|{p.tag}|{p.n}|{p.score}|{len(p.name)}")
    # `mine` can get new strings here; what is from a pool outside is only read
    def block(ind, vals, arrs, depth, steps):
        mine_v, mine_a = [], []
        for _ in range(steps):
            k = r.randrange(16)
            if k == 0 or not mine_a:
                a = new(); code.append(f"{ind}WYVMutableArray<P> *{a} = [WYVMutableArray<P> array];"); arrs[a] = []; mine_a.append(a)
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
        for x in vals: show(ind, x, vals[x])
        for a in arrs:
            for i, p in enumerate(arrs[a]): show(ind, f"{a}[{i}]", p)
    block("        ", {}, {}, 0, r.randrange(4, 24))
    return HEAD + "int main(void)\n{\n    @autoreleasepool {\n" + "\n".join(code) + "\n    }\n    return 0;\n}\n", "".join(l + "\n" for l in out)
