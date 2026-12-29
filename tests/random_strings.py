"""Random programs with strings as properties. What they print is the same whether each struct has its own, or a copy shares them."""
import random

HEAD = """@interface P : Struct
@property String *name;
@property int n;
@property String *more;
@property MutableArray<int> *xs;
@end
@interface Q : Struct
@property P p;
@property String *tag;
@end
@interface P ()
- (String *)title;
- (String *)longer;
- (int)rename:(String *)s;
- (String *)renamed:(String *)s;
- (P)with:(String *)s;
- (int)among:(MutableArray<P> *)ps with:(String *)s;
- (void)swap;
- (int)over:(String *)s;
- (int)through:(String *)s;
- (String *)marked;
- (void)loop:(int)n;
@end
@interface T
+ (String *)same:(String *)s;
+ (String *)of:(P)p;
+ (String *)last:(Array<P> *)ps;
+ (String *)either:(String *)a or:(String *)b first:(BOOL)first;
+ (void)all:(MutableArray<P> *)ps to:(String *)s;
+ (int)sum:(String *)s;
+ (P)twice:(P)p;
@end
@implementation P
- (String *)title { return self.name; }
- (String *)longer { return [self.name stringByAppendingString:self.more]; }
- (int)rename:(String *)s { self.name = @"--------"; self.more = s; self.name = s; return [T sum:s]; }
- (String *)renamed:(String *)s { String *old = self.name; self.name = s; self.n += 1; return old; }
- (P)with:(String *)s { P q = self; q.more = q.name; q.name = s; return q; }
- (int)among:(MutableArray<P> *)ps with:(String *)s { String *mine = self.name; ps[0].name = @"among"; ps[1].more = mine; self.more = s; return [T sum:mine] * 3 + [T sum:s]; }
- (int)over:(String *)s { self.name = @"~~~~~~~~~~~~"; self.more = @"^^^^^^^^^^^^"; return [T sum:s]; }
- (int)through:(String *)s { int k = [self over:s]; return k * 3 + [T sum:s]; }
- (String *)marked { self.name = @"############"; self.n += 1; return @"!"; }
- (void)swap { String *a = self.name; self.name = self.more; self.more = a; }
- (void)loop:(int)n { String *seen = @"-"; for (int i = 0; i < n; i++) { @autoreleasepool { self.name = [String stringWithFormat:@"%@%d", seen, i]; self.more = self.name; } if (i % 2 == 0) { seen = self.more; } self.more = @"x"; } self.more = seen; }
@end
@implementation T
+ (String *)same:(String *)s { return s; }
+ (String *)of:(P)p { return p.name; }
+ (String *)last:(Array<P> *)ps { return ps[ps.count - 1].name; }
+ (String *)either:(String *)a or:(String *)b first:(BOOL)first { if (first) { return a; } return b; }
+ (void)all:(MutableArray<P> *)ps to:(String *)s { for (UInteger i = 0; i < ps.count; i++) { ps[i].name = s; ps[i].more = ps[0].name; } }
+ (int)sum:(String *)s { int k = 0; for (UInteger i = 0; i < s.length; i++) { k = k * 7 % 10007 + s[i]; } return k; }
+ (P)twice:(P)p { P q = p; q.name = [p.name stringByAppendingString:p.name]; if (q.name.length > 40) { q.name = [q.name substringFrom:3 length:9]; } return q; }
@end
"""

def program(seed):
    r = random.Random(seed); names = [0]
    def fresh(): names[0] += 1; return f"v{names[0]}"
    def struct(): return r.choice(["a", "b", "ps[0]", "ps[1]", "q.p"])
    def literal(): return '@"' + "".join(r.choice("abcdefgh ") for _ in range(r.randint(0, 14))) + '"'
    def text(seen, deep=0):
        """A string: of a struct, a part of one, what a method gives back, or a variable."""
        k = r.randint(0, 17 if deep < 2 else 6); p = struct()
        if k <= 2: return f"{p}.{r.choice(['name', 'more'])}"
        if k == 3: return literal()
        if k == 4: return r.choice(seen) if seen else literal()
        if k == 5: return "q.tag"
        if k == 6: return f"[{p} title]"
        if k == 7: return f"[{text(seen, deep + 1)} stringByAppendingString:{literal()}]"
        if k == 8: return f"[T same:{text(seen, deep + 1)}]"
        if k == 9: return f"[T of:{r.choice(['a', 'b'])}]"
        if k == 10: return "[T last:ps]"
        if k == 11: return f"[T either:{text(seen, deep + 1)} or:{text(seen, deep + 1)} first:{r.choice(['YES', 'NO'])}]"
        if k == 12: return f"[{p} longer]"
        if k == 13: return f"[{p} renamed:{text(seen, deep + 1)}]"
        if k == 14: return f'[String stringWithFormat:@"%@.%d", {text(seen, deep + 1)}, {r.randint(0, 99)}]'
        if k == 15: return f"[{text(seen, deep + 1)} stringByTrimmingWhitespace]"
        if k == 16: return f"[{p}.name substringToIndex:{p}.name.length / 2]"
        return f"[{p}.more substringFromIndex:{p}.more.length / 3]"
    def block(depth, seen, outer):
        seen = list(seen); mine = []; out = []
        pad = "    " * (depth + 1)
        for _ in range(r.randint(3, 9)):
            k = r.randint(0, 29); p, o = struct(), struct()
            if k <= 3: x = fresh(); out.append(f"String *{x} = {text(seen)};"); seen.append(x); mine.append(x)
            elif k == 4 and mine: out.append(f"{r.choice(mine)} = {text(seen)};")
            elif k <= 8: out.append(f"{p}.{r.choice(['name', 'more'])} = {text(seen)};")
            elif k == 9: out.append(f"q.tag = {text(seen)};")
            elif k == 10: out.append(f"{p} = {o};")
            elif k == 11: x = fresh(); out.append(f"P {x} = {p}; {p} = {o}; {o} = {x};")
            elif k == 12: out.append(f'{{ int t = [{p} rename:{text(seen)}]; Log(@"%d", t); }}')
            elif k == 13: out.append(f'{{ int t = [{p} among:ps with:{text(seen)}]; Log(@"%d", t); }}')
            elif k == 14: out.append(f"[{p} swap];")
            elif k == 15: out.append(f"[T all:ps to:{text(seen)}];")
            elif k == 16: out.append(f"{p} = [{o} with:{text(seen)}];")
            elif k == 17: out.append(f"{p} = [T twice:{r.choice(['a', 'b'])}];")
            elif k == 18: out.append(f"[ps addObject:{p}];")
            elif k == 19: out.append("if (ps.count > 3) { [ps removeLastObject]; }")
            elif k == 20: out.append(f"[words addObject:{text(seen)}]; d[{p}.name] = {o}.more; Log(@\"%@ %@\", words[words.count - 1], d[{p}.name]);")
            elif k == 21: out.append("[ps sortUsingComparator:^(P x, P y) { return [x.name compare:y.name]; }];")
            elif k == 22: out.append(f"[{p} loop:{r.randint(0, 5)}];")
            elif k == 23: x = fresh(); out.append(f'for (P {x} in ps) {{ String *s = {x}.name; {r.choice(["", f"{p}.name = s; ", f"ps[0].more = {x}.more; "])}Print(@"<%@ %@>", s, {x}.more); }} Log(@"");')
            elif k == 25: x = fresh(); out.append(f"{{ P {x} = {p}; [ps removeAllObjects]; [ps addObject:{r.choice(['a', 'b', 'q.p'])}]; [ps addObject:{x}]; }}")
            elif k == 26: out.append(f"{p} = (P){{{text(seen)}, {r.randint(0, 9)}, {text(seen)}}};")
            elif k == 27: out.append(f"if (ps.count > 2) {{ [ps removeLastObject]; }} [ps addObject:(P){{{text(seen)}, 1, {text(seen)}}}];")
            elif k == 28: out.append(f"[{p}.xs addObject:{r.randint(0, 9)}]; {o}.xs = {p}.xs;")
            elif depth < 3:
                body = block(depth + 1, seen, outer)
                i = fresh(); out.append(r.choice(["@autoreleasepool {", "if (a.n < 1000) {", f"for (int {i} = 0; {i} < {r.randint(1, 4)}; {i}++) {{", f"for (int {i} = 0; {i} < 3; {i}++) {{ @autoreleasepool {{"]))
                two = out[-1].count("{") == 2; out.extend("    " + l for l in body); out.append("} }" if two else "}")
            if r.random() < .3: p = struct(); out.append(f'{{ int t = [{p} {r.choice(["over", "through"])}:{r.choice([p + ".name", p + ".more", "[" + p + " title]", "[T same:" + p + ".more]", "[" + p + ".name substringToIndex:" + p + ".name.length / 2]"])}]; Log(@"%d", t); }}')
            if r.random() < .3: p = struct(); out.append(f'Log(@"%@ %@ %@ %zu", {r.choice([p + ".name", "[" + p + ".name substringFromIndex:" + p + ".name.length / 2]", "ps[1].name", "[" + p + ".name stringByTrimmingWhitespace]"])}, [{r.choice([p, "ps[1]"])} marked], {p}.name, {p}.name.length);')
            if r.random() < .3: p = struct(); out.append(f'Log(@"%@ %@ %@", {r.choice(["[T same:" + p + ".name]", "[" + p + " title]", "[T either:" + p + ".name or:" + p + ".more first:YES]"])}, [{p} marked], {p}.name);')
            if r.random() < .5: out.append(f'Log(@"%@|%@|%@|%d|%@", {text(seen)}, {text(seen)}, {r.choice(seen) if seen else p + ".name"}, {p}.n + (int){o}.xs.count, {o}.more);')
            for x in ("a", "b", "q.p"):
                if r.random() < .15: out.append(f"if ({x}.name.length > 60) {{ {x}.name = [{x}.name substringFrom:5 length:20]; }} if ({x}.more.length > 60) {{ {x}.more = [{x}.more substringToIndex:9]; }}")
        out.append("for (UInteger i = 0; i < ps.count; i++) { if (ps[i].name.length > 60) { ps[i].name = [ps[i].name substringToIndex:7]; } if (ps[i].more.length > 60) { ps[i].more = @\"cut\"; } }")
        for x in seen[-4:]: out.append(f'Log(@"%@", {x});')
        return out
    first = 'P a = [P new]; P b = [P new]; Q q = [Q new]; MutableArray<P> *ps = [MutableArray array]; a.name = @"first"; b.more = @"second one"; [ps addObject:a]; [ps addObject:b]; MutableArray<String *> *words = [MutableArray array]; MutableDictionary<String *, String *> *d = [MutableDictionary dictionary];'
    last = 'for (P p in ps) { Log(@"%@ %@ %d", p.name, p.more, p.n); } Log(@"%@ %@ %@ %@ %@", a.name, a.more, b.name, q.p.name, q.tag); for (String *w in words) { Print(@"%@,", w); } Log(@"%zu", d.count);'
    return HEAD + "int main(void)\n{\n    " + "\n    ".join([first, *block(0, [], []), last, "return 0;"]) + "\n}\n"

def shared(text): return text.replace("@property String", "@property (strong) String")
