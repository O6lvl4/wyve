"""Random programs with arrays of arrays of strings that all can grow, in a variable and in a struct; what is right, Python says."""
import random

HEAD = """@interface Box : Struct
@property MutableArray<MutableArray<String *> *> *v;
@end
@implementation Box
@end
@interface Tell
+ (void)all:(Array<Array<String *> *> *)v;
+ (void)more:(MutableArray<MutableArray<String *> *> *)v with:(String *)s;
@end
@implementation Tell
+ (void)all:(Array<Array<String *> *> *)v {
    for (Array<String *> *row in v) { Print(@"%zu:", row.count); for (String *s in row) { Print(@"%@,", s); } Print(@" "); }
    Log(@"%zu", v.count);
}
+ (void)more:(MutableArray<MutableArray<String *> *> *)v with:(String *)s { [v addObject:@[s, s]]; [v.lastObject addObject:s]; }
@end
"""


def program(seed):
    r = random.Random(seed)
    words = ["", "a", "bb", "a word", "one that is a good deal longer", "z9"]
    all_, b, out = {"v": [], "b.v": []}, [], []

    def lit(xs):
        return "@[%s]" % ", ".join(f'@"{x}"' for x in xs) if xs else "[MutableArray array]"

    def show(n):
        b.append(f"[Tell all:{n}];")
        out.append("".join(f"{len(w)}:" + "".join(f"{x}," for x in w) + " " for w in all_[n]) + str(len(all_[n])))

    for step in range(r.randint(25, 45)):
        n = r.choice(("v", "b.v"))
        v, x, s, what = all_[n], r.choice(words), None, r.randrange(18)
        i = r.randrange(len(v)) if v else 0
        k = r.randrange(len(v[i])) if v and v[i] else None
        if what < 3 or not v:
            row = [r.choice(words) for _ in range(r.randint(0, 3))]
            s = f"[{n} addObject:{lit(row)}];"
            v.append(row)
        elif what < 7:
            s = f'[{n}[{i}] addObject:@"{x}"];'
            v[i].append(x)
        elif what == 7 and k is not None:
            s = f'{n}[{i}][{k}] = @"{x}";'
            v[i][k] = x
        elif what == 8 and k is not None:
            s = f"[{n}[{i}] removeObjectAtIndex:{k}];"
            del v[i][k]
        elif what == 9:
            m = r.choice([m for m in all_ if all_[m]])
            j = r.randrange(len(all_[m]))
            s = f"[{n} addObject:{m}[{j}]];"
            v.append(list(all_[m][j]))
        elif what == 10:
            j = r.randrange(len(v))
            s = f"{n}[{i}] = {n}[{j}];"
            v[i] = list(v[j])
        elif what == 11:
            s = f"[{n} removeObjectAtIndex:{i}];"
            del v[i]
        elif what == 12:
            s = f'for (MutableArray<String *> *row in {n}) {{ [row addObject:@"{x}"]; }}'
            for w in v:
                w.append(x)
        elif what == 13:
            s = f"[{n}[{i}] sort];"
            v[i].sort()
        elif what == 14 and all_["v"] is v:
            s = f'[Tell more:v with:@"{x}"];'
            v.append([x, x, x])
        elif what == 15:
            s = f'Log(@"%d %@", [{n}[{i}] containsObject:@"{x}"], [{n}[{i}] componentsJoinedByString:@"+"]);'
            out.append(f"{int(x in v[i])} {'+'.join(v[i])}")
        elif what == 16:
            s = f"{{ MutableArray<String *> *c{step} = [{n}[{i}] mutableCopy]; [c{step} addObject:@\"{x}\"]; {n}[{i}] = c{step}; }}"
            v[i].append(x)
        elif what == 17 and all_["b.v"]:
            s = f'{{ Box c{step} = b; [c{step}.v[0] addObject:@"{x}"]; Log(@"%zu %zu", c{step}.v[0].count, b.v[0].count); }}'
            out.append(f'{len(all_["b.v"][0]) + 1} {len(all_["b.v"][0])}')
        if s:
            b.append("@autoreleasepool { %s }" % s if r.random() < 0.3 else s)
        if step % 9 == 8:
            show(n)
    show("v")
    show("b.v")
    return HEAD + "int main(void) {\n    MutableArray<MutableArray<String *> *> *v = [MutableArray array];\n    Box b;\n    " + "\n    ".join(b) + "\n    return 0;\n}\n", "\n".join(out) + "\n"
