import subprocess,sys,statistics as st
P=sys.argv[1:]; T={p:[[] for _ in range(5)] for p in P}
for r in range(40):
    for p in (P if r%2 else P[::-1]):
        L=[list(map(int,l.split())) for l in subprocess.run([p],capture_output=True,text=True,check=True).stdout.splitlines()[20:]]
        for k in range(5): T[p][k].append(st.median(l[k] for l in L))
for k,n in enumerate(['a[at[i]]','sum with %','counting','sort','smooth']):
    m=[st.median(T[p][k]) for p in P]
    print('row',f'{n:12}',' '.join(f'{x:7.0f} {x/m[0]:.3f}' for x in m))
