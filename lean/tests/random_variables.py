"""Random programs with string variables that get other strings, and what Python says they print."""
import random

def program(seed):
    r = random.Random(seed)
    count = [0]
    def new(p="v"): count[0] += 1; return f"{p}{count[0]}"
    # each statement is a pair: its text, and what it does to the state
    def text(vals, arrs):
        k = r.randrange(9)
        if k <= 2 and vals: x = r.choice(vals); return x, lambda e: e[x]
        if k == 3 and vals:
            x, n = r.choice(vals), r.randrange(4)
            return f"[{x} substringFromIndex:{x}.length / {n + 1}]", lambda e: e[x][len(e[x]) // (n + 1):]
        if k == 4 and vals: x, n = r.choice(vals), r.randrange(1, 4); return f"[{x} substringToIndex:{x}.length / {n}]", lambda e: e[x][:len(e[x]) // n]
        if k == 5 and vals: x, y = r.choice(vals), r.choice(vals); return f"[[{x} substringToIndex:{x}.length / 2] stringByAppendingString:{y}]", lambda e: (e[x][:len(e[x]) // 2] + e[y])[:]
        if k == 6 and arrs: a = r.choice(arrs); i = r.randrange(9); return f"{a}[{i} % {a}.count]", lambda e: e[a][i % len(e[a])]
        if k == 7 and vals: x = r.choice(vals); return f"[T same:{x}]", lambda e: e[x]
        if k == 8 and vals: x = r.choice(vals); return f"[T pick:{x} or:@\"or\"]", lambda e: e[x] if len(e[x]) > 3 else "or"
        t = r.choice(["", "a", "bc", "defg", "hello there"]); return f'@"{t}"', lambda e: t
    def block(ind, vals, mine, arrs, own, depth, steps):
        """`mine` are the variables of this pool, which can be given another string here."""
        code, acts, vals, mine, arrs, own = [], [], list(vals), list(mine), list(arrs), list(own)
        def do(line, act): code.append(ind + line); acts.append(act)
        for _ in range(steps):
            k = r.randrange(13)
            if k <= 1 or not mine:
                (t, f), x = text(vals, arrs), new(); do(f"WYVString {x} = {t};", lambda e, x=x, f=f: e.__setitem__(x, f(e))); vals.append(x); mine.append(x)
            elif k <= 5: (t, f), x = text(vals, arrs), r.choice(mine); do(f"{x} = {t};", lambda e, x=x, f=f: e.__setitem__(x, f(e)))
            elif k == 6: (t, f), a = text(vals, arrs), new("a"); do(f"WYVMutableArray<WYVString> *{a} = [WYVMutableArray<WYVString> array]; [{a} addObject:{t}];", lambda e, a=a, f=f: e.__setitem__(a, [f(e)])); arrs.append(a); own.append(a)
            elif k == 7 and own: (t, f), a = text(vals, arrs), r.choice(own); do(f"[{a} addObject:{t}];", lambda e, a=a, f=f: e[a].append(f(e)))
            elif k == 8 and depth < 3:
                x, n = r.choice(vals), r.randrange(5)
                (c1, a1), (c2, a2) = block(ind + "    ", vals, mine, arrs, own, depth + 1, r.randrange(1, 4)), block(ind + "    ", vals, mine, arrs, own, depth + 1, r.randrange(1, 4))
                code.extend([f"{ind}if ({x}.length > {n}) {{", *c1, ind + "} else {", *c2, ind + "}"])
                acts.append(lambda e, x=x, n=n, a1=a1, a2=a2: [a(e) for a in (a1 if len(e[x]) > n else a2)])
            elif k == 9 and depth < 3:
                n, i = r.randrange(1, 4), new("i"); c, b = block(ind + "    ", vals, mine, arrs, own, depth + 1, r.randrange(1, 4))
                code.extend([f"{ind}for (int {i} = 0; {i} < {n}; {i}++) {{", *c, ind + "}"]); acts.append(lambda e, n=n, b=b: [a(e) for _ in range(n) for a in b])
            elif k == 10 and depth < 3:
                c, b = block(ind + "    ", vals, [], arrs, [], depth + 1, r.randrange(1, 5)); code.extend([ind + "@autoreleasepool {", *c, ind + "}"]); acts.append(lambda e, b=b: [a(e) for a in b])
            elif k == 11 and arrs:
                a, x = r.choice(arrs), new(); y = r.choice(mine)
                code.append(f"{ind}for (WYVString {x} in {a}) {{ if ({x}.length % 2 == 0) {{ {y} = {x}; }} }}")
                acts.append(lambda e, a=a, y=y: [e.__setitem__(y, s) for s in list(e[a]) if len(s) % 2 == 0])
            else: x = r.choice(vals); do(f'WYVLog(@"{x} %@", {x});', lambda e, x=x: e["out"].append(f"{x} {e[x]}"))
        for x in vals: do(f'WYVLog(@"%@ %zu", {x}, {x}.length);', lambda e, x=x: e["out"].append(f"{e[x]} {len(e[x])}"))
        return code, acts
    code, acts = block("    ", [], [], [], [], 0, r.randrange(5, 22))
    e = {"out": []}
    for a in acts: a(e)
    head = """@interface T
+ (WYVString)same:(WYVString)s;
+ (WYVString)pick:(WYVString)s or:(WYVString)t;
@end
@implementation T
+ (WYVString)same:(WYVString)s { WYVString a = @""; for (int i = 0; i < 3; i++) { a = i == 1 ? 1 == 1 : NO; } return a; }
+ (WYVString)pick:(WYVString)s or:(WYVString)t { WYVString a = t; if (s.length > 3) { a = s; } return a; }
@end
""".replace("a = i == 1 ? 1 == 1 : NO;", "if (i == 1) { a = s; }")
    return head + "int main(void)\n{\n" + "\n".join(code) + "\n    return 0;\n}\n", "".join(l + "\n" for l in e["out"])
