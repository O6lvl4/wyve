import subprocess,os,sys,time,statistics as st,shutil,re
S='/Users/o6lvl4/workspace/wyve-speed-work/pgo/'; P=sys.argv[2:]; N=int(sys.argv[1])
src=open(S+'fw/fighters/wyve/jobs/Mix.wyv').read(); m=list(re.finditer(r'\b\d{3,}\b',src))[0]; print('the number edited:',m[0],'in',src[src.rfind('\n',0,m.start())+1:src.find('\n',m.end())].strip()[:100])
T={p:[] for p in P}; C={p:[] for p in P}; D={}
for p in P:
    d=S+'e-'+p; shutil.copytree(S+'fw/fighters/wyve',d,dirs_exist_ok=True); D[p]=d
    env={**os.environ,'WYVE_CACHE':S+'c-'+p}; subprocess.run([S+p,'exe','main.wyv','--quick','-o','x'],cwd=d,env=env,check=True,capture_output=True)
for r in range(N):
    for p in (P if r%2 else P[::-1]):
        open(D[p]+'/jobs/Mix.wyv','w').write(src[:m.start()]+str(int(m[0])+1+r)+src[m.end():]); env={**os.environ,'WYVE_CACHE':S+'c-'+p}
        for a,X in((['check','main.wyv'],C),(['exe','main.wyv','--quick','-o','x'],T)):
            t=time.time(); subprocess.run([S+p]+a,cwd=D[p],env=env,check=True,capture_output=True); X[p].append(time.time()-t)
for n,X in(('check after an edit',C),('exe --quick after an edit',T)): print(f'{n:26}',' | '.join(f'{p} {st.median(X[p])*1e3:.0f} ms {st.median(X[p])/st.median(X[P[0]]):.3f}' for p in P))
