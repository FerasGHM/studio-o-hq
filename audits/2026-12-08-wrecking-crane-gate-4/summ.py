import re,sys
def load(f):
    out=[]
    for l in open(f):
        m=re.match(r'L(\d+) .* time=(\d+) best=(\d+)% fail=(\w+) prot=(\d) t1=(\S+) t2=(\S+) t3=(\S+) \[(.*)\]',l)
        if not m: continue
        li,T,best,fail,prot,t1,t2,t3,strat=m.groups()
        f_=lambda s: None if s=='undefined' else float(s)
        out.append(dict(li=int(li),T=int(T),best=int(best),t1=f_(t1),t2=f_(t2),t3=f_(t3),strat=strat))
    return out
for f in sys.argv[1:]:
    r=load(f); s=f+': '
    for d in range(4):
        L=r[d*10:d*10+10]
        if not L: continue
        p1=[x['t1'] for x in L if x['t1'] is not None]; p3=[x['t3'] for x in L if x['t3'] is not None]
        s+=f"D{d+1} pass {len(p1)}/10 mean t1 {sum(p1)/max(1,len(p1)):.1f}s, 3* {len(p3)}/10 mean t3 {sum(p3)/max(1,len(p3)):.1f}s | "
    per=sum(1 for x in r if x['strat'].split(',')[1]=='1.6')
    print(s+f"per1.6 {per}/{len(r)}")
