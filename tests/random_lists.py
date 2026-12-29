"""Random programs that put in, take out, replace and look for elements of arrays of numbers, structs and strings, and what they print."""
import random

HEAD = """@interface P : Struct
@property int k;
@property String *name;
@property MutableArray<int> *xs;
@end
@implementation P
@end
@interface T
+ (void)cut:(MutableArray<int> *)a at:(UInteger)i;
@end
@implementation T
+ (void)cut:(MutableArray<int> *)a at:(UInteger)i { [a removeObjectAtIndex:i]; }
@end
int main(void) {
    MutableArray<int> *a = [MutableArray<int> array];
    MutableArray<P> *ps = [MutableArray<P> array];
    MutableArray<String *> *n = [MutableArray<String *> array];
    P h;
"""


def program(seed):
    r = random.Random(seed); out = []; want = []
    a, ps, n, h = [], [], [], []

    def say(form, args, text): out.append(f'    Log(@"{form}", {args});'); want.append(text)

    def number(xs):
        """An `int`, and what it is: a new one, or one of an array"""
        if xs and r.random() < 0.5:
            i = r.randrange(len(xs)); which = r.choice([(f"a[{i}]", i), (f"[a objectAtIndex:{i}]", i), ("a.firstObject", 0), ("a.lastObject", -1), ("[a lastObject]", -1)])
            return which[0], xs[which[1]]
        v = r.randrange(9); return str(v), v

    def text():
        if n and r.random() < 0.5:
            i = r.randrange(len(n)); which = r.choice([(f"n[{i}]", i), (f"[n objectAtIndex:{i}]", i), ("n.firstObject", 0), ("[n lastObject]", -1)])
            return which[0], n[which[1]]
        if ps and r.random() < 0.3:
            i = r.randrange(len(ps)); return r.choice([(f"ps[{i}].name", ps[i][1]), ("ps.lastObject.name", ps[-1][1])])
        v = r.choice(["", "x", "yy", "zebra", "a long one, longer than others"]); return f'@"{v}"', v

    def struct():
        if ps and r.random() < 0.5:
            i = r.randrange(len(ps)); which = r.choice([(f"ps[{i}]", i), ("ps.firstObject", 0), ("[ps lastObject]", -1)])
            k, m, xs = ps[which[1]]; return which[0], (k, m, list(xs))
        (e, k), (t, m) = number(a), text(); return f"(P){{{e}, {t}, a}}", (k, m, list(a))

    for _ in range(60):
        name, xs, one = r.choice([("a", a, lambda: number(a)), ("ps", ps, struct), ("n", n, text), ("h.xs", h, lambda: number(a))])
        op = r.choice(["add", "add", "insert", "insert", "remove", "replace", "assign", "find", "place", "show", "loop", "cut"])
        i = r.randrange(len(xs) + 1); at = f"{name}.count" if i == len(xs) and name != "h.xs" else str(i)
        if op == "add": e, v = one(); out.append(f"    [{name} addObject:{e}];"); xs.append(v)
        elif op == "insert": e, v = one(); out.append(f"    [{name} insertObject:{e} atIndex:{at}];"); xs.insert(i, v)
        elif not xs: continue
        i = r.randrange(len(xs))
        if op == "remove": out.append(f"    [{name} removeObjectAtIndex:{i}];"); del xs[i]
        elif op == "replace": e, v = one(); out.append(f"    [{name} replaceObjectAtIndex:{i} withObject:{e}];"); xs[i] = v
        elif op == "assign": e, v = one(); out.append(f"    {name}[{i}] = {e};"); xs[i] = v
        elif op == "cut" and name == "a": out.append(f"    [T cut:a at:{i}];"); del a[i]
        elif op == "loop" and name in ("a", "n"):
            # what was read before stays what it was
            t = "int" if name == "a" else "String *"; form = "%d" if name == "a" else "%@"
            out.append(f'    {{ {t} was = {name}[{i}]; [{name} removeObjectAtIndex:{i}]; [{name} insertObject:was atIndex:0]; Log(@"{form}", was); }}')
            want.append(str(xs[i])); xs.insert(0, xs.pop(i))
        elif op == "find" and name != "ps":
            e, v = one(); say("%d", f"[{name} containsObject:{e}]", str(int(v in xs)))
        elif op == "place" and name != "ps":
            e, v = one(); say("%lu", f"[[{name} indexOfObject:{e}] valueOr:99]", str(xs.index(v) if v in xs else 99))
        elif op == "show":
            if name == "ps":
                out.append('    for (P p in ps) { Print(@"%d %@ %lu %d;", p.k, p.name, p.xs.count, [p.xs containsObject:3]); }\n    Log(@"");')
                want.append("".join(f"{k} {m} {len(ys)} {int(3 in ys)};" for k, m, ys in ps))
            else:
                form = "%@," if name == "n" else "%d,"
                out.append(f'    for (UInteger i = 0; i < {name}.count; i++) {{ Print(@"{form}", {name}[i]); }}\n    Log(@"");')
                want.append("".join(f"{x}," for x in xs))
    return HEAD + "\n".join(out) + "\n    return 0;\n}\n", "".join(w + "\n" for w in want)
