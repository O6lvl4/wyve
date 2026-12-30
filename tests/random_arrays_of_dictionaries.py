"""Random programs with arrays of dictionaries, in a variable and in a struct, changed where they are; what is right, Python says."""
import random

HEAD = """@interface Box : Struct
@property MutableArray<MutableDictionary<KEY, HELD> *> *v;
@end
@implementation Box
@end
@interface Tell
+ (void)all:(Array<Dictionary<KEY, HELD> *> *)v;
@end
@implementation Tell
+ (void)all:(Array<Dictionary<KEY, HELD> *> *)v {
    for (Dictionary<KEY, HELD> *d in v) { Print(@"%lu:", d.count); for (KEY k in d) { Print(@"KF=HF ", k, d[k]); } }
    Log(@"%lu", v.count);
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
    all_, b, out = {"v": [], "b.v": []}, [], []

    def drop(d, k):
        order = list(d)
        if number:   # the last one takes its place
            order[order.index(k)] = order[-1]
            order.pop()
        else:
            order.remove(k)
        return {x: d[x] for x in order}

    def show(n):
        # an array of structs in a struct is no argument yet
        kinds = ("int, " if number else "") + ("String *" if text else "int")
        b.append("[Tell all:v];" if n == "v" else 'for (Dictionary<%s> *d in b.v) { Print(@"%%lu:", d.count); for (%s k in d) { Print(@"%s=%s ", k, d[k]); } } Log(@"%%lu", b.v.count);'
                 % (kinds, "int" if number else "String *", "%d" if number else "%@", "%@" if text else "%d"))
        out.append("".join(f"{len(d)}:" + "".join(f"{k}={x} " for k, x in d.items()) for d in all_[n]) + str(len(all_[n])))

    for step in range(r.randint(20, 40)):
        n = r.choice(("v", "b.v"))
        v, k, x, s, what = all_[n], r.choice(keys), value(), None, r.randrange(14)
        i = r.randrange(len(v)) if v else 0
        if what < 3 or not v:
            some = {q: value() for q in r.sample(keys, r.randint(0, 3))}
            text_ = "@{%s}" % ", ".join(f"{key(q)}: {held(w)}" for q, w in some.items()) if some else "[MutableDictionary dictionary]"
            s = f"[{n} addObject:{text_}];"
            v.append(some)
        elif what < 6:
            s = f"{n}[{i}][{key(k)}] = {held(x)};"
            v[i][k] = x
        elif what == 6 and k in v[i]:
            s = f"[{n}[{i}] removeObjectForKey:{key(k)}];"
            v[i] = drop(v[i], k)
        elif what == 7:
            m = r.choice([m for m in all_ if all_[m]])
            j = r.randrange(len(all_[m]))
            s = f"[{n} addObject:{m}[{j}]];"
            v.append(dict(all_[m][j]))
        elif what == 8:
            j = r.randrange(len(v))
            s = f"{n}[{i}] = {n}[{j}];"
            v[i] = dict(v[j])
        elif what == 9:
            s = f"[{n} removeObjectAtIndex:{i}];"
            del v[i]
        elif what == 10:
            s = "for (MutableDictionary<%s%s> *d in %s) { d[%s] = %s; }" % ("int, " if number else "", "String *" if text else "int", n, key(k), held(x))
            for d in v:
                d[k] = x
        elif what == 11:
            s = f'Log(@"%d %lu", [{n}[{i}] containsKey:{key(k)}], {n}[{i}].count);'
            out.append(f"{int(k in v[i])} {len(v[i])}")
        elif what == 12 and all_["b.v"]:
            s = "{ Box c%d = b; c%d.v[0][%s] = %s; Log(@\"%%lu\", c%d.v[0].count); }" % (step, step, key(k), held(x), step)
            out.append(str(len({*all_["b.v"][0], k})))
        elif what == 13:
            s = "{ MutableDictionary<%s%s> *d%d = [%s[%d] mutableCopy]; d%d[%s] = %s; [%s addObject:d%d]; }" % ("int, " if number else "", "String *" if text else "int", step, n, i, step, key(k), held(x), n, step)
            v.append({**v[i], k: x})
        if s:
            b.append("@autoreleasepool { %s }" % s if r.random() < 0.3 else s)
        if step % 9 == 8:
            show(n)
    show("v")
    show("b.v")
    kind = ("int, " if number else "") + ("String *" if text else "int")
    return head + f"int main(void) {{\n    MutableArray<MutableDictionary<{kind}> *> *v = [MutableArray array];\n    Box b;\n    " + "\n    ".join(b) + "\n    return 0;\n}\n", "\n".join(out) + "\n"
