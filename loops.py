import subprocess,os,statistics as st,glob
def run(p):
    q=subprocess.Popen([p],stdout=subprocess.PIPE); o=q.stdout.read(); _,s,u=os.wait4(q.pid,0); q.returncode=s
    return (u.ru_utime+u.ru_stime)*1e3,u.ru_maxrss/1e3,o
for f in sorted(glob.glob('loop-n0-*')):
    n=f[8:]; T=[[run('./loop-'+m+'-'+n) for _ in range(9)] for m in('n0','n1000')]
    a,b=(st.median(x[0] for x in t) for t in T); c,d=(max(x[1] for x in t) for t in T)
    print(f"loop {n:8} none {a:7.1f} ms {c:4.0f} MB  pool {b:7.1f} ms {d:4.0f} MB  {b/a:.2f}",'' if T[0][0][2]==T[1][0][2] else 'DIFFERS')
