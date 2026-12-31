import subprocess,time
for p in ('vec_sum','churn'):
    w=('c_any','before_any','after_any','near_any','c_v3','before_v3','after_v3','near_v3'); b=dict.fromkeys(w,9e9); o=set()
    for _ in range(7):
        for v in w:
            t=time.perf_counter(); r=subprocess.run([f'./{p}_{v}'],capture_output=True,text=True); b[v]=min(b[v],time.perf_counter()-t); o.add(r.stdout.strip() if not r.returncode else f'exit {r.returncode}')
    print('row',p,*(f'{v} {b[v]*1e3:.0f}' for v in w),'same' if len(o)==1 else f'WRONG {o}',flush=True)
