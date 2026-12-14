# Rebuild levels.js from current levels + new candidate levels, with per-group difficulty ordering; remaps /tmp/bt results.
# Usage: python3 rebuild.py plan.json [apply]
import json,sys,os,shutil,subprocess
plan=json.load(open(sys.argv[1]))
P='/home/user/studio-o-hq/ventures/o-games/games/comet/src/levels.js'
lines=open(P).read().split('\n')
idx=[k for k,l in enumerate(lines) if l.startswith('  {"') or l.startswith('  { name')]
cur={n+1:lines[k] for n,k in enumerate(idx)}
CF=['70-4242','70-9090','45-4242','45-9090']
def res(src,s):
    # src: int (current level) or "cand:<dir>"
    f = f'/tmp/bt/s{s}-{src}.json' if isinstance(src,int) else f'{src[5:]}/r-{s}.json'
    try: return json.loads(open(f).read().strip().split('\n')[-1])
    except: return None
def key(src):
    a=[res(src,s) for s in CF[:2]]; b=[res(src,s) for s in CF[2:]]
    a=[x for x in a if x]; b=[x for x in b if x]
    return sum(x['medianAttempts']+0.5*x['meanAttempts'] for x in a)/max(1,len(a))+0.3*sum(x['meanAttempts'] for x in b)/max(1,len(b))
out=[]; sizes=[]
for world in plan['worlds']:
    n0=len(out)
    for grp in world:
        items=[]
        for it in grp:
            if isinstance(it,int): items.append((it,cur[it]))
            else:
                d=it['dir']; lvline='  '+open(d+'/line.txt').read().strip()
                items.append(('cand:'+d,lvline))
        if len(grp)>1 and plan.get('sort',True): items.sort(key=lambda x:key(x[0]))
        out+=items
    sizes.append(len(out)-n0)
print('sizes',sizes,'total',len(out))
for n,(src,_) in enumerate(out,1): 
    if src!=n: print(n,'<-',src, round(key(src),2))
if len(sys.argv)>2 and sys.argv[2]=='apply':
    head=lines[:idx[0]]; 
    body=[]; k=0
    # rebuild with world separators
    txt='\n'.join(head)
    a,b,c=sizes
    import re
    txt=re.sub(r"name: 'Dawn Belt', from: \d+, to: \d+",f"name: 'Dawn Belt', from: 0, to: {a}",txt)
    txt=re.sub(r"name: 'Rose Nebula', from: \d+, to: \d+",f"name: 'Rose Nebula', from: {a}, to: {a+b}",txt)
    txt=re.sub(r"name: 'Ion Deep', from: \d+, to: \d+",f"name: 'Ion Deep', from: {a+b}, to: {a+b+c}",txt)
    parts=[]; i=0
    for w,sz in enumerate(sizes):
        for j in range(sz): parts.append(out[i][1] if out[i][1].endswith(',') else out[i][1]+','); i+=1
        if w<2: parts.append(f'\n  // ---------------- World {w+2} ----------------')
    open(P,'w').write(txt+'\n'+'\n'.join(parts)+'\n];\n')
    if os.path.exists('/tmp/bt_prev'): shutil.rmtree('/tmp/bt_prev')
    shutil.copytree('/tmp/bt','/tmp/bt_prev')
    for f in os.listdir('/tmp/bt'): os.remove('/tmp/bt/'+f)
    for n,(src,_) in enumerate(out,1):
        for s in CF:
            f = f'/tmp/bt_prev/s{s}-{src}.json' if isinstance(src,int) else f'{src[5:]}/r-{s}.json'
            if os.path.exists(f):
                t=open(f).read(); import re; t=re.sub(r'"level":\d+,',f'"level":{n},',t,count=1); open(f'/tmp/bt/s{s}-{n}.json','w').write(t)
