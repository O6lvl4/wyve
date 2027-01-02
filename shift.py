import re,subprocess,os,statistics as st,sys
F='-O3 -mllvm -unroll-threshold=150 -mllvm -inlinehint-threshold=700 -w -Wno-override-module'.split()
def run(p,inp):
    q=subprocess.Popen([p],stdin=subprocess.PIPE,stdout=subprocess.PIPE); o,_=None,None; q.stdin.write(inp); q.stdin.close(); o=q.stdout.read(); _,s,u=os.wait4(q.pid,0); q.returncode=s; return u.ru_utime*1e3,o
inp=b'life 1 128 64\n'*40+b'\n'; T={}
for v in('old','new'):
    subprocess.run(['clang',*F,'-S',f'{v}.ll','-o',f'{v}.s'],check=True); s=open(f'{v}.s').read(); m=re.search(r'^Life_run\w*:.*$',s,re.M); assert m
    for n in range(0,16):
        open('t.s','w').write(s[:m.end()]+'\n\t.rept %d\n\tnop\n\t.endr\n'%n+s[m.end():]); subprocess.run(['clang','-w','-march=armv8.2-a+crypto+sha2+aes+crc','t.s','start.c','-o',f'x-{v}-{n}','-lm','-lpthread'],check=True)
ref=None
for r in range(7):
    for v in('old','new'):
        for n in range(16):
            t,o=run(f'./x-{v}-{n}',inp); ref=ref or o; assert o==ref,(v,n); T.setdefault((v,n),[]).append(t)
for v in('old','new'): print('row',v,' '.join('%.1f'%(st.median(T[v,n])/40) if 0 else '%.3f'%(st.median(T[v,n])/40) for n in range(16)))
