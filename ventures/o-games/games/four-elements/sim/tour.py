"""Finds the strongest sets: all 1,140 sets against random ones, then the best 60 again.  python3 tour.py rule=value ..."""
import json, subprocess, collections, sys, os, math
os.chdir(os.path.dirname(os.path.abspath(__file__)))
rules = sys.argv[1:]
def go(job, n, first):
    c = n // 4
    ps = [subprocess.Popen(["lune", "run", "run", job, str(first+k*c), str(c), *rules], stdout=subprocess.PIPE, text=True) for k in range(4)]
    import threading; outs = [None]*4
    def rd(i): outs[i] = ps[i].communicate()[0]
    th = [threading.Thread(target=rd, args=(i,)) for i in range(4)]; [t.start() for t in th]; [t.join() for t in th]
    return [json.loads(l) for o in outs for l in o.splitlines()]
S = {0: .5, 1: 1, 2: 0}
def tally(R):
    t = collections.defaultdict(lambda: [0, 0])
    for r in R: t[r["tag"]][0] += S[r["w"]]; t[r["tag"]][1] += 1
    return t
n1 = int(os.environ.get("N1", 1140*12)); R = go("every", n1, 1); t = tally(R)
sk = collections.defaultdict(lambda: [0, 0])
for k, (w, c) in t.items():
    for i in k.split("+"): sk[i][0] += w; sk[i][1] += c
print("skills: " + "  ".join(f"{k} {100*w/c:.0f}" for k, (w, c) in sorted(sk.items(), key=lambda x: -x[1][0]/x[1][1])))
A = [r["a"] for r in R]; mins = sum(r["t"] for r in R)/60
print(f"skills used a minute {sum(a['skills'] for a in A)/mins:.1f}, time with a skill ready but no energy {100*sum(a['waiting'] for a in A)/60/mins:.1f}%, round {sum(r['t'] for r in R)/sum(r['r'] for r in R):.0f} s, timeouts {100*sum(r['to'] for r in R)/sum(r['r'] for r in R):.1f}%")
# rank by the set's own result blended with what its skills predict, then measure the best 60 properly
pred = lambda k: sum(sk[i][0]/sk[i][1] for i in k.split("+")) - 1
rank = sorted(t, key=lambda k: -(t[k][0] + 10*pred(k))/(t[k][1] + 10))
json.dump([k.split("+") for k in rank[:60]], open("out/top.json", "w"))
T = tally(go("top", int(os.environ.get("N2", 6000)), 200001))
best = sorted(T, key=lambda k: -T[k][0]/T[k][1])
print("strongest sets: " + "  ".join(f"{k} {100*T[k][0]/T[k][1]:.0f}" for k in best[:10]) + f"   (each about ±{98/math.sqrt(T[best[0]][1]):.0f}; best 60 average {100*sum(v[0] for v in T.values())/sum(v[1] for v in T.values()):.0f})")
low = rank[-60:]; print("weakest 60 on average", round(100*sum(t[k][0] for k in low)/sum(t[k][1] for k in low)))

F = tally(go("field", int(os.environ.get("N2", 6000)), 400001)); b = sorted(F, key=lambda k: -F[k][0]/F[k][1])
print("best 60 against each other: " + "  ".join(f"{k} {100*F[k][0]/F[k][1]:.0f}" for k in b[:6]) + f"  ... worst {100*F[b[-1]][0]/F[b[-1]][1]:.0f}")
