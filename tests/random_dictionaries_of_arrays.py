"""Random programs with dictionaries of arrays, in a variable and in a struct, changed where they are; what is right, Python says."""
import random

HEAD = """@interface Box : Struct
@property MutableDictionary<KEY, MutableArray<HELD> *> *d;
@end
@implementation Box
@end
@interface Tell
+ (void)all:(Dictionary<KEY, Array<HELD> *> *)d;
@end
@implementation Tell
+ (void)all:(Dictionary<KEY, Array<HELD> *> *)d {
    for (KEY k in d) { Print(@"KF:", k); for (HELD x in d[k]) { Print(@"HF ", x); } Print(@"%lu,", d[k].count); }
    Log(@" %lu", d.count);
}
@end
"""


def program(seed):
    r = random.Random(seed)
    number, text = r.random() < 0.35, r.random() < 0.4
    keys = [3, -7, 12, 0, 5] if number else ["a", "bb", "", "a longer key", "z"]
    key = (lambda k: str(k)) if number else (lambda k: f'@"{k}"')
    held = (lambda v: f'@"{v}"') if text else str
    value = lambda: r.choice(["x", "yy", "", "some more", "z9"]) if text else r.randint(0, 99)
    head = HEAD.replace("KEY", "int" if number else "String *").replace("HELD", "String *" if text else "int")
    head = head.replace("KF", "%d" if number else "%@").replace("HF", "%@" if text else "%d")
    all_, b, out = {"d": {}, "b.d": {}}, [], []

    def show(n):
        b.append(f"[Tell all:{n}];")
        d = all_[n]
        out.append("".join(f"{k}:" + "".join(f"{x} " for x in xs) + f"{len(xs)}," for k, xs in d.items()) + f" {len(d)}")

    for step in range(r.randint(20, 40)):
        n = r.choice(("d", "b.d"))
        d, k, j, v = all_[n], r.choice(keys), r.choice(keys), value()
        at, s, what = f"{n}[{key(k)}]", None, r.randrange(15)
        if what < 4:
            s = f"[{at} addObject:{held(v)}];"
            d.setdefault(k, []).append(v)
        elif what == 4:
            vs = [value() for _ in range(r.randint(0, 3))]
            s = f"{at} = @[{', '.join(map(held, vs))}];"
            d[k] = vs
        elif what == 5 and d.get(k):
            i = r.randrange(len(d[k]))
            s = f"{at}[{i}] = {held(v)};"
            d[k][i] = v
        elif what == 6 and d.get(k):
            s = f"[{at} removeLastObject];"
            d[k].pop()
        elif what == 7 and d.get(k):
            i = r.randrange(len(d[k]))
            s = f"[{at} removeObjectAtIndex:{i}];"
            del d[k][i]
        elif what == 8 and d.get(k):
            i = r.randrange(len(d[k]) + 1)
            s = f"[{at} insertObject:{held(v)} atIndex:{i}];"
            d[k].insert(i, v)
        elif what == 9 and k in d:
            s = f"[{n} removeObjectForKey:{key(k)}];"
            order = list(d)
            if number:   # the last one takes its place
                order[order.index(k)] = order[-1]
                order.pop()
            else:
                order.remove(k)
            all_[n] = {x: d[x] for x in order}
        elif what == 10 and j in d:
            s = f"{at} = {n}[{key(j)}];"
            d[k] = list(d[j])
        elif what == 11:
            s = f"if (!{at}) {{ {at} = [MutableArray array]; }}"
            d.setdefault(k, [])
        elif what == 12 and k in d:
            s = f"[{at} sort];"
            d[k].sort()
        elif what == 13:
            s = f'Log(@"%d %lu", [{at} containsObject:{held(v)}], {at}.count);'
            out.append(f"{int(v in d.get(k, []))} {len(d.get(k, []))}")
        elif what == 14:
            s = "{ Box c = b; [c.d[%s] addObject:%s]; Log(@\"%%lu\", c.d[%s].count); }" % (key(k), held(v), key(k))
            out.append(str(len(all_["b.d"].get(k, [])) + 1))
        if s:
            b.append("@autoreleasepool { %s }" % s if r.random() < 0.3 else s)
        if step % 9 == 8:
            show(n)
    show("d")
    show("b.d")
    kind = "int, " if number else ""
    text = head + f"int main(void) {{\n    MutableDictionary<{kind}MutableArray<{'String *' if text else 'int'}> *> *d = [MutableDictionary dictionary];\n    Box b;\n    " + "\n    ".join(b) + "\n    return 0;\n}\n"
    return text, "\n".join(out) + "\n"
