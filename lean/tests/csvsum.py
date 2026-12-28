"""What examples/csvsum.wyv does, for comparison."""
import csv,sys
s={};n={}
with open(sys.argv[1],newline='') as f:
    r=csv.reader(f); h=next(r); a,b=h.index(sys.argv[2]),h.index(sys.argv[3])
    for x in r: s[x[a]]=s.get(x[a],0.0)+float(x[b]); n[x[a]]=n.get(x[a],0)+1
k=list(s); 
for i in sorted(range(len(k)),key=lambda i:s[k[i]])[::-1]: print(f"{k[i]}: {s[k[i]]:.2f} in {n[k[i]]} rows")
