import re,sys
far=int(sys.argv[2]); name=''; n=0; out=[]
for l in open(sys.argv[1],encoding='utf-8',errors='surrogateescape').read().split('\n'):
    m=re.match(r'define .*?@([^(]+)\(',l)
    if m: name=m[1]
    if l=='}': name=''
    m=re.match(r'(  %\S+ = getelementptr inbounds (?:i8|i32), ptr %\S+, i64 )(%\S+)$',l)
    if far and m and name.startswith('Probe_') and '{ptr' not in l:
        n+=1; out.append(f'  %far.{n} = add i64 {m[2]}, {far}'); l=m[1]+f'%far.{n}'
    m=re.match(r'(  %v = load <\d+ x i32>, ptr )%s(, align \d+)$',l)
    if far and m and name.startswith('wyve_eight'):
        out.append(f'  %far.s = getelementptr i32, ptr %s, i64 {far}'); l=m[1]+'%far.s'+m[2]
    out.append(l)
sys.stdout.reconfigure(encoding='utf-8',errors='surrogateescape'); sys.stdout.write('\n'.join(out))
