"""Random programs with arrays of arrays of arrays, of numbers or of strings, in a variable, a struct and an element; what is right, Python says."""
import copy, random

HEAD = """@interface Box : Struct
@property MutableArray<MutableArray<MutableArray<int> *> *> *c;
@end
@implementation Box
@end
@interface Tell
+ (void)all:(Array<Array<Array<int> *> *> *)c;
+ (void)more:(MutableArray<MutableArray<MutableArray<int> *> *> *)c with:(int)x;
@end
@implementation Tell
+ (void)all:(Array<Array<Array<int> *> *> *)c {
    for (Array<Array<int> *> *p in c) { for (Array<int> *r in p) { for (int x in r) { Print(@"%d,", x); } Print(@";"); } Print(@"/"); }
    Log(@"%zu", c.count);
}
+ (void)more:(MutableArray<MutableArray<MutableArray<int> *> *> *)c with:(int)x { [c[0] addObject:@[x, x]]; [c.lastObject addObject:@[x]]; }
@end
"""


def of_strings(text):
    """The same program with strings for the numbers."""
    for a, b in (("Array<int>", "Array<String *>"), ("with:(int)x", "with:(String *)x"), ("(int x in", "(String *x in"), ('Print(@"%d,"', 'Print(@"%@,"'), ('Log(@"%d %zu %zu %d"', 'Log(@"%@ %zu %zu %@"')):
        text = text.replace(a, b)
    return text


def program(seed, strings=False):
    r = random.Random(seed)
    # of different lengths, so that some take the place of others and some do not fit there
    value = (lambda: r.choice("abcdefgh") * r.randrange(1, 12)) if strings else (lambda: r.randrange(90))
    say = (lambda x: f'@"{x}"') if strings else str
    cubes, b, out = {"c": [], "b.c": [], "v[0].c": []}, [], []
    row = lambda: [value() for _ in range(r.randint(1, 3))]
    lit = lambda w: "@[" + ", ".join(lit(x) if isinstance(x, list) else say(x) for x in w) + "]"

    def show(n):
        b.append(f"[Tell all:{n}];")
        out.append("".join("".join("".join(f"{x}," for x in w) + ";" for w in p) + "/" for p in cubes[n]) + str(len(cubes[n])))

    for step in range(r.randint(25, 45)):
        n = r.choice(list(cubes))
        c, x, s, what = cubes[n], value(), None, r.randrange(22)
        y = say(x)
        i = r.randrange(len(c)) if c else 0
        j = r.randrange(len(c[i])) if c and c[i] else None
        k = r.randrange(len(c[i][j])) if j is not None and c[i][j] else None
        if what < 3 or not c:
            p = [row() for _ in range(r.randint(1, 2))]; s = f"[{n} addObject:{lit(p)}];"; c.append(p)
        elif what < 6:
            w = row(); s = f"[{n}[{i}] addObject:{lit(w)}];"; c[i].append(w)
        elif what < 9 and j is not None:
            s = f"[{n}[{i}][{j}] addObject:{y}];"; c[i][j].append(x)
        elif what == 9 and k is not None:
            s = f"{n}[{i}][{j}][{k}] = {y};"; c[i][j][k] = x
        elif what == 10 and k is not None and not strings:
            s = f"{n}[{i}][{j}][{k}] += {x};"; c[i][j][k] += x
        elif what == 11 and k is not None:
            s = f"[{n}[{i}][{j}] removeObjectAtIndex:{k}];"; del c[i][j][k]
        elif what == 12 and j is not None:
            s = f"[{n}[{i}] removeObjectAtIndex:{j}];"; del c[i][j]
        elif what == 13:
            s = f"[{n} removeObjectAtIndex:{i}];"; del c[i]
        elif what == 14 and j is not None:
            w = row(); s = f"{n}[{i}][{j}] = {lit(w)};"; c[i][j] = w
        elif what == 15:
            p = [row()]; s = f"{n}[{i}] = {lit(p)};"; c[i] = p
        elif what == 16 and len(c) < 6:
            h = r.randrange(len(c)); s = f"[{n} addObject:{n}[{h}]];"; c.append(copy.deepcopy(c[h]))
        elif what == 17:
            h = r.randrange(len(c)); s = f"{n}[{i}] = {n}[{h}];"; c[i] = copy.deepcopy(c[h])
        elif what == 18 and n == "c":
            s = f"[Tell more:c with:{y}];"; c[0].append([x, x]); c[-1].append([x])
        elif what == 19 and k is not None:
            s = f'Log(@"%d %zu %zu %d", {n}[{i}][{j}][{k}], {n}[{i}].count, {n}[{i}][{j}].count, {n}[{i}][{j}].lastObject);'
            out.append(f"{c[i][j][k]} {len(c[i])} {len(c[i][j])} {c[i][j][-1]}")
        elif what == 20 and j is not None and not strings:
            s = f"{{ MutableArray<int> *w = {n}[{i}][{j}]; [w addObject:{x}]; Log(@\"%zu\", {n}[{i}][{j}].count); }}"; c[i][j].append(x); out.append(str(len(c[i][j])))
        elif what == 21:
            m = r.choice(["b.c", "v[0].c"]); s = f"{m} = {n};"; cubes[m] = copy.deepcopy(c)
            if m == n:
                s = None
        if s:
            b.append("@autoreleasepool { %s }" % s if r.random() < 0.3 else s)
        if step % 9 == 8:
            show(n)
    for n in cubes:
        show(n)
    text = HEAD + "int main(void) {\n    MutableArray<MutableArray<MutableArray<int> *> *> *c = [MutableArray array];\n    Box b;\n    MutableArray<Box> *v = [MutableArray array];\n    [v addObject:b];\n    " + "\n    ".join(b) + "\n    return 0;\n}\n"
    return of_strings(text) if strings else text, "\n".join(out) + "\n"
