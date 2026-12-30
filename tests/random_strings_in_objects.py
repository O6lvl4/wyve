"""Strings in the arrays of an object, by chance: random_strings_in_objects.py WYVEC SEED

The same steps run on lists in Python. On a Mac the allocator writes over what is freed, and looks at itself now and then."""
import os, random, subprocess, sys, tempfile
from pathlib import Path
TOP = '''@interface P : Struct
@property int k;
@property String *a;
@property BOOL f;
@property String *b;
@end
@implementation P
@end
@interface N : Object
@property (strong) MutableArray<P> *ps;
@property (strong) MutableArray<String *> *ss;
@end
@implementation N
@end
@interface T
+ (void)show:(N *)n;
+ (N *)twin:(N *)n;
@end
@implementation T
+ (void)show:(N *)n { Print(@"%d %d:", (int)n.ps.count, (int)n.ss.count); for (P p in n.ps) { Print(@"%d%@%d%@,", p.k, p.a, p.f, p.b); } for (String *s in n.ss) { Print(@"%@;", s); } Log(@""); }
+ (N *)twin:(N *)n { N *m = [[N alloc] init]; @autoreleasepool { m.ps = [n.ps mutableCopy]; m.ss = [n.ss mutableCopy]; } return m; }
@end
int main(void) { @autoreleasepool { N *n = [[N alloc] init]; n.ps = [MutableArray array]; n.ss = [MutableArray array];
'''
def check(wyvec, seed):
    r = random.Random(seed)
    W=lambda: "".join(r.choice("abcdefgh") for _ in range(r.choice([0,1,3,20,60])))
    ps,ss,out,want=[],[],[],[]
    def show(): want.append(f"{len(ps)} {len(ss)}:"+"".join(f"{p[0]}{p[1]}{int(p[2])}{p[3]}," for p in ps)+"".join(s+";" for s in ss)); out.append("[T show:n];")
    for _ in range(250):
        k=r.randrange(14); i=r.randrange(max(len(ps),1)); j=r.randrange(max(len(ss),1)); w,v=W(),W(); n=r.randrange(100); f=r.random()<.5
        lit=f'(P){{{n}, @"{w}", {"YES" if f else "NO"}, @"{v}"}}'
        if k<2 or not ps or not ss: out.append(f'[n.ps addObject:{lit}]; [n.ss addObject:@"{w}"];'); ps.append([n,w,f,v]); ss.append(w)
        elif k==2: out.append(f"[n.ps insertObject:{lit} atIndex:{i}];"); ps.insert(i,[n,w,f,v])
        elif k==3: out.append(f"[n.ps removeObjectAtIndex:{i}];"); del ps[i]
        elif k==4: out.append(f'n.ps[{i}].b = @"{w}";'); ps[i][3]=w
        elif k==5: out.append(f"n.ps[{i}] = n.ps[0];"); ps[i]=ps[0][:]
        elif k==6: out.append(f"[n.ps addObject:n.ps[{i}]];"); ps.append(ps[i][:])
        elif k==7: out.append(f'[n.ss insertObject:n.ss[{j}] atIndex:0];'); ss.insert(0,ss[j])
        elif k==8: out.append(f'[n.ss removeObject:@"{ss[j]}"];'); x=ss[j]; ss=[s for s in ss if s!=x]
        elif k==9: out.append(f'n.ss[{j}] = [n.ss[{j}] stringByAppendingString:n.ps[{i}].a];'); ss[j]+=ps[i][1]
        elif k==10: out.append(f'[n.ss removeLastObject];'); ss.pop()
        elif k==11: out.append("{ N *m = [T twin:n]; [m.ps removeAllObjects]; [m.ss addObject:@\"zz\"]; }")
        elif k==12: out.append("n.ps = [n.ps mutableCopy];")
        else: show()
    show()
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(TOP + "\n".join(out) + "\n} return 0; }\n"); made = subprocess.run([wyvec, "exe", f, "-o", Path(d) / "a"], capture_output=True, text=True)
        if made.returncode: return False, made.stdout + made.stderr
        p = subprocess.run([Path(d) / "a"], capture_output=True, text=True, env={**os.environ, "MallocScribble": "1", "MallocPreScribble": "1", "MallocCheckHeapEach": "50", "MallocCheckHeapStart": "1"})
    got = p.stdout.splitlines()
    return p.returncode == 0 and got == want, f"seed {seed}: exit {p.returncode}, {next(((a, b) for a, b in zip(got, want) if a != b), 'the same as far as it goes')}, {len(got)} of {len(want)} lines {p.stderr[-300:]}"
if __name__ == "__main__":
    same, says = check(sys.argv[1], int(sys.argv[2])); print(says); sys.exit(not same)
