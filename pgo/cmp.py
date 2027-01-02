import subprocess,os,sys,statistics as st,time,hashlib,shutil
S='/Users/o6lvl4/workspace/wyve-speed-work/'; P=sys.argv[2:]; N=int(sys.argv[1]); fw=S+'pgo/fw/fighters/wyve'
env={**os.environ,'WYVE_CACHE':''}
J=[('check arena',['check','main.wyv'],fw,N*3),('build arena',['build','main.wyv'],fw,N*3),('exe --quick arena',['exe','main.wyv','--quick','-o','/tmp/pgo-x'],fw,N),('exe arena',['exe','main.wyv','-o','/tmp/pgo-x'],fw,max(3,N//2)),
('check wjq',['check','wjq.wyv'],S+'wjqsrc',N*3),('build wjq',['build','wjq.wyv'],S+'wjqsrc',N),('check hello',['check',S+'pgo/hello.wyv'],S,N*3),('check compiler',['check','selfhost/main.wyv'],S+'ct',3),('build compiler',['build','selfhost/main.wyv'],S+'ct',1)]
if not os.path.exists(S+'pgo/hello.wyv'): open(S+'pgo/hello.wyv','w').write('int main(void)\n{\n    Log(@"hello");\n    return 0;\n}\n')
for n,a,d,k in J:
    T={p:[] for p in P}; H={}; W={p:[] for p in P}; M={}
    for r in range(k):
        for p in (P if r%2 else P[::-1]):
            t=time.time(); q=subprocess.Popen([S+'pgo/'+p]+a,cwd=d,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT); o=q.stdout.read(); _,s,u=os.wait4(q.pid,0); q.returncode=s
            assert s==0,(p,a,o[:300]); T[p].append(u.ru_utime); W[p].append(time.time()-t); H[p]=hashlib.sha1(o).hexdigest(); M[p]=u.ru_maxrss/1e6
    b=P[0]; print(f'{n:18}',' | '.join(f'{p} user {st.median(T[p])*1e3:8.1f} ms {st.median(T[p])/st.median(T[b]):.3f} wall {st.median(W[p])*1e3:8.1f} {st.median(W[p])/st.median(W[b]):.3f} {M[p]:.0f} MB' for p in P),'' if len(set(H.values()))==1 else 'DIFFERENT TEXT',flush=True)
