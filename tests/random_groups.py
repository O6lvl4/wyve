"""Random programs with a dictionary of structs that have arrays, changed where they are; what is right, Python says."""
import random

HEAD = """@interface Item : Struct
@property int k;
@end
@implementation Item
@end
@interface Group : Struct
@property int n;
@property MutableArray<int> *xs;
@property MutableArray<Item> *items;
@end
@implementation Group
@end
"""


def program(seed):
    r = random.Random(seed)
    number = r.random() < 0.4
    keys = [str(k) for k in (3, -7, 12, 0, 5)] if number else [f'@"{k}"' for k in ("a", "bb", "", "a longer key", "z")]
    d, b, out = {}, [], []

    def of(k):
        return d.setdefault(k, {"n": 0, "xs": [], "items": []})

    def show():
        b.append('for (%s k in d) { int t = 0; for (int x in d[k].xs) { t = t * 3 %% 10007 + x; } for (Item i in d[k].items) { t += i.k; } '
                 'Print(@"%%d %%lu %%lu %%d,", d[k].n, d[k].xs.count, d[k].items.count, t); } Log(@" %%lu", d.count);' % ("int" if number else "String *"))
        line = ""
        for g in d.values():
            t = 0
            for x in g["xs"]:
                t = t * 3 % 10007 + x
            line += f'{g["n"]} {len(g["xs"])} {len(g["items"])} {t + sum(g["items"])},'
        out.append(f"{line} {len(d)}")

    for step in range(r.randint(20, 45)):
        k, j, v = r.choice(keys), r.choice(keys), r.randint(0, 99)
        what, pool = r.randrange(13), r.random() < 0.3
        s = None
        if what < 3:
            s = f"[d[{k}].xs addObject:{v}];"
            of(k)["xs"].append(v)
        elif what == 3:
            s = f"[d[{k}].xs addObject:{v} + (int)d.count];"
            v += len(d)
            of(k)["xs"].append(v)
        elif what == 4:
            s = f"{{ Item i; i.k = {v}; [d[{k}].items addObject:i]; }}"
            of(k)["items"].append(v)
        elif what == 5 and k in d and d[k]["xs"]:
            i = r.randrange(len(d[k]["xs"]))
            s = f"d[{k}].xs[{i}] = {v};"
            d[k]["xs"][i] = v
        elif what == 6 and k in d and d[k]["items"]:
            i = r.randrange(len(d[k]["items"]))
            s = f"d[{k}].items[{i}].k = {v};"
            d[k]["items"][i] = v
        elif what == 7 and k in d and d[k]["xs"]:
            s = f"[d[{k}].xs removeLastObject];"
            d[k]["xs"].pop()
        elif what == 8 and k in d:
            s = f"[d removeObjectForKey:{k}];"
            order = list(d)
            if number:   # the last one takes its place
                order[order.index(k)] = order[-1]
                order.pop()
            else:
                order.remove(k)
            d = {x: d[x] for x in order}
        elif what == 9 and k in d:
            s = f"{{ Group g = d[{k}]; [g.xs addObject:{v}]; g.n += 1; d[{j}] = g; }}"
            g = d[k]
            d[j] = {"n": g["n"] + 1, "xs": g["xs"] + [v], "items": list(g["items"])}
        elif what == 10 and j in d:
            s = f"d[{k}].xs = d[{j}].xs;"
            xs = list(d[j]["xs"])
            of(k)["xs"] = xs
        elif what == 11 and j in d and j != k:
            s = f"[d[{k}].xs addObjectsFromArray:d[{j}].xs];"
            xs = list(d[j]["xs"])
            of(k)["xs"] += xs
        elif what == 12:
            s = f'Log(@"%d", [d[{k}].xs containsObject:{v}]);'
            out.append(str(int(k in d and v in d[k]["xs"])))
        if s:
            b.append("@autoreleasepool { %s }" % s if pool else s)
        if step % 8 == 7:
            show()
    show()
    kind = "int, Group" if number else "Group"
    text = HEAD + f"int main(void) {{\n    MutableDictionary<{kind}> *d = [MutableDictionary dictionary];\n    " + "\n    ".join(b) + "\n    return 0;\n}\n"
    return text, "\n".join(out) + "\n"
