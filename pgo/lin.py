import subprocess,os,sys,time,shutil,re,hashlib,statistics as st
A=os.getcwd()+'/'; P=['plain','used']; fw=A+'cb/fighters/wyve'; src=open(fw+'/jobs/Mix.wyv').read()
def run(p,a,d,cache=''):
    e={**os.environ,'WYVE_CACHE':cache}; t=time.time(); q=subprocess.Popen([A+p]+a,cwd=d,env=e,stdout=subprocess.PIPE,stderr=subprocess.STDOUT); o=q.stdout.read(); _,s,u=os.wait4(q.pid,0); q.returncode=s
    assert s==0,(p,a,o[-400:]); return u.ru_utime*1e3,(time.time()-t)*1e3,hashlib.sha1(o).hexdigest(),u.ru_maxrss/1e3
for n,a,d,k in(('check arena',['check','main.wyv'],fw,15),('build arena',['build','main.wyv'],fw,15),('exe --quick arena',['exe','main.wyv','--quick','-o','/tmp/x'],fw,7),('exe arena',['exe','main.wyv','-o','/tmp/x'],fw,5),('check hello',['check',A+'hello.wyv'],A,201),('check wjq',['check','wjq.wyv'],A+'wjq',5),('check compiler',['check','selfhost/main.wyv'],A+'wyve',3),('build compiler',['build','selfhost/main.wyv'],A+'wyve',1)):
    R={p:[] for p in P}
    for r in range(k):
        for p in (P if r%2 else P[::-1]): R[p].append(run(p,a,d))
    m=lambda p,i: st.median(x[i] for x in R[p])
    print('row',f'{n:18}',' | '.join(f'{p} user {m(p,0):.1f} {m(p,0)/m("plain",0):.3f} wall {m(p,1):.1f} {m(p,1)/m("plain",1):.3f} {m(p,3):.0f} MB' for p in P),'' if len({x[2] for p in P for x in R[p]})==1 or a[0]=='exe' else 'DIFFERENT TEXT',flush=True)
T={}
for p in P: shutil.copytree(fw,A+'e-'+p); run(p,['exe','main.wyv','--quick','-o','x'],A+'e-'+p,A+'c-'+p)
for r in range(25):
    for p in (P if r%2 else P[::-1]):
        open(A+'e-'+p+'/jobs/Mix.wyv','w').write(src.replace('1597334677',str(1597334678+r)))
        for n,a in(('check',['check','main.wyv']),('exe --quick',['exe','main.wyv','--quick','-o','x'])): T.setdefault((n,p),[]).append(run(p,a,A+'e-'+p,A+'c-'+p)[1])
for n in('check','exe --quick'): print('row edit',n,' | '.join(f'{p} {st.median(T[n,p]):.0f} ms {st.median(T[n,p])/st.median(T[n,"plain"]):.3f}' for p in P))
