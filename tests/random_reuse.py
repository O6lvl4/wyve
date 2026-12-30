"""Programs by chance that put strings into arrays and dictionaries and take them out again, with what they print.

Some hold on to a string that they took out while others go in. The array has to be as in Python either way, whether
the compiler uses the bytes of what is gone again or not."""
import random

def program(seed):
    r = random.Random(seed); q = [f"start {i}" for i in range(4)]; d = {"stay": 1}; out = []; lines = []; names = [0]
    holds = seed % 3 == 0  # only some hold strings where others go in: in the others the bytes are used again
    def text(): return "".join(r.choice("abcdefg ") for _ in range(r.choice([0, 1, 5, 17, 40])))
    def new(): names[0] += 1; return f"v{names[0]}"
    def churn(pad):
        """Enough that what is gone is more than what is there."""
        n, i = r.randint(40, 90), new(); word = text(); how = r.randint(0, 3); at = r.randrange(len(q))
        made = f'[String stringWithFormat:@"{word}%d", {i}]'; last = f"{word}{n - 1}"
        body = {0: f"[q addObject:{made}]; [q removeObjectAtIndex:0];", 1: f"q[{at}] = {made};", 2: f"[q addObject:{made}]; [q removeLastObject];",
                3: f"String *k{i} = {made}; d[k{i}] = {i}; [d removeObjectForKey:k{i}];"}[how]
        if how == 0:
            for k in range(n): q.append(f"{word}{k}"); q.pop(0)
        if how == 1: q[at] = last
        if how == 3:
            for k in range(n): d.pop(f"{word}{k}", None)
        return f"{pad}for (int {i} = 0; {i} < {n}; {i}++) {{ {body} }}"
    def one(pad):
        at, to = r.randrange(len(q)), r.randrange(len(q)); how = r.randint(0, 9); w = text()
        if how == 0: q[at] = q[to]; return f"{pad}q[{at}] = q[{to}];"
        if how == 1: q.append(q[at]); return f"{pad}[q addObject:q[{at}]];"
        if how == 2: q.insert(at, w); return f'{pad}[q insertObject:@"{w}" atIndex:{at}];'
        if how == 3 and len(q) > 2: del q[at]; return f"{pad}[q removeObjectAtIndex:{at}];"
        if how == 4: q[at], q[to] = q[to], q[at]; return f"{pad}[q exchangeObjectAtIndex:{at} withObjectAtIndex:{to}];"
        if how == 5: q.sort(); return f"{pad}[q sort];"
        if how == 6: d[q[at]] = d.get(q[at], 0) + 1; return f"{pad}d[q[{at}]] += 1;"
        if how == 7: q[at] = q[to] + w; return f'{pad}q[{at}] = [q[{to}] stringByAppendingString:@"{w}"];'
        if how == 8: q[at] = q[at][:3]; return f"{pad}if (q[{at}].length > 3) {{ q[{at}] = [q[{at}] substringToIndex:3]; }}"
        v = new(); out.append(q[at]); return f'{pad}{{ String *{v} = q[{at}]; Log(@"%@", {v}); }}'
    def show(pad):
        out.append("|".join(q)); out.append(f"{len(d)} {sum(d.values())} {d['stay']}")
        k = new(); return f'{pad}Log(@"%@", [q componentsJoinedByString:@"|"]); {{ int {k} = 0; for (String *k in d) {{ {k} += d[k]; }} Log(@"%zu %d %d", d.count, {k}, d[@"stay"]); }}'
    for _ in range(r.randint(8, 14)):
        if holds and r.random() < .5:
            at = r.randrange(len(q)); v, was = new(), q[at]; part = r.random() < .5
            lines.append(f"    {{\n        String *{v} = " + (f"[q[{at}] stringByTrimmingCharactersInSet:[CharacterSet whitespaceCharacterSet]];" if part else f"q[{at}];"))
            lines += [one("        "), churn("        "), f'        Log(@"[%@]", {v});\n    }}']; out.append(f"[{was.strip(' ') if part else was}]")
            continue
        lines += [one("    "), churn("    ")]
        if r.random() < .5: lines.append(show("    "))
    lines.append(show("    "))
    head = 'int main(void)\n{\n    MutableArray<String *> *q = [MutableArray array];\n    for (int i = 0; i < 4; i++) { [q addObject:[String stringWithFormat:@"start %d", i]]; }\n    MutableDictionary<int> *d = [MutableDictionary dictionary]; d[@"stay"] = 1;\n'
    return head + "\n".join(lines) + "\n    return 0;\n}\n", "\n".join(out) + "\n"
