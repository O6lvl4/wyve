"""Random programs with arrays and dictionaries, as properties, of structs that have a string and an array, and what they print."""
import copy
import random

HEAD = """@interface E : Struct
@property int k;
@property String *s;
@property MutableArray<int> *xs;
- (void)hit:(int)n;
- (int)sum;
@end
@implementation E
- (void)hit:(int)n { [self.xs addObject:n]; self.k = self.k + n; self.s = [self.s stringByAppendingString:@"!"]; }
- (int)sum { int t = 0; for (int x in self.xs) { t = t + x; } return t; }
@end
@interface P : Struct
@property int z;
@property MutableArray<E> *es;
@property MutableDictionary<String *, E> *d;
- (void)add:(E)e;
- (void)grow;
@end
@implementation P
- (void)add:(E)e { [self.es addObject:e]; }
- (void)grow { [self.es addObject:[U make:9]]; self.es[0].s = @"g"; [self.es[0].xs addObject:5]; }
@end
@interface U
+ (E)make:(int)k;
+ (P)full;
@end
@implementation U
+ (E)make:(int)k { E e; e.k = k; e.s = [String stringWithFormat:@"n%d", k]; for (int i = 0; i < k; i++) { [e.xs addObject:i]; } return e; }
+ (P)full { P p; for (int i = 1; i < 4; i++) { [p.es addObject:[U make:i]]; } return p; }
@end
"""


def mk(k): return {'k':k,'s':'n%d'%k if k else 'n0','xs':list(range(k))}
def program(seed):
    R=random.Random(seed); out=[]; body=[]
    ps={'p':{'es':[],'d':{}},'q':{'es':[],'d':{}}}; es={'e':mk(1),'f':mk(2)}
    v=[]
    body.append('P p; P q; E e = [U make:1]; E f = [U make:2]; MutableArray<E> *v = [MutableArray array]; int t = 0;')
    n=[0]
    def esrc():
        c=R.randrange(6)
        if c==0: k=R.randrange(5); return '[U make:%d]'%k,mk(k)
        if c==1 or c==2:
            x=R.choice('ef'); return x,es[x]
        p=R.choice('pq')
        if c==3 and ps[p]['d']:
            k=R.choice(list(ps[p]['d'])); return p+'.d[@"%s"]'%k,ps[p]['d'][k]
        if c==4 and v:
            i=R.randrange(len(v)); return 'v[%d]'%i,v[i]
        if ps[p]['es']:
            i=R.randrange(len(ps[p]['es'])); return '%s.es[%d]'%(p,i),ps[p]['es'][i]
        return 'e',es['e']
    def show():
        for p in 'pq':
            body.append('for (E g in %s.es) { t = 0; for (int x in g.xs) { t = t * 3 + x; } Log(@"%s %%d %%@ %%d %%d", g.k, g.s, t, (int)g.xs.count); }'%(p,p))
            for g in ps[p]['es']:
                t=0
                for x in g['xs']: t=(t*3+x)
                t=(t+2**31)%2**32-2**31
                out.append('%s %d %s %d %d'%(p,g['k'],g['s'],t,len(g['xs'])))
            for k in ps[p]['d']:
                g=ps[p]['d'][k]
                body.append('Log(@"%%d %%@ %%d", %s.d[@"%s"].k, %s.d[@"%s"].s, (int)%s.d[@"%s"].xs.count);'%(p,k,p,k,p,k)); out.append('%d %s %d'%(g['k'],g['s'],len(g['xs'])))
        for x in 'ef':
            body.append('Log(@"%s %%d %%@ %%d", %s.k, %s.s, (int)%s.xs.count);'%(x,x,x,x)); g=es[x]; out.append('%s %d %s %d'%(x,g['k'],g['s'],len(g['xs'])))
        for i,g in enumerate(v): body.append('Log(@"v %%@ %%d", v[%d].s, (int)v[%d].xs.count);'%(i,i)); out.append('v %s %d'%(g['s'],len(g['xs'])))
    def step():
        p=R.choice('pq'); P=ps[p]; L=P['es']; c=R.randrange(22); n[0]+=1; N=n[0]
        i=R.randrange(len(L)) if L else 0
        if c<=2: t,x=esrc(); body.append('[%s.es addObject:%s];'%(p,t)); L.append(copy.deepcopy(x))
        elif c==3 and L: body.append('[%s.es removeObjectAtIndex:%d];'%(p,i)); L.pop(i)
        elif c==4 and L: body.append('[%s.es removeLastObject];'%p); L.pop()
        elif c==5: t,x=esrc(); i=R.randrange(len(L)+1); body.append('[%s.es insertObject:%s atIndex:%d];'%(p,t,i)); L.insert(i,copy.deepcopy(x))
        elif c==6 and L: t,x=esrc(); body.append('%s.es[%d] = %s;'%(p,i,t)); L[i]=copy.deepcopy(x)
        elif c==7 and L: body.append('%s.es[%d].s = @"s%d";'%(p,i,N)); L[i]['s']='s%d'%N
        elif c==8 and L: body.append('[%s.es[%d].xs addObject:%d];'%(p,i,N)); L[i]['xs'].append(N)
        elif c==9 and L and L[i]['xs']: j=R.randrange(len(L[i]['xs'])); body.append('%s.es[%d].xs[%d] = %d;'%(p,i,j,N)); L[i]['xs'][j]=N
        elif c==10 and L: body.append('[%s.es[%d] hit:%d];'%(p,i,N%7)); g=L[i]; g['xs'].append(N%7); g['k']+=N%7; g['s']+='!'
        elif c==11: a,b=R.choice(['pq','qp']); body.append('%s = %s;'%(a,b)); ps[a]=copy.deepcopy(ps[b])
        elif c==12: a,b=R.choice(['pq','qp']); body.append('%s.es = %s.es;'%(a,b)); ps[a]['es']=copy.deepcopy(ps[b]['es'])
        elif c==13: t,x=esrc(); k=R.choice('abc'); body.append('%s.d[@"%s"] = %s;'%(p,k,t)); P['d'][k]=copy.deepcopy(x)
        elif c==14 and P['d']: k=R.choice(list(P['d'])); body.append('[%s.d removeObjectForKey:@"%s"];'%(p,k)); del P['d'][k]
        elif c==15: x=R.choice('ef'); t,y=esrc(); body.append('%s = %s; %s.s = @"m%d"; [%s.xs addObject:%d];'%(x,t,x,N,x,N)); y=copy.deepcopy(y); y['s']='m%d'%N; y['xs'].append(N); es[x]=y
        elif c==16: t,x=esrc(); body.append('[v addObject:%s];'%t); v.append(copy.deepcopy(x))
        elif c==17 and v: j=R.randrange(len(v)); body.append('v[%d].s = @"v%d"; [v[%d].xs addObject:%d];'%(j,N,j,N)); v[j]['s']='v%d'%N; v[j]['xs'].append(N)
        elif c==19 and len(L)>1: j=R.randrange(len(L)); body.append('[%s.es exchangeObjectAtIndex:%d withObjectAtIndex:%d];'%(p,i,j)); L[i],L[j]=L[j],L[i]
        elif c==20 and v: i,j=R.randrange(len(v)),R.randrange(len(v)); body.append('[v exchangeObjectAtIndex:%d withObjectAtIndex:%d];'%(i,j)); v[i],v[j]=v[j],v[i]
        elif c==21: t,x=esrc(); j=R.randrange(len(v)+1); body.append('[v insertObject:%s atIndex:%d];'%(t,j)); v.insert(j,copy.deepcopy(x))
        elif c==18: body.append('[%s.es removeAllObjects];'%p); L.clear()
    for _ in range(28):
        if R.random()<.12:
            body.append('@autoreleasepool {'); [step() for _ in range(4)]; body.append('}')
        else: step()
        if R.random()<.12: show()
    show()
    return HEAD + 'int main(void) {\n'+'\n'.join(body)+'\nreturn 0; }\n', '\n'.join(out) + '\n'
