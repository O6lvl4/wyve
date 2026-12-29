"""Random programs whose methods make arrays of strings, numbers and structs from others and return them, and what they print."""
import random

HEAD = """@interface P : Struct
@property int k;
@property String *name;
@property Array<int> *xs;
%s
@end
@interface T
%s
@end
@implementation P
%s
@end
@implementation T
%s
@end
int main(void) {
"""
# for each type: how it is written, the methods from an array (and a number) to one, and the same in Python
ON_P = [("- (Array<String *> *)twice", "{ return @[self.name, self.name]; }"), ("- (Array<int> *)all", "{ return self.xs; }")]
WORDS = [
    ("rest", "{ MutableArray<String *> *r = [MutableArray array]; for (UInteger i = (UInteger)n; i < a.count; i++) { [r addObject:a[i]]; } return r; }", lambda a, n: a[n:]),
    ("more", "{ MutableArray<String *> *r = [a mutableCopy]; for (int i = 0; i < n; i++) { [r addObject:[String stringWithFormat:@\"n%d\", i]]; } return r; }", lambda a, n: a + [f"n{i}" for i in range(n)]),
    ("some", "{ if (a.count > (UInteger)n) { return @[a[(UInteger)n], @\"one\"]; } return a; }", lambda a, n: [a[n], "one"] if len(a) > n else a),
    ("ends", "{ MutableArray<String *> *r = [MutableArray array]; for (String *s in a) { [r addObject:[s stringByAppendingString:@\"!\"]]; if (r.count > 5) { return r; } } @autoreleasepool { [r addObject:[String stringWithFormat:@\"%d\", n]]; } return r; }",
     lambda a, n: [s + "!" for s in a[:6]] + ([] if len(a) > 5 else [str(n)])),
    ("again", "{ if (n == 0) { return a; } MutableArray<String *> *r = [[self again:a n:n - 1] mutableCopy]; [r insertObject:@\"g\" atIndex:0]; return r; }", lambda a, n: ["g"] * n + a),
    ("change", "{ MutableArray<String *> *r = [MutableArray array]; for (String *s in a) { [r addObject:s]; } if (n > 1) { if (r.count > 0) { return @[@\"new\", r[0]]; } return @[@\"new\", @\"none\"]; } [r addObject:@\"z\"]; return r; }",
     lambda a, n: ["new", a[0] if a else "none"] if n > 1 else a + ["z"]),
]
STRUCTS = [
    ("made", "{ MutableArray<P> *r = [MutableArray array]; for (String *s in a) { P p = {n, s}; p.xs = @[n, (int)s.length]; [r addObject:p]; } return r; }", lambda a, n: [(n, s, [n, len(s)]) for s in a]),
    ("firsts", "{ MutableArray<P> *r = [T made:a n:n]; while (r.count > 2) { [r removeLastObject]; } return r; }", lambda a, n: [(n, s, [n, len(s)]) for s in a[:2]]),
]


def program(seed):
    r = random.Random(seed); out = []; want = []; names = {"w0": ["a", "bb", "ccc"]}
    out.append('    Array<String *> *w0 = @[@"a", @"bb", @"ccc"];')

    def words(depth):
        """An expression for an array of strings, and what is in it"""
        if depth == 0 or r.random() < 0.3:
            x = r.choice(list(names)); return x, list(names[x])
        (e, a), (f, _, g), n = words(depth - 1), r.choice(WORDS), r.randrange(4)
        return f"[T {f}:{e} n:{n}]", list(g(a, n))

    for i in range(1, 22):
        e, a = words(r.randrange(1, 4))
        if len(a) > 40: continue
        op = r.choice(["name", "name", "count", "join", "loop", "at", "structs", "struct", "change", "pool"])
        if op == "name" and e.startswith("["): out.append(f"    Array<String *> *w{i} = {e};"); names[f"w{i}"] = a
        elif op == "count": out.append(f'    Log(@"%lu", {e if e.startswith("[") else e}.count);'); want.append(str(len(a)))
        elif op == "join" and a: out.append(f'    Log(@"%@", [{e} componentsJoinedByString:@"+"]);'); want.append("+".join(a))
        elif op == "loop": out.append(f'    for (String *s in {e}) {{ Print(@"%@;", s); }}\n    Log(@"");'); want.append("".join(s + ";" for s in a))
        elif op == "at" and a: k = r.randrange(len(a)); out.append(f'    Log(@"%@", {e}[{k}]);'); want.append(a[k])
        elif op in ("structs", "struct"):
            f, _, g = r.choice(STRUCTS); n = r.randrange(5); ps = g(a, n)
            if op == "structs":
                out.append(f'    for (P p in [T {f}:{e} n:{n}]) {{ Print(@"%d%@%lu ", p.k, p.name, p.xs.count); }}\n    Log(@"");'); want.append("".join(f"{k}{s}{len(xs)} " for k, s, xs in ps))
            elif ps:
                out.append(f'    {{ P p = [T {f}:{e} n:{n}].lastObject; Log(@"%@ %d %lu", [p twice][1], [p all][1], [p all].count); }}'); k, s, xs = ps[-1]; want.append(f"{s} {xs[1]} {len(xs)}")
        elif op == "change" and e.startswith("["):
            # what is returned is one of its own
            x = r.choice(list(names)); out.append(f'    {{ MutableArray<String *> *m = [{e} mutableCopy]; [m addObject:@"m"]; [m removeObjectAtIndex:0]; Log(@"%lu %lu", m.count, {x}.count); }}'); want.append(f"{len(a)} {len(names[x])}")
        elif op == "pool" and a and e.startswith("["): out.append(f'    @autoreleasepool {{ Array<String *> *v = {e}; Log(@"%@", v.lastObject); }}'); want.append(a[-1])
    says = [f"+ ({'Array<String *>' if fs is WORDS else 'MutableArray<P>'} *){f}:(Array<String *> *)a n:(int)n" for fs in (WORDS, STRUCTS) for f, _, _ in fs]
    does = [b for fs in (WORDS, STRUCTS) for _, b, _ in fs]
    head = HEAD % ("\n".join(s + ";" for s, _ in ON_P), "\n".join(s + ";" for s in says), "\n".join(f"{s} {b}" for s, b in ON_P), "\n".join(f"{s} {b}" for s, b in zip(says, does)))
    return head + "\n".join(out) + "\n    return 0;\n}\n", "".join(w + "\n" for w in want)
