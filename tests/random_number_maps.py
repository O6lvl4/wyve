"""Random programs with a dictionary with numbers for keys as a property, copied and changed, and what they print."""
import random

KEYS = {"int": [0, -1, 7, 2147483647, -2147483648], "Integer": [0, -1, 5000000000, -9000000000000], "UInteger": [0, 3, 18446744073709551615, 1 << 40], "Byte": [0, 255, 65], "UInt32": [0, 4294967295, 9]}


def program(seed):
    r = random.Random(seed); out = []; want = []
    key = r.choice(list(KEYS)); held = r.choice(["int", "String *"]); keys = KEYS[key] + [r.randrange(200) for _ in range(12)] + [8 * i for i in range(6)]
    env = {"a": ([], {}), "b": ([], {})}   # the keys in their order, and what each has
    lit = lambda k: str(k) if k < (1 << 63) else f"({key})({k - 1}u + 1)"

    def drop(order, d, k):
        if k not in d: return
        at = order.index(k); last = order.pop()
        if last != k: order[at] = last
        del d[k]

    def value(n): return (str(n), n) if held == "int" else (f'@"v{n}"', f"v{n}")
    show = "%d" if held == "int" else "%@"; none = 0 if held == "int" else ""
    fmt = {"int": "%d", "Integer": "%ld", "UInteger": "%lu", "Byte": "%d", "UInt32": "%u"}[key]
    for n in range(70):
        p = r.choice("ab"); order, d = env[p]; k = r.choice(keys); c = r.randrange(12)
        if c < 5:
            t, v = value(n); out.append(f"{p}.d[{lit(k)}] = {t};")
            if k not in d: order.append(k)
            d[k] = v
        elif c < 8: out.append(f"[{p}.d removeObjectForKey:{lit(k)}];"); drop(order, d, k)
        elif c == 8 and held == "int":
            out.append(f"{p}.d[{lit(k)}] += {n};")
            if k not in d: order.append(k)
            d[k] = d.get(k, 0) + n
        elif c == 9: q = "b" if p == "a" else "a"; out.append(f"{p} = {q};"); env[p] = (list(env[q][0]), dict(env[q][1]))
        elif c == 10 and r.random() < 0.3: out.append(f"[{p}.d removeAllObjects];"); order.clear(); d.clear()
        else: out.append(f'Log(@"%d {show} %lu", [{p}.d containsKey:{lit(k)}], {p}.d[{lit(k)}], {p}.d.count);'); want.append(f"{int(k in d)} {d.get(k, none)} {len(d)}")
        if r.random() < 0.06:
            out.append(f'for ({key} k in {p}.d) {{ Print(@"{fmt}={show},", {'(int)k' if key == 'Byte' else 'k'}, {p}.d[k]); }} Log(@"");'); want.append("".join(f"{k}={env[p][1][k]}," for k in env[p][0]))
    head = f"@interface P : Struct\n@property MutableDictionary<{key}, {held}> *d;\n@end\n@implementation P\n@end\nint main(void) {{\n    P a; P b;\n    "
    return head + "\n    ".join(out) + "\n    return 0;\n}\n", "\n".join(want) + "\n"
