"""Methods where one name stands for variables of different kinds, by chance, and what they print, worked out along the way."""
import random
TOP='''@interface V : Struct
@property int k;
@property String *n;
@property MutableArray<int> *xs;
@end
@implementation V
@end
'''
KINDS=["int","double","str","v","arr","marr","mstr","dict","byte"]
class G:
    """The program as text, and what it prints, worked out along the way."""
    def __init__(s,seed):
        s.r=random.Random(seed); s.out=[]; s.said=[]; s.t=0; s.lv=0
        s.found=[(s.r.randrange(100),f"f{i}",[s.r.randrange(50) for _ in range(s.r.randrange(1,4))]) for i in range(3)]
        s.bytes=[s.r.randrange(256) for _ in range(4)]; s.names=[f"q{i}{s.r.randrange(9)}" for i in range(3)]
    def e(s,x): s.out.append(x)
    def show(s,x,k,v):
        if k=="int" or k=="byte": s.e(f'Log(@"%d", (int){x});'); s.said.append(str(v))
        elif k=="double": s.e(f'Log(@"%.2f", {x});'); s.said.append("%.2f"%v)
        elif k in("str","mstr"): s.e(f'Log(@"%@ %zu", {x}, {x}.length);'); s.said.append(f"{v} {len(v)}")
        elif k=="v":
            s.e(f'Log(@"%d %@ %d %zu", {x}.k, {x}.n, {x}.xs[0], {x}.xs.count);'); s.said.append(f"{v[0]} {v[1]} {v[2][0]} {len(v[2])}")
        elif k in("arr","marr"): s.e(f'Log(@"%@ %zu", [{x} componentsJoinedByString:@","], {x}.count);'); s.said.append(",".join(map(str,v))+f" {len(v)}")
        elif k=="dict": s.e(f'Log(@"%d %zu", {x}[@"a"], {x}.count);'); s.said.append(f"{v.get('a',0)} {len(v)}")
    def make(s,x,k):
        r=s.r; i=r.randrange(3); n=r.randrange(1,60)
        if k=="int":
            c=r.randrange(3)
            if c==0: s.e(f"int {x} = {n};"); return n
            if c==1: s.e(f"int {x} = self.found[{i}].k;"); return s.found[i][0]
            j=r.randrange(4); s.e(f"int {x} = {n}; {x} += (int)self.bytes[{j}];"); return n+s.bytes[j]
        if k=="byte": j=r.randrange(4); s.e(f"Byte {x} = self.bytes[{j}];"); return s.bytes[j]
        if k=="double": s.e(f"double {x} = {n}.25;"); return n+.25
        if k=="str":
            c=r.randrange(3)
            if c==0: s.e(f"String *{x} = self.names[{i}];"); return s.names[i]
            if c==1: s.e(f"String *{x} = self.found[{i}].n;"); return s.found[i][1]
            s.e(f'String *{x} = [String stringWithFormat:@"s%d", {n}];'); return f"s{n}"
        if k=="v": s.e(f"V {x} = self.found[{i}];"); f=s.found[i]; return [f[0],f[1],list(f[2])]
        if k=="arr": s.e(f"Array<int> *{x} = @[@{n}, @{n+1}];"); return [n,n+1]
        if k=="marr":
            if r.random()<.5: s.e(f"MutableArray<int> *{x} = [MutableArray array]; [{x} addObject:{n}];"); return [n]
            s.e(f"MutableArray<int> *{x} = [self.found[{i}].xs mutableCopy];"); return list(s.found[i][2])
        if k=="mstr": s.e(f'MutableString *{x} = [MutableString stringWithString:@"m"]; [{x} appendFormat:@"%d", {n}];'); return f"m{n}"
        s.e(f'MutableDictionary<String *, int> *{x} = [MutableDictionary dictionary]; {x}[@"a"] = {n};'); return {"a":n}
    def change(s,x,k,v):
        n=s.r.randrange(1,40); i=s.r.randrange(3); j=s.r.randrange(4)
        if k=="int":
            c=s.r.randrange(3)
            if c==0: s.e(f"{x} += (int)self.bytes[{j}];"); return v+s.bytes[j]
            if c==1: s.e(f"{x} = {x} * 2 + self.found[{i}].k;"); return v*2+s.found[i][0]
            s.e(f"{x} = {n};"); return n
        if k=="double": s.e(f"{x} = {x} + {n};"); return v+n
        if k=="byte": s.e(f"{x} = self.bytes[{j}];"); return s.bytes[j]
        if k=="str": s.e(f"{x} = self.names[{i}];"); return s.names[i]
        if k=="v":
            c=s.r.randrange(4)
            if c==0: s.e(f"{x}.k = {n};"); v[0]=n
            elif c==1: s.e(f"[{x}.xs addObject:{n}];"); v[2].append(n)
            elif c==2: s.e(f"{x}.n = self.names[{i}];"); v[1]=s.names[i]
            else: s.e(f"{x} = self.found[{i}];"); f=s.found[i]; return [f[0],f[1],list(f[2])]
            return v
        if k=="marr": s.e(f"[{x} addObject:{n}]; {x}[0] = {n+1};"); v.append(n); v[0]=n+1; return v
        if k=="mstr": s.e(f'[{x} appendString:@"z"];'); return v+"z"
        if k=="dict": s.e(f'{x}[@"a"] += {n};'); v["a"]+=n; return v
        return v
    def scope(s,depth,env):
        env=dict(env); own=set()
        for _ in range(s.r.randrange(3,8) if depth else 8):
            c=s.r.random() if depth else .9
            if c<.4 and set('xyz')-set(env):
                x=s.r.choice([y for y in "xyz" if y not in env]); k=s.r.choice(KINDS); own.add(x); env[x]=[k,s.make(x,k),s.lv]
            elif c<.65 and env:
                x=s.r.choice(sorted(env)); env[x][1]=s.change(x,*env[x][:2]) if env[x][2]==s.lv or env[x][0] in ('int','double','byte','marr','dict') else env[x][1]
            elif c<.8 and env: x=s.r.choice(sorted(env)); s.show(x,*env[x][:2])
            elif depth<3:
                how=s.r.choice(["{","@autoreleasepool {","if (self.found.count == 3) {","for (int once = 0; once < 1; once++) {"]); s.t+=1; how=how.replace("once",f"once{s.t}"); s.e(how); s.lv+=how[0]=='@'; s.scope(depth+1,env); s.lv-=how[0]=='@'; s.e("}")
        for x in sorted(own): s.show(x,*env[x][:2])
def program(seed, many=8):
    """`many` methods, and what they print."""
    parts, calls, want = [TOP], [], []
    for k in range(seed * many, seed * many + many):
        t = G(k); t.scope(0, {})
        parts.append(f"@interface C{k} : Struct\n@property MutableArray<V> *found;\n@property MutableArray<Byte> *bytes;\n@property MutableArray<String *> *names;\n- (void)go;\n@end\n@implementation C{k}\n- (void)go\n{{\n" + "\n".join(t.out) + "\n}\n@end\n")
        fill = "".join(f'{{ V v = [V new]; v.k = {a}; v.n = @"{b}"; ' + "".join(f"[v.xs addObject:{q}]; " for q in c) + "[c.found addObject:v]; } " for a, b, c in t.found) + "".join(f"[c.bytes addObject:{b}]; " for b in t.bytes) + "".join(f'[c.names addObject:@"{n}"]; ' for n in t.names)
        calls.append(f'{{ Log(@"#{k}"); C{k} c = [C{k} new]; {fill}[c go]; }}'); want += [f"#{k}"] + t.said
    return "".join(parts) + "int main(void) { @autoreleasepool {\n" + "\n".join(calls) + "\n} return 0; }\n", "\n".join(want) + "\n"
def pair(a, b, how, seed):
    """Two blocks beside each other, with an `x` of each kind."""
    t = G(seed)
    for k in (a, b): t.e(how); v = t.make("x", k); v = t.change("x", k, v); t.show("x", k, v); t.e("}")
    return TOP + "@interface C : Struct\n@property MutableArray<V> *found;\n@property MutableArray<Byte> *bytes;\n@property MutableArray<String *> *names;\n- (void)go;\n@end\n@implementation C\n- (void)go\n{\n" + "\n".join(t.out) + "\n}\n@end\nint main(void) { return 0; }\n"
