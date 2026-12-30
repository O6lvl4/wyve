"""Dictionaries of objects, by chance: random_object_dictionaries.py WYVEC SEED

The same steps run on dictionaries in Python, which keep the order in which the keys came as well. What only a dictionary had is gone
at the end of the pool, which a `weak` property shows."""
import os, random, subprocess, sys, tempfile
from pathlib import Path
TOP = '''@protocol Item
@property int key;
@end
@interface One : Object <Item>
@property int key;
@end
@implementation One
@end
@interface Two : Object <Item>
@property (copy) String *name;
@property int key;
@end
@implementation Two
@end
@interface Box : Object
@property (strong) MutableDictionary<String *, id<Item>> *d;
@property (weak) id<Item> seen;
@end
@implementation Box
@end
@interface T
+ (id<Item>)make:(int)key;
+ (void)show:(Box *)b;
@end
@implementation T
+ (id<Item>)make:(int)key { if (key % 2) { Two *t = [[Two alloc] init]; t.key = key; t.name = @"two"; return t; } One *o = [[One alloc] init]; o.key = key; return o; }
+ (void)show:(Box *)b { Print(@"%d %d:", (int)b.d.count, b.seen ? b.seen.key : 0); for (String *k in b.d) { Print(@"%@=%d,", k, b.d[k].key); } Log(@""); }
@end
int main(void) { @autoreleasepool { Box *b = [[Box alloc] init]; Box *c = [[Box alloc] init]; b.d = [MutableDictionary dictionary]; c.d = [MutableDictionary dictionary];
'''
def check(wyvec, seed):
    r = random.Random(seed); out, want, d, other, seen, n = [], [], {}, {}, None, 0
    word = lambda: r.choice(["", "a", "b", "key", "longer than a register is", "longer than a register was"]) + str(r.randrange(r.choice([3, 40])))
    def show():
        there = seen if seen in d.values() or seen in other.values() else 0
        want.append(f"{len(d)} {there}:" + "".join(f"{k}={v}," for k, v in d.items())); out.append("[T show:b];")
    for _ in range(300):
        k, w = r.randrange(14), word()
        if d and r.random() < .5: w = r.choice(list(d))
        if k < 5: n += 1; out.append(f'b.d[@"{w}"] = [T make:{n}];'); d[w] = n
        elif k < 7: out.append(f'[b.d removeObjectForKey:@"{w}"];'); d.pop(w, None)
        elif k == 7: out.append(f'Log(@"%d", b.d[@"{w}"] ? b.d[@"{w}"].key : -1);'); want.append(str(d.get(w, -1)))
        elif k == 8: out.append("c.d = [b.d mutableCopy];"); other = dict(d)
        elif k == 9: out.append("[b.d addEntriesFromDictionary:c.d];"); d.update(other)
        elif k == 10 and w in d: out.append(f'b.seen = b.d[@"{w}"];'); seen = d[w]
        elif k == 11 and r.random() < .2: out.append("[b.d removeAllObjects];"); d.clear()
        elif k == 12: out.append("{ auto x = b.d; b.d = c.d; c.d = x; }"); d, other = other, d
        else: show()
    show()
    with tempfile.TemporaryDirectory() as t:
        f = Path(t) / "a.wyv"; f.write_text(TOP + "\n".join(f"@autoreleasepool {{ {l} }}" for l in out) + "\n} return 0; }\n"); made = subprocess.run([wyvec, "exe", f, "-o", Path(t) / "a"], capture_output=True, text=True)
        if made.returncode: return False, made.stdout + made.stderr
        p = subprocess.run([Path(t) / "a"], capture_output=True, text=True, env={**os.environ, "MallocScribble": "1", "MallocPreScribble": "1", "MallocCheckHeapEach": "50", "MallocCheckHeapStart": "1"})
    got = p.stdout.splitlines()
    return p.returncode == 0 and got == want, f"seed {seed}: exit {p.returncode}, {next(((a, b) for a, b in zip(got, want) if a != b), 'the same as far as it goes')}, {len(got)} of {len(want)} lines {p.stderr[-300:]}"
if __name__ == "__main__":
    same, says = check(sys.argv[1], int(sys.argv[2])); print(says[:900]); sys.exit(not same)
