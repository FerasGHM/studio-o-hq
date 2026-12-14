import json,glob,sys,statistics as S
DIR=sys.argv[1] if len(sys.argv)>1 else '/tmp/bt'; SEEDS=[int(x) for x in sys.argv[2].split(',')] if len(sys.argv)>2 else [4242,9090]
SIZES=[30,34,16]; OFF=[0,30,64]
def load(sig,seed):
    r={}
    for f in glob.glob(f'{DIR}/s{sig}-{seed}-*.json'):
        for l in open(f):
            if l.startswith('{'): d=json.loads(l); r[d['level']]=d
    return r
def world(l): return 0 if l<=OFF[1] else 1 if l<=OFF[2] else 2
out={}
for sig in (45,70):
  for seed in SEEDS:
    r=load(sig,seed)
    if not r: continue
    print(f'--- sigma {sig} seed {seed}: {len(r)} levels')
    for w in range(3):
        rows=[r[l] for l in range(OFF[w]+1,OFF[w]+SIZES[w]+1) if l in r]
        if rows: print(f' W{w+1} n={len(rows)} meanAttempts={S.mean(x["meanAttempts"] for x in rows):.2f} sum={sum(x["meanAttempts"] for x in rows):.1f} firstTry={S.mean(x["firstTry"] for x in rows):.2f} maxMedian={max(x["medianAttempts"] for x in rows)} capped={sum(x["capped"] for x in rows)} sim={sum(x["simSecPerClear"] for x in rows):.0f}s')
    w12=[r[l] for l in range(1,65) if l in r]
    if sig==45 and len(w12)==64:
        sim=sum(x['simSecPerClear'] for x in w12); att=sum(x['meanAttempts'] for x in w12)
        est=sim+0.45*(att-64)+1.5*64; print(f' W1+W2 content estimate: {est:.0f} s = {est/60:.1f} min (sim {sim:.0f}, attempts {att:.1f})')
    sp=[]
    for l in sorted(r):
        nb=[r[k]['medianAttempts'] for k in (l-2,l-1,l+1,l+2) if k in r and world(k)==world(l)]
        if nb and r[l]['medianAttempts']>2*S.median(nb): sp.append((l,r[l]['medianAttempts'],S.median(nb)))
    lim=5 if sig==45 else 8
    print(' spikes',sp,' over-limit',[(l,r[l]['medianAttempts']) for l in r if r[l]['medianAttempts']>lim],' capped',[(l,r[l]['capped']) for l in r if r[l]['capped']], ' 1-5 firstTry',[r[l]['firstTry'] for l in range(1,6) if l in r] if sig==45 else '')
