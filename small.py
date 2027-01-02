import subprocess,os,statistics as st
def run(p):
    q=subprocess.Popen([p],stdout=subprocess.PIPE); o=q.stdout.read(); _,s,u=os.wait4(q.pid,0); q.returncode=s; return (u.ru_utime+u.ru_stime)*1e9,o
for n,c in(('fields',6e5),('digits',6e5),('count',6e5),('add',6e5),('numbers',6e5),('s4',4e6),('s24',4e6)):
    T=[[run(f'./{n}-{m}') for _ in range(21)] for m in('v094','n0','few')]; a,b,d=(st.median(x[0] for x in t)/c for t in T); print(f'small {n:8} 0.9.4 {a:6.1f}  none {b:6.1f}  pool {d:6.1f} ns a call  {d/b:.2f}  {d/a:.2f}','' if len({t[0][1] for t in T})==1 else 'DIFFERS')
