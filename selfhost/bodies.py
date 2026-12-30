"""Programs with loops, pools, strings, arrays and dictionaries, put together at random from statements, for `funs.py`"""
import random
def statement(r, d, k):
    n = r.choice(['a', 'b'])
    S = ['t = [t stringByAppendingString:@"x"];','[xs addObject:%s];'%n,'[ys addObject:p];','a += %d;'%r.randint(0,9),'b = a * 2;','String *u = [T name:a]; a += (int)u.length;','if (xs.count > 0) { a += xs[xs.count - 1]; }',
      'P q = [T make:b]; b += q.x;','ys[0].x = a;','p.x += 1;','[names addObject:t];','[xs addObjectsFromArray:@[@1, @2]];','Log(@"%d %@", a, t);','for (P e in ys) { a += e.x; }','for (String *w in names) { b += (int)w.length; }','Array<int> *zs = [T list:a]; b += (int)zs.count;','d[t] = a;','[xs removeLastObject];','String *part = [t substringToIndex:1]; b += (int)part.length;','[xs sort];','a = a > b ? a : [T add:a to:b];','if (a > 100 || xs[0] > 3) { return; }','return;','if (a > b && b > 3) { a = 1; } else { b = 2; }','[p grow:3];','const int c = a; b += c;','Mutable *m = nil;']
    if k and r.random()<.45:
        b=' '.join(statement(r,d+1,k-1) for _ in range(r.randint(1,3))); i=f'i{d}{r.randint(0,99)}'
        j=r.choice(['','',f'if (a > {r.randint(1,50)}) {{ break; }}',f'if (a == {r.randint(1,50)}) {{ continue; }}'])
        return r.choice([f'for (int {i} = 0; {i} < 3; {i}++) {{ {b} {j} }}',f'for (UInteger {i} = 0; {i} < xs.count; {i}++) {{ {j} {b} }}',f'while (a < 20) {{ a += 1; {b} {j} }}',f'@autoreleasepool {{ {b} }}',f'if (a > b) {{ {b} }}',f'if (a < 4) {{ {b} }} else {{ {statement(r,d+1,0)} }}',f'for (int {i} = 0; {i} < b; {i}++) {{ {b} }}',f'do {{ a += 1; {b} }} while (a < 9);',f'switch (a) {{ case 1: {{ {b} break; }} default: break; }}'])
    s=r.choice(S[:-1]) if r.random()<.998 else S[-1]
    return s if not s.split()[0] in('String','P','Array','const') else '{ '+s+' }'
HEAD = '''@interface P : Struct
@property int x;
@property double y;
- (void)grow:(int)n;
@end
@implementation P
- (void)grow:(int)n { self.x += n; }
@end
@interface T
+ (String *)name:(int)n;
+ (P)make:(int)n;
+ (Array<int> *)list:(int)n;
+ (int)add:(int)a to:(int)b;
'''
OWN = '''+ (String *)name:(int)n { return [String stringWithFormat:@"n%d", n]; }
+ (P)make:(int)n { return (P){.x = n}; }
+ (Array<int> *)list:(int)n { MutableArray<int> *o = [MutableArray array]; for (int i = 0; i < n; i++) { [o addObject:i]; } return o; }
+ (int)add:(int)a to:(int)b { return a + b; }
'''
def program(seed):
    r=random.Random(seed); d=[];b=[]
    for i in range(6):
        g=r.random()<.5; sig=f'+ (void)g{i}:(int)n xs:({"Mutable" if g else ""}Array<int> *)xs ys:({"MutableArray" if g else "Array"}<P> *)ys p:(P)p'
        d.append(sig+';'); body=' '.join(statement(r,0,2) for _ in range(r.randint(2,5)))
        if not g: body='MutableArray<int> *ws = [xs mutableCopy]; '+body.replace('[xs ','[ws ').replace('[ys addObject:p];','').replace('ys[0].x = a;','')
        b.append(f'{sig} {{ int a = n; int b = 2; String *t = @"q"; MutableArray<String *> *names = [MutableArray array]; MutableDictionary<int> *d = [MutableDictionary dictionary]; {body} Log(@"%d %d %@ %zu %zu", a, b, t, names.count, d.count); }}')
    return HEAD + '\n'.join(d)+'\n@end\n@implementation T\n'+OWN+'\n'.join(b)+'\n@end\nint main(void) { return 0; }\n'
