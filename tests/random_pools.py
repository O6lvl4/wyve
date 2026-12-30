"""Random programs whose arrays, strings and dictionaries grow in pools inside the one they are from, and what they print."""
import copy, random

HEAD = """typedef struct { int k; double d; } I;
@interface P : Struct
@property String *name;
@property MutableArray<int> *xs;
@property Array<int> *ys;
@end
@interface T
+ (int)sum:(Array<int> *)xs;
+ (void)fill:(MutableArray<int> *)xs to:(int)n;
+ (int)until:(MutableArray<int> *)xs at:(int)n;
+ (void)deep:(MutableArray<int> *)xs and:(MutableArray<int> *)ys;
+ (P)called:(P)p;
@end
@interface P ()
- (void)grow:(int)n;
@end
@implementation P
- (void)grow:(int)n { for (int i = 0; i < n; i++) { @autoreleasepool { [self.xs addObject:i]; self.name = [String stringWithFormat:@"%@%d", self.name, i]; } } }
@end
@implementation T
+ (int)sum:(Array<int> *)xs { int s = 0; for (int x in xs) { s = s * 3 % 1000003 + x; } return s; }
+ (void)fill:(MutableArray<int> *)xs to:(int)n { @autoreleasepool { for (int i = 0; i < n; i++) { [xs addObject:i]; } } }
+ (int)until:(MutableArray<int> *)xs at:(int)n { @autoreleasepool { for (int i = 0; i < 40; i++) { @autoreleasepool { [xs addObject:i]; if (i == n) { return xs[0] + 1; } } } } return -1; }
+ (void)deep:(MutableArray<int> *)xs and:(MutableArray<int> *)ys { @autoreleasepool { MutableArray<int> *t = [MutableArray array]; @autoreleasepool { [xs addObject:1]; [t addObjectsFromArray:xs]; [ys addObject:2]; } [ys addObjectsFromArray:t]; [T fill:xs to:2]; } }
+ (P)called:(P)p { P q = p; @autoreleasepool { q.name = [String stringWithFormat:@"<%@>", p.name]; [q.xs addObject:8]; } return q; }
@end
"""

def program(seed):
    r = random.Random(seed); new = lambda: {"name": "", "xs": [], "ys": []}
    env = {"a": [], "b": [], "is": [], "p": new(), "q": new(), "ps": [new()], "d": {}, "e": {}}; out = []; names = [0]
    pad = lambda depth: "    " * (depth + 1)
    def total(xs):
        s = 0
        for x in xs: s = s * 3 % 1000003 + x
        return s
    def place():
        k = r.choice(["p", "q", "ps[0]"]); return k, env["ps"][0] if k == "ps[0]" else env[k]
    def put(k, v):
        if k == "ps[0]": env["ps"][0] = v
        else: env[k] = v
    def show(lines, depth):
        x = r.choice(["a", "b"]); k, v = place()
        lines.append(pad(depth) + f'Log(@"%zu %d %@ %d %d %zu", {x}.count, [T sum:{x}], {k}.name, [T sum:{k}.xs], [T sum:{k}.ys], is.count);')
        out.append(f'{len(env[x])} {total(env[x])} {v["name"]} {total(v["xs"])} {total(v["ys"])} {len(env["is"])}')
        if r.random() < .4:
            i = r.randint(0, 9); lines.append(pad(depth) + f'Log(@"%zu %d %zu %@", d.count, d[@"k{i}"], e.count, e[@"k{i}"]);')
            out.append(f'{len(env["d"])} {env["d"].get(f"k{i}", 0)} {len(env["e"])} {env["e"].get(f"k{i}", "")}')
    def one(depth):
        """A statement that is run once, with what it does to the model."""
        x = r.choice(["a", "b"]); y = "b" if x == "a" else "a"; (k, v), (l, w) = place(), place(); i = r.randint(0, 9); how = r.randint(0, 19)
        if how <= 1: env[x].append(i); return f"[{x} addObject:{i}];"
        if how == 2: env[x].extend(env[y]); del env[x][300:]; return f"[{x} addObjectsFromArray:{y}]; while ({x}.count > 300) {{ [{x} removeLastObject]; }}"
        if how == 3: env[x].extend(range(i)); return f"[T fill:{x} to:{i}];"
        if how == 4:
            env[x].extend(range(i + 1)); names[0] += 1; out.append(str(env[x][0] + 1)); return f'int t{names[0]} = [T until:{x} at:{i}]; Log(@"%d", t{names[0]});'
        if how == 5:
            env[x].append(1); env[y].append(2); env[y].extend(env[x]); env[x].extend([0, 1]); return f"[T deep:{x} and:{y}];"
        if how == 6: v["name"] = f"n{i}"; return f'{k}.name = [String stringWithFormat:@"n%d", {i}];'
        if how == 7: v["xs"].append(i); return f"[{k}.xs addObject:{i}];"
        if how == 8: v["ys"] = [i, 2]; return f"{k}.ys = @[{i}, 2];"
        if how == 9: put(k, copy.deepcopy(w)); return f"{k} = {l};"
        if how == 10: v["xs"].extend(range(i)); v["name"] += "".join(map(str, range(i))); v["name"] = v["name"][:60]; return f"[{k} grow:{i}]; if ({k}.name.length > 60) {{ {k}.name = [{k}.name substringFrom:0 length:60]; }}"
        if how == 11: put(k, {"name": ("<" + w["name"] + ">"), "xs": w["xs"] + [8], "ys": list(w["ys"])}); return f"{k} = [T called:{l}];"
        if how == 12: env["ps"].append(copy.deepcopy(v)); return f"[ps addObject:{k}];"
        if how == 13: env["is"].append(i); return f"[is addObject:(I){{{i}, 0.5}}];"
        if how == 14: env["d"][f"k{i}"] = env["d"].get(f"k{i}", 0) + 1; return f'd[[String stringWithFormat:@"k%d", {i}]] += 1;'
        if how == 15: env["e"][f"k{i}"] = v["name"]; return f'e[[String stringWithFormat:@"k%d", {i}]] = {k}.name;'
        if how == 16: v["xs"] = list(env[x]); return f"{k}.xs = {x};"
        if how == 17: env[x].extend(v["xs"]); del env[x][300:]; return f"[{x} addObjectsFromArray:{k}.xs]; while ({x}.count > 300) {{ [{x} removeLastObject]; }}"
        if how == 18:
            if env[x]: env[x].pop(); env[x].append(i)
            return f"if ({x}.count > 0) {{ [{x} removeLastObject]; [{x} addObject:{i}]; }}"
        n = r.randint(1, 30); stop = r.randint(0, 30); names[0] += 1; j = f"j{names[0]}"
        env[x].extend(range(min(n, stop + 1))); v["xs"].extend(range(min(n, stop)))
        return f"for (int {j} = 0; {j} < {n}; {j}++) {{ @autoreleasepool {{ [{x} addObject:{j}]; if ({j} == {stop}) {{ break; }} [{k}.xs addObject:{j}]; }} }}"
    left = [70]
    def block(depth):
        lines = []
        for _ in range(r.randint(2, 7)):
            # it is all one function, and clang takes more than twice as long for one that is twice as long
            if left[0] == 0: break
            left[0] -= 1
            if depth < 4 and r.random() < .35: lines += [pad(depth) + "@autoreleasepool {", *block(depth + 1), pad(depth) + "}"]
            else: lines.append(pad(depth) + one(depth))
            if r.random() < .3: show(lines, depth)
        return lines
    body = block(0) + block(0)
    for _ in range(4): show(body, 0)
    first = "MutableArray<int> *a = [MutableArray array]; MutableArray<int> *b = [MutableArray array]; MutableArray<I> *is = [MutableArray array]; P p = [P new]; P q = [P new];\n" \
            "    MutableArray<P> *ps = [MutableArray array]; [ps addObject:p];\n    MutableDictionary<String *, int> *d = [MutableDictionary dictionary]; MutableDictionary<String *, String *> *e = [MutableDictionary dictionary];"
    head = HEAD.replace("@property Array<int> *ys", "@property (strong) Array<int> *ys") if seed % 3 == 0 else HEAD
    return head + "int main(void)\n{\n    " + first + "\n" + "\n".join(body) + "\n    return 0;\n}\n", "\n".join(out) + "\n"
