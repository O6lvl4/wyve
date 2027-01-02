import subprocess,os,statistics as st,random,sys
def run(p,inp):
    q=subprocess.Popen([p],stdin=subprocess.PIPE,stdout=subprocess.PIPE); q.stdin.write(inp); q.stdin.close(); o=q.stdout.read(); _,s,u=os.wait4(q.pid,0); q.returncode=s; return u.ru_utime*1e3,o
random.seed(5); P=sys.argv[1:]
for name,mk in(('same seed x40',lambda:b'life 1 128 20\n'*40),('new seeds x40',lambda:b''.join(b'life %d 128 20\n'%random.randrange(1<<32) for _ in range(40))),('one',lambda:b'life %d 128 20\n'%random.randrange(1<<32)),('mix only',lambda:b'mix 1 50\n')):
    T={p:[] for p in P}; k=40 if 'x40' in name else 1
    for r in range(60 if k==1 else 15):
        i=mk()+b'\n'; o=[run('./'+p,i) for p in P]; assert len({x[1] for x in o})==1
        for p,x in zip(P,o): T[p].append(x[0]/k)
    print('row',f'{name:14}',' '.join(f'{p} {st.median(T[p]):.3f}' for p in P))
