"""The numbers in `WYVMath` (rattle/wyve/src/sources/math.wyv): the polynomials that are the closest to each function on its
range, by the exchange method of Remez, and the tables of `pow`. Needs `mpmath`. Prints them; nothing reads this when building."""
from mpmath import mp, mpf, matrix, lu_solve, cos, pi, sin, exp, log, atan, tan
mp.prec=200
def remez(g,w,n,a,b):
    """p of degree n in t on [a,b], least max |(p-g)*w|"""
    a,b=mpf(a),mpf(b); m=n+2
    xs=[(a+b)/2-(b-a)/2*cos(pi*i/(m-1)) for i in range(m)]
    for _ in range(12):
        A=matrix(m,m); y=matrix(m,1)
        for i,x in enumerate(xs):
            for j in range(n+1): A[i,j]=x**j
            A[i,n+1]=(-1)**i/w(x); y[i]=g(x)
        s=lu_solve(A,y); c=[s[j] for j in range(n+1)]
        def err(x):
            v=mpf(0)
            for k in reversed(c): v=v*x+k
            return (v-g(x))*w(x)
        N=40*m; grid=[(a+b)/2-(b-a)/2*cos(pi*i/N) for i in range(N+1)]; es=[err(x) for x in grid]
        out=[]; best=0
        for i in range(N+1):
            if out and (es[i]>0)==(out[-1][1]>0):
                if abs(es[i])>abs(out[-1][1]): out[-1]=(grid[i],es[i])
            else: out.append((grid[i],es[i]))
        while len(out)>m: out.pop(0 if abs(out[0][1])<abs(out[-1][1]) else -1)
        if len(out)<m: break
        xs=[o[0] for o in out]
    return c,max(abs(e) for e in es)
def show(name,c,e): print(name,'err 2^%.1f'%float(log(e,2))); print('  '+', '.join(float(x).hex()+' /*%.17g*/'%float(x) for x in c))

print("== double")
E_=mpf(10)**-30
q=(pi/4)*mpf('1.0001')
def series(f,fb): return lambda t: f(t) if t>mpf(10)**-18 else fb
from mpmath import sqrt
print('---')
A=lambda z:(atan(sqrt(z))/sqrt(z)-1)/z if z>E_ else -mpf(1)/3
m2=(sqrt(mpf(2))-1)**2*mpf('1.0001')
for n in (10,11,12):
    c,e=remez(A,lambda z:z,n,m2/500,m2); show('atan%d'%n,c,e)

print("== the longer logarithm of pow")
from mpmath import sqrt
E_=mpf(10)**-30
mx=(3-2*sqrt(mpf(2)))*mpf('1.0001')
def R2(z):
    s=sqrt(z); return ((log((1+s)/(1-s))/s-2)/z-mpf(2)/3)/z
for n in (6,7):
    c,e=remez(R2,lambda z:z*z/2,n,mx*mx/500,mx*mx); show('log rest %d'%n,c,e)
print('2/3',float(mpf(2)/3).hex(),float(mpf(2)/3-mpf(float(mpf(2)/3))).hex())

print("== float")
from mpmath import sqrt
def pr(name,c,e): print(f"{name}={[float(x).hex() for x in c]} # 2^{float(log(e,2)):.1f}")
q=(pi/4)*mpf('1.0001'); t=lambda b:(b/500,b)
S=lambda z:(sin(sqrt(z))/sqrt(z)-1)/z
C=lambda z:(cos(sqrt(z))-1+z/2)/z**2
for n in (2,3): pr('S',*remez(S,lambda z:z,n,*t(q*q)))
for n in (1,2,3): pr('C',*remez(C,lambda z:z*z,n,*t(q*q)))
L=log(2)/2*mpf('1.0001')
X=lambda r:(exp(r)-1-r)/r**2 if abs(r)>mpf(10)**-30 else mpf(1)/2
for n in (4,5): pr('X',*remez(X,lambda r:mpf(1),n,-L,L))
mx=(3-2*sqrt(mpf(2)))*mpf('1.0001')
R=lambda z:(log((1+sqrt(z))/(1-sqrt(z)))/sqrt(z)-2)/z
for n in (2,3,4): pr('R',*remez(R,lambda z:z/2,n,*t(mx*mx)))
m2=(sqrt(mpf(2))-1)**2*mpf('1.0001')
A=lambda z:(atan(sqrt(z))/sqrt(z)-1)/z
for n in (4,5,6): pr('A',*remez(A,lambda z:z,n,*t(m2)))

print("== the tables of pow")
import struct
b=lambda x: struct.unpack('<Q',struct.pack('<d',x))[0]; u=lambda n: struct.unpack('<d',struct.pack('<Q',n))[0]
OFF=0x3fe6955500000000; N=128
def rnd(v,bits):   # to a multiple of 2^-bits
    return float(mpf(int(mp.nint(v*mpf(2)**bits)))/mpf(2)**bits)
rows=[]; worst=0
for i in range(N):
    lo=u(OFF+(i<<45)); hi=u(OFF+((i+1)<<45)-1)
    if max(abs(lo-1),abs(hi-1))<0.0085: inv=1.0
    else:
        inv=float(2/(mpf(lo)+mpf(hi))); inv=rnd(mpf(inv),9)
    c=-log(mpf(inv)); lh=rnd(c,42); lt=float(c-mpf(lh)); rows.append((inv,lh,lt))
    worst=max(worst,abs(mpf(lo)*mpf(inv)-1),abs(mpf(hi)*mpf(inv)-1))
ln2h=rnd(log(2),42); ln2l=float(log(2)-mpf(ln2h))
print('/* |r| <=',float(worst),'*/')
W=worst*mpf('1.001'); E_=mpf(10)**-20
def G(r):  # log(1+r) = r - r^2/2 + r^3 G
    if abs(r)<mpf(10)**-12: return mpf(1)/3-r/4
    return (log(1+r)-r+r*r/2)/r**3
c,e=remez(G,lambda r:mpf(1),6,-W,W); print('/* log rest: absolute r^3 * 2^%.1f */'%float(log(e,2)))
print('static const double LC[]={'+','.join(float(x).hex() for x in c)+'};')
print(f'#define LN2H {ln2h.hex()}\n#define LN2L {ln2l.hex()}')
print('static const double LT[128][3]={'+',\n'.join('{'+','.join(x.hex() for x in r)+'}' for r in rows)+'};')
W=log(2)/256*mpf('1.001')
X=lambda r:(exp(r)-1-r)/r**2 if abs(r)>mpf(10)**-20 else mpf(1)/2
c,e=remez(X,lambda r:mpf(1),3,-W,W); print('/* exp rest r^2 * 2^%.1f */'%float(log(e,2)))
print('static const double EC[]={'+','.join(float(x).hex() for x in c)+'};')
s=[]
for i in range(N):
    v=mpf(2)**(mpf(i)/128); h=float(v); s.append(f'{{0x{b(h)-(i<<45):x},0x{b(float((v-mpf(h))/v)):x}}}')
print('static const U ET[128][2]={'+',\n'.join(s)+'};')
hh=log(2)/128; L1=rnd(hh,45+7) ; print(f'#define LNH {float(hh).hex()}\n#define LNL {float(hh-mpf(float(hh))).hex()}\n#define INVL {float(1/hh).hex()}')

print("== the table of sinf and cosf: sin(a + r) for a step `a` of pi / 64")
from mpmath import chebyfit
D=pi/128*(1+mpf(2)**-30)
one,k=chebyfit(lambda z:cos(sqrt(z)),[mpf(10)**-40,D*D],2)[::-1]
s0,s1=chebyfit(lambda z:sin(sqrt(z))/sqrt(z),[mpf(10)**-40,D*D],2)[::-1]
print('cosine 1,',float(k/one).hex(),'and sine',float(s0/one).hex(),float(s1/one).hex())
print('steps',float(64/pi).hex(),float(pi/64).hex(),float(pi/64-mpf(float(pi/64))).hex())
print(', '.join((0.0 if i%64==0 else float(one*sin(pi*i/64))).hex() for i in range(128)))
print('and the end of powf: e^d - 1 = d * (1 + (log(2)/256)^2 / 8 + d / 2)',float(1+(log(2)/256)**2/8).hex())
