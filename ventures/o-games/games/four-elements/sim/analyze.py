"""Turns out/*.jsonl into the tables the report quotes. Standard library only."""
import json, glob, collections, math, sys, os
D = collections.defaultdict
here = os.path.dirname(os.path.abspath(__file__))
def load(name):
    for f in sorted(glob.glob(f"{here}/out/{name}.[0-9]*.jsonl")):
        for line in open(f): yield json.loads(line)
def rate(w, n):
    p = w / n if n else 0
    return f"{100*p:5.1f}% ±{196*math.sqrt(max(p*(1-p),1e-9)/max(n,1)):.1f} (n={n:.0f})"
def score(w): return 1 if w == 1 else .5 if w == 0 else 0
def table(title): print("\n## " + title)

rows = list(load("pop"))
table(f"Population duels: {len(rows)} matches")
print("round length s", round(sum(r["t"] for r in rows)/sum(r["r"] for r in rows),1), " match fight time s", round(sum(r["t"] for r in rows)/len(rows),1), " rounds", round(sum(r["r"] for r in rows)/len(rows),2), " timeouts/round %", round(100*sum(r["to"] for r in rows)/sum(r["r"] for r in rows),2))
by = D(lambda: D(float))
gap = D(lambda: [0,0])
skill = D(lambda: [0,0,0,0,0]); ult = D(lambda: [0,0,0,0,0]); lead = D(lambda:[0,0])
sk_hi = D(lambda:[0,0]); styles = D(lambda:[0,0]); moves=D(lambda:[0,0,0])
for r in rows:
    a, b = r["a"], r["b"]
    s = score(r["w"])
    g = a["l"]-b["l"]; gap[g][0]+=s; gap[g][1]+=1; gap[-g][0]+=1-s; gap[-g][1]+=1
    for me, sc in ((a,s),(b,1-s)):
        x = by[me["l"]]
        x["n"]+=1; x["time"]+=r["t"]; x["rounds"]+=r["r"]
        for k,v in me.items():
            if isinstance(v,(int,float)) and k!="l": x[k]+=v
        for id,v in me["by"].items():
            m=moves[id]; m[0]+=v["casts"]; m[1]+=v["hits"]; m[2]+=v["dmg"]
        if g==0:
            styles[me["s"]][0]+=sc; styles[me["s"]][1]+=1
            for st in me["sets"]:
                for id in st["skills"]:
                    skill[id][0]+=sc; skill[id][1]+=1
                    if me["l"]>=6: sk_hi[id][0]+=sc; sk_hi[id][1]+=1
                ult[st["ult"]][0]+=sc; ult[st["ult"]][1]+=1
                lead[st["lead"]][0]+=sc; lead[st["lead"]][1]+=1
table("Win rate by level gap")
for g in sorted(gap): print(f"{g:+d}", rate(*gap[g]))
table("What a player does per minute of fighting, by level")
cols=["skills","skillHits","swaps","energy","low","escapes","perfect","defended","blocked","guardbreaks","ults","ultHits","reactions"]
print("lvl  "+" ".join(f"{c[:9]:>9}" for c in cols)+"  locked%  avgBestCombo dmg")
for l in sorted(by):
    x=by[l]; m=x["time"]/60
    print(f"{l:3}  "+" ".join(f"{x[c]/m:9.2f}" for c in cols)+f"  {100*x['locked']/x['time']:5.1f}  {x['maxCombo']/x['n']:.1f} {x['maxComboDmg']/x['n']:.0f}  round {x['time']/x['rounds']:.0f}s")
for name,t in (("Skill win rate at equal level (level 6+ after |)",skill),("Ultimates",ult)):
    table(name)
    for id,v in sorted(t.items(), key=lambda kv:-kv[1][0]/kv[1][1]):
        m=moves[id]
        print(f"{id:13}", rate(v[0],v[1]), "|", rate(*sk_hi[id]) if id in sk_hi else "", f"  hit/cast {m[1]/max(m[0],1):.2f} dmg/cast {m[2]/max(m[0],1):.1f} casts/owner-match {m[0]/max(v[1],1):.2f}")
table("Strikes: hits and damage per swing")
for e in ("Fire","Water","Earth","Air"):
    c=[sum(moves[f"{e}Strike{i}"][k] for i in range(1,5)) for k in range(3)]
    print(e, f"hit {c[1]/c[0]:.2f}  dmg/swing {c[2]/c[0]:.2f}")
tot=sum(m[2] for m in moves.values()); st=sum(m[2] for k,m in moves.items() if "Strike" in k); ul=sum(moves[u][2] for u in ult)
print(f"share of damage: strikes {100*st/tot:.0f}%  ultimates {100*ul/tot:.0f}%  skills {100*(tot-st-ul)/tot:.0f}%")
table("Lead element"); [print(k, rate(*v)) for k,v in lead.items()]
table("Style in the population"); [print(k, rate(*v)) for k,v in styles.items()]
for n in ("sets","sets4","sets11"):
    t=D(lambda:[0,0]); tt=[0,0]; e=[0,0,0,0,0]
    for r in load(n):
        s=score(r["w"]); t[(r["a"]["l"]+1)//2][0]+=s; t[(r["a"]["l"]+1)//2][1]+=1; tt[0]+=s; tt[1]+=1
        e[0]+=r["a"]["skillHits"]; e[1]+=r["b"]["skillHits"]; e[2]+=r["t"]/60; e[3]+=r["a"]["skills"]; e[4]+=r["b"]["skills"]
    if tt[1]:
        table(f"Two sets against one: {n}"); print("all", rate(*tt), f" skills landed/min {e[0]/e[2]:.1f} vs {e[1]/e[2]:.1f}; used/min {e[3]/e[2]:.1f} vs {e[4]/e[2]:.1f}")
        for k in sorted(t): print(f"levels {2*k-1}-{2*k}", rate(*t[k]))
for n in ("basic","theme"):
    t=D(lambda:[0,0]); tl=D(lambda:[0,0])
    for r in load(n):
        s=score(r["w"]); t[r["tag"]][0]+=s; t[r["tag"]][1]+=1; tl[(r["tag"],r["a"]["l"])][0]+=s; tl[(r["tag"],r["a"]["l"])][1]+=1
    table("Against random sets: "+n)
    for k in t: print(f"{k:11}", rate(*t[k]), "  by level", {l:f"{100*tl[(k,l)][0]/tl[(k,l)][1]:.0f}%" for (kk,l) in sorted(tl) if kk==k})
for n in ("elements","styles","lead","ladder"):
    t=D(lambda:[0,0]); tot_=D(lambda:[0,0]); to=D(lambda:[0,0])
    for r in load(n):
        a,b=r["tag"].split(">"); s=score(r["w"])
        for x,y,q in((a,b,s),(b,a,1-s)):
            t[(x,y)][0]+=q; t[(x,y)][1]+=1; tot_[x][0]+=q; tot_[x][1]+=1
            to[x][0]+=r["to"]; to[x][1]+=r["r"]
    names=list(tot_)
    table(n+" (row beats column %)"); print(" "*10+" ".join(f"{x[:8]:>8}" for x in names)+"       all   timeouts")
    for x in names: print(f"{x:10}"+" ".join(f"{100*t[(x,y)][0]/t[(x,y)][1]:8.0f}" if t[(x,y)][1] else "       -" for y in names)+"   "+rate(*tot_[x])+f"  {100*to[x][0]/to[x][1]:.1f}%")
table("Teams")
for n in ("team2","team2old","team3","team3old"):
    R=list(load(n))
    if not R: continue
    q=lambda k:sum(r[k] for r in R)
    ld=sorted(r["dmg"] for r in R)
    print(f"{n:9} matches {len(R)} round {q('t')/q('r'):.0f}s timeouts {100*q('to')/q('r'):.1f}%  team with first KO wins round {100*q('kept')/q('firstKo'):.0f}%  time spent watching {100*q('watched')/q('t'):.0f}%  unable to act {100*q('locked')/len(R):.0f}%  biggest combo dmg avg {sum(ld)/len(ld):.0f} p99 {ld[int(.99*len(ld))]:.0f} longest combo {max(r['ct'] for r in R):.1f}s")
table("Brawl")
for spread in (True,False):
    t=D(lambda:D(float)); n=0
    for r in load("brawl"):
        if r["tag"]!=spread: continue
        n+=1
        for x in r["rows"]:
            k=(x["l"]+1)//2; y=t[k]; y["n"]+=1
            for c in("kos","deaths","points","minutes","ganged","locked","assists"): y[c]+=x[c]
            y["pay"]+=min(240,20*x["minutes"]+20*x["kos"]); y["cap"]+=20*x["minutes"]+20*x["kos"]>=240
            y["zero"]+=x["kos"]==0
    print("all levels in one server" if spread else "similar levels together", n, "rounds")
    for k in sorted(t):
        y=t[k]; m=y["n"]; print(f"  levels {2*k-1}-{2*k}  KOs {y['kos']/m:.1f} deaths {y['deaths']/m:.1f} points {y['points']/m:.1f}  KO'd by a group {100*y['ganged']/max(y['deaths'],1):.0f}%  unable to act {100*y['locked']/m/480:.0f}%  no KO {100*y['zero']/m:.0f}%  Essence {y['pay']/m:.0f} capped {100*y['cap']/m:.0f}%")

table("Quick match against open spots")
for n in ("quick","open"):
    R=list(load(n)); one=0; b=[0,0,0]; nw=[0,0]; mix=D(lambda:[0,0]); gaps=0; expert=[0,0]
    for r in R:
        x,y=r["a"],r["b"]; s=score(r["w"]); w,l=(x,y) if r["w"]==1 else (y,x)
        one+= r["w"]!=0 and r["r"]==2 and l["damage"]<.5*w["damage"]
        gaps+=abs(x["l"]-y["l"])>=3
        for me,ot,sc in((x,y,s),(y,x,1-s)):
            if me["l"]<=2: b[0]+=sc; b[1]+=1; b[2]+=(sc==0 and r["r"]==2 and me["damage"]<.5*ot["damage"])
            if me["l"]>=6: expert[0]+=sc; expert[1]+=1
            if len(me["sets"])==1 and len(ot["sets"])==2: nw[0]+=sc; nw[1]+=1
    print(f"{n}: {len(R)} duels, one-sided {100*one/len(R):.0f}%, level gap of 3 or more {100*gaps/len(R):.0f}%, beginners (level 1-2) win {rate(b[0],b[1])}, beginners crushed {100*b[2]/max(b[1],1):.0f}%, experts (6+) win {rate(*expert)}, one-set player against two-set {rate(*nw)}")
for n in ("quick2","open2"):
    R=list(load(n)); one=sum(r["w"]!=0 and r["r"]==2 and min(r["x"],r["y"])<.5*max(r["x"],r["y"]) for r in R)
    print(f"{n}: {len(R)} 2v2 matches, one-sided {100*one/max(len(R),1):.0f}%")

# What the economy run needs from the fights.
T={"level":{}, "team":{}, "brawl":{}}
for l in range(1,9):
    R=[(r,m) for r in rows for m in (r["a"],r["b"]) if m["l"]==l]
    T["level"][l]={"seconds":sum(r["t"] for r,_ in R)/len(R),"rounds":sum(r["r"] for r,_ in R)/len(R),
        **{k:[m[k] for _,m in R][:600] for k in ("skillHits","reactions","maxCombo","ultHits","perfect","defended")}}
    B=[x for r in load("brawl") for x in r["rows"] if x["l"]==l]
    T["brawl"][l]={"kos":[x["kos"] for x in B],"minutes":[x["minutes"] for x in B]}
for n in ("team2","team3"):
    R=list(load(n)); T["team"][n]={"seconds":sum(r["t"] for r in R)/len(R),"rounds":sum(r["r"] for r in R)/len(R)}
json.dump(T,open(f"{here}/out/tables.json","w"))
table("Fights shorter than a minute (sum of all rounds)")
for n in ("pop","quick","open"):
    R=[r["t"] for r in load(n)]
    if R: print(f"{n:6} under 45 s {100*sum(t<45 for t in R)/len(R):.0f}%  under 60 s {100*sum(t<60 for t in R)/len(R):.0f}%  under 30 s {100*sum(t<30 for t in R)/len(R):.1f}%   middle {sorted(R)[len(R)//2]:.0f} s")
