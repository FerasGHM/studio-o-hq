# Auditor gate-4 copy of gate-3 summarize3.py, path changed to /tmp/a4 only. Original: gate-2 summarize.py with this build's world bounds (29/36/21, 86 levels) and path /tmp/a3. Same formulas.
import json,glob,sys,statistics as S
sig,seed=sys.argv[1],sys.argv[2]
W=[(0,29),(29,65),(65,86)]; NL=86
R={}
for f in glob.glob(f'/tmp/a4/bot/s{sig}-{seed}-*.json'):
    for line in open(f):
        if line.strip(): d=json.loads(line); R[d['level']]=d
n=len(R); print(f'sigma {sig} seed {seed}: {n}/{NL} levels')
if n<NL: print('missing',[i for i in range(1,NL+1) if i not in R])
means=[]
for a,b in W:
    L=[R[i]['meanAttempts'] for i in range(a+1,b+1) if i in R]; means.append(round(S.mean(L),2) if L else None)
print('world mean attempts',means,'rising', all(means[i]<means[i+1] for i in range(2)) if None not in means else '?')
med={i:R[i]['medianAttempts'] for i in R}
print('max median',max(med.values()),'at',[ (i,R[i]['name'],med[i]) for i in med if med[i]==max(med.values())])
print('capped total',sum(R[i]['capped'] for i in R),[ (i,R[i]['capped']) for i in R if R[i]['capped']])
print('first-try 1-1..1-5',[R[i]['firstTry'] for i in range(1,6) if i in R])
spk=[]
for i in sorted(R):
    nb=[med[j] for j in (i-2,i-1,i+1,i+2) if j in med]
    if nb and med[i]>2*S.median(nb): spk.append((i,R[i]['name'],med[i],S.median(nb)))
print('spikes (median > 2x median of 4 neighbours)',spk)
def est(a,b):
    t=0
    for i in range(a+1,b+1):
        d=R.get(i)
        if not d: return None
        t+=d['simSecPerClear']+0.45*(d['meanAttempts']-1)+1.5
    return t/60
e1,e2,e3=est(*W[0]),est(*W[1]),est(*W[2])
print('time est min W1 %.1f W2 %s W1+W2 %s W3 %s'%(e1 or -1, e2 and round(e2,1), e1 and e2 and round(e1+e2,1), e3 and round(e3,1)))
