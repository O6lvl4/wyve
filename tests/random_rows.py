"""Random programs with arrays of arrays as properties: of a variable, of an element and of `self`, copied and changed, and what they print."""
import copy
import random

HEAD = """@interface P : Struct
@property int k;
@property MutableArray<MutableArray<int> *> *r;
@property MutableArray<Array<String *> *> *w;
- (void)put:(int)v;
- (int)sum;
@end
@implementation P
- (void)put:(int)v { [self.r addObject:@[v]]; [self.r[0] addObject:v + 1]; self.k += 1; }
- (int)sum { int t = 0; for (Array<int> *row in self.r) { for (int v in row) { t = t * 3 + v; } } return t % 100000; }
@end
int main(void) {
    P a = [P new]; P b = [P new]; int t = 0;
    MutableArray<P> *ps = [MutableArray array];
    MutableArray<int> *x = [@[5, 6] mutableCopy];
"""


def total(rows):
    t = 0
    for row in rows:
        for v in row:
            t = t * 3 + v
            if abs(t) > 2 ** 31 - 1: return None
    return t % 100000


def program(seed):
    r = random.Random(seed); out = []; want = []
    env = {"a": {"k": 0, "r": [], "w": []}, "b": {"k": 0, "r": [], "w": []}}; ps = []; x = [5, 6]

    def rows():
        """Some row, as it is written, and what is in it."""
        full = [(p, i) for p in "ab" for i in range(len(env[p]["r"]))]
        c = r.randrange(5)
        if c < 2 and full: p, i = r.choice(full); return f"{p}.r[{i}]", list(env[p]["r"][i])
        if c == 2: return "x", list(x)
        if c == 3: return "[MutableArray array]", []
        new = [r.randrange(9) for _ in range(r.randrange(1, 5))]; return "@[" + ", ".join(map(str, new)) + "]", new

    def show():
        for p, v in [(p, env[p]) for p in "ab"] + [(f"ps[{i}]", v) for i, v in enumerate(ps)]:
            for i, row in enumerate(v["r"]):
                if p in "ab": out.append(f'for (int v in {p}.r[{i}]) {{ Print(@"%d,", v); }} Log(@"%lu", {p}.r[{i}].count);'); want.append("".join(f"{n}," for n in row) + str(len(row)))
            if p in "ab":
                for i, row in enumerate(v["w"]): out.append(f'Log(@"%@ %lu", [{p}.w[{i}] componentsJoinedByString:@"-"], {p}.w[{i}].count);'); want.append("-".join(row) + f" {len(row)}")
            out.append(f'Log(@"%lu %lu %d", {p}.r.count, {p}.w.count, {p}.k);'); want.append(f"{len(v['r'])} {len(v['w'])} {v['k']}")

    def step(n):
        p = r.choice("ab"); v = env[p]; R = v["r"]; c = r.randrange(17); i = r.randrange(len(R)) if R else 0
        if c < 3: t, new = rows(); out.append(f"[{p}.r addObject:{t}];"); R.append(new)
        elif c == 3 and R: out.append(f"[{p}.r[{i}] addObject:{n}];"); R[i].append(n)
        elif c == 4 and R and R[i]: j = r.randrange(len(R[i])); out.append(f"{p}.r[{i}][{j}] = {n};"); R[i][j] = n
        elif c == 5 and R and R[i]: j = r.randrange(len(R[i])); out.append(f"{p}.r[{i}][{j}] += 2;"); R[i][j] += 2
        elif c == 6 and R: t, new = rows(); out.append(f"{p}.r[{i}] = {t};"); R[i] = new
        elif c == 7 and R: out.append(f"[{p}.r removeObjectAtIndex:{i}];"); R.pop(i)
        elif c == 8: t, new = rows(); i = r.randrange(len(R) + 1); out.append(f"[{p}.r insertObject:{t} atIndex:{i}];"); R.insert(i, new)
        elif c == 9 and len(R) > 1: j = r.randrange(len(R)); out.append(f"[{p}.r exchangeObjectAtIndex:{i} withObjectAtIndex:{j}];"); R[i], R[j] = R[j], R[i]
        elif c == 10: q = "b" if p == "a" else "a"; out.append(f"{p} = {q};"); env[p] = copy.deepcopy(env[q])
        elif c == 11: q = "b" if p == "a" else "a"; out.append(f"{p}.r = {q}.r;"); v["r"] = copy.deepcopy(env[q]["r"])
        elif c == 12: (t, one), (u, two) = rows(), rows(); out.append(f"{p}.r = @[{t}, {u}];"); v["r"] = [one, two]
        elif c == 13: out.append(f"[{p} put:{n}];"); R.append([n]); R[0].append(n + 1); v["k"] += 1
        elif c == 14: new = [f"s{n}", "é"][:r.randrange(1, 3)]; out.append(f"[{p}.w addObject:@[" + ", ".join(f'@"{s}"' for s in new) + "]];"); v["w"].append(new)
        elif c == 15 and len(ps) < 4: out.append(f"[ps addObject:{p}];"); ps.append(copy.deepcopy(v))
        elif c == 16 and ps: j = r.randrange(len(ps)); out.append(f"{p} = ps[{j}]; [ps[{j}].r addObject:x];"); env[p] = copy.deepcopy(ps[j]); ps[j]["r"].append(list(x))

    for n in range(30):
        if r.random() < 0.12:
            out.append("@autoreleasepool {")
            for m in range(3): step(100 + 10 * n + m)
            out.append("}")
        else: step(n)
        if r.random() < 0.15: show()
    for p in "ab":
        if (t := total(env[p]["r"])) is not None: out.append(f'Log(@"%d", [{p} sum]);'); want.append(str(t))
    show()
    return HEAD + "    " + "\n    ".join(out) + "\n    return 0;\n}\n", "\n".join(want) + "\n"
