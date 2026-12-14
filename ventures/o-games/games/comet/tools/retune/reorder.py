import json,sys,os,shutil,statistics as st
groups=[range(25,30),range(30,35),range(35,40),range(40,45),range(45,49),range(49,53),range(53,57),range(57,69)]
def r(s,l):
    try: return json.loads(open(f'/tmp/bt/s{s}-{l}.json').read().strip().split('\n')[-1])
    except: return None
perm={l:l for l in range(1,69)}
for g in groups:
    ls=list(g)
    def key(l):
        a=[r(s,l) for s in ['70-4242','70-9090']]; b=[r(s,l) for s in ['45-4242','45-9090']]
        a=[x for x in a if x]; b=[x for x in b if x]
        return sum(x['medianAttempts']+0.5*x['meanAttempts'] for x in a)/max(1,len(a)) + 0.3*sum(x['meanAttempts'] for x in b)/max(1,len(b))
    srt=sorted(ls,key=key)
    for newpos,old in zip(ls,srt): perm[newpos]=old   # new position <- old level
print({k:v for k,v in perm.items() if k!=v})
if len(sys.argv)>1 and sys.argv[1]=='apply':
    P='/home/user/studio-o-hq/ventures/o-games/games/comet/src/levels.js'
    lines=open(P).read().split('\n')
    idx=[k for k,l in enumerate(lines) if l.startswith('  {"') or l.startswith('  { name')]
    old=[lines[k] for k in idx]
    for n in range(1,69): lines[idx[n-1]]=old[perm[n]-1]
    open(P,'w').write('\n'.join(lines))
    os.makedirs('/tmp/bt_old',exist_ok=True)
    for f in os.listdir('/tmp/bt'): shutil.copy('/tmp/bt/'+f,'/tmp/bt_old/'+f)
    for n in range(1,69):
        for s in ['70-4242','70-9090','45-4242','45-9090']:
            src=f'/tmp/bt_old/s{s}-{perm[n]}.json'; dst=f'/tmp/bt/s{s}-{n}.json'
            if os.path.exists(src):
                t=open(src).read().replace(f'"level":{perm[n]},',f'"level":{n},',1); open(dst,'w').write(t)
            elif os.path.exists(dst): os.remove(dst)
