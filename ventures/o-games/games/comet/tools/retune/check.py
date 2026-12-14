# Gate lines on screen output. usage: check.py <dir> <configs...>
import json,sys,statistics as S
D=sys.argv[1]; cfg=sys.argv[2:]
from subprocess import check_output
W=json.loads(check_output(['node','-e',"import('./src/levels.js').then(m=>console.log(JSON.stringify(m.WORLDS.map(w=>[w.from,w.to]))))"]))
def wd(l): return [i for i,(a,b) in enumerate(W) if a<l<=b][0]
for c in cfg:
  r={}
  for line in open(f'{D}/{c}.jsonl'): d=json.loads(line); r[d['level']]=d
  sig=int(c.split('-')[0])
  wm=[S.mean(r[l]['meanAttempts'] for l in r if wd(l)==w) for w in range(3)]
  sp=[]
  for l in sorted(r):
    nb=[r[k]['medianAttempts'] for k in (l-2,l-1,l+1,l+2) if k in r and wd(k)==wd(l)]
    if r[l]['medianAttempts']>2*S.median(nb): sp.append((l,r[l]['name'],r[l]['medianAttempts'],S.median(nb)))
  lim=5 if sig==45 else 8
  w12=[r[l] for l in r if wd(l)<2]
  est=sum(x['simSecPerClear']+0.45*(x['meanAttempts']-1)+1.5 for x in w12)
  print(f"{c}: worldMeans {[round(x,2) for x in wm]} {'RISE' if wm[0]<wm[1]<wm[2] else 'NOT RISING'} | W1+W2 {est/60:.1f} min | spikes {sp} | over {[(l,r[l]['medianAttempts']) for l in r if r[l]['medianAttempts']>lim]} | capped {[(l,r[l]['capped']) for l in r if r[l]['capped']]} | ft1-5 {[r[l]['firstTry'] for l in range(1,6)] if sig==45 else ''}")
