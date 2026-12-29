"""Random programs that put keys into dictionaries of numbers, structs and strings, and take them out again, and what they print."""
import random

HEAD = """@interface P : Struct
@property int k;
@property String *name;
@end
@implementation P
@end
@interface T
+ (void)drop:(String *)k from:(MutableDictionary<int> *)d;
@end
@implementation T
+ (void)drop:(String *)k from:(MutableDictionary<int> *)d { [d removeObjectForKey:k]; }
@end
int main(void) {
    MutableDictionary<int> *a = [MutableDictionary<int> dictionary];
    MutableDictionary<P> *b = [MutableDictionary<P> dictionary];
    MutableDictionary<String *, String *> *c = [MutableDictionary dictionary];
"""


def program(seed):
    r = random.Random(seed); out = []; want = []
    a, b, c = {}, {}, {}
    # few keys, so that they come back, or many, so that the table grows and has long runs in it
    keys = [f"k{i}" for i in range(r.choice([4, 12, 60]))]

    def text(): v = r.choice(["", "x", "yy", "a long one"]); return f'@"{v}"', v

    def value(d):
        n = r.randrange(9)
        if d is a: return str(n), n
        t, v = text()
        return (f"(P){{{n}, {t}}}", (n, v)) if d is b else (t, v)

    for _ in range(90):
        name, d = r.choice([("a", a), ("b", b), ("c", c)]); k = r.choice(keys)
        op = r.choice(["put", "put", "set", "remove", "remove", "sweep", "show", "all", "many", "add"])
        if op == "put": e, v = value(d); out.append(f'    {name}[@"{k}"] = {e};'); d[k] = v
        elif op == "set": e, v = value(d); out.append(f'    [{name} setObject:{e} forKey:@"{k}"];'); d[k] = v
        elif op == "add" and d is a: out.append(f'    a[@"{k}"] += 3;'); a[k] = a.get(k, 0) + 3
        elif op == "remove": out.append(f'    [T drop:@"{k}" from:a];' if d is a and r.random() < 0.3 else f'    [{name} removeObjectForKey:@"{k}"];'); d.pop(k, None)
        elif op == "many":
            n = r.randrange(40); out.append(f'    for (int i = 0; i < {n}; i++) {{ a[[String stringWithFormat:@"k%d", i]] = i; }}')
            for i in range(n): a[f"k{i}"] = i
        elif op == "sweep" and r.random() < 0.4:
            n = r.randrange(9)
            if d is a: out.append(f"    for (String *k in [a allKeys]) {{ if (a[k] < {n}) {{ [a removeObjectForKey:k]; }} }}"); gone = [k for k in a if a[k] < n]
            else: out.append(f"    for (String *k in {name}.allKeys) {{ if ([k hasSuffix:@\"{n}\"]) {{ [{name} removeObjectForKey:k]; }} }}"); gone = [k for k in d if k.endswith(str(n))]
            for k in gone: del d[k]
        elif op == "show":
            e, f = {"a": ("a[k]", "%d"), "b": ("b[k].k", "%d"), "c": ("[c objectForKey:k]", "%@")}[name]
            out.append(f'    for (String *k in {name}) {{ Print(@"%@={f},", k, {e}); }}\n    Log(@"%lu %d", {name}.count, [{name} containsKey:@"{k}"]);')
            want.append("".join(f"{x}={v[0] if d is b else v}," for x, v in d.items()) + f"{len(d)} {int(k in d)}")
        elif op == "all":
            t, f, e = {"a": ("int", "%d", "v"), "b": ("P", "%@", "v.name"), "c": ("String *", "%@", "v")}[name]
            out.append(f'    {{ Array<{t}> *all = [{name} allValues]; Array<String *> *ks = {name}.allKeys; [{name} removeObjectForKey:@"{k}"]; for ({t} v in all) {{ Print(@"{f},", {e}); }} Log(@"%@ %lu", [ks componentsJoinedByString:@"/"], {name}.allKeys.count); }}')
            line = "".join(f"{v[1] if d is b else v}," for v in d.values()) + "/".join(d); d.pop(k, None); want.append(f"{line} {len(d)}")
    return HEAD + "\n".join(out) + "\n    return 0;\n}\n", "".join(w + "\n" for w in want)
