"""Win rate per tag for every variant in out/fix."""
import json, glob, os, collections, math
h = os.path.dirname(os.path.abspath(__file__)); V = collections.defaultdict(lambda: collections.defaultdict(lambda: [0, 0])); X = collections.defaultdict(lambda: [0,0,0])
for f in sorted(glob.glob(h + "/out/fix/*.jsonl")):
    name = os.path.basename(f).split(".")[0]
    for line in open(f):
        r = json.loads(line); s = {0: .5, 1: 1, 2: 0}[r["w"]]; X[name][0] += r["t"]; X[name][1] += r["r"]; X[name][2] += r.get("to", 0)
        tag = str(r["tag"])
        if ">" in tag:
            a, b = tag.split(">")
            for k, q in ((a, s), (b, 1-s)): V[name][k][0] += q; V[name][k][1] += 1
        elif "pop" in name:
            if r["a"]["l"] == r["b"]["l"]:
                for me, q in ((r["a"], s), (r["b"], 1-s)):
                    for st in me["sets"]:
                        for i in st["skills"]: V[name][i][0] += q; V[name][i][1] += 1
        else: V[name][tag][0] += s; V[name][tag][1] += 1
for n, t in V.items():
    print(f"\n{n}  round {X[n][0]/X[n][1]:.0f} s")
    print("  " + "  ".join(f"{k} {100*w/c:.0f}±{98*math.sqrt(w/c*(1-w/c)*4/c)/1:.0f}" if 0 < w < c else f"{k} {100*w/c:.0f}" for k, (w, c) in sorted(t.items(), key=lambda kv: -kv[1][0]/kv[1][1])))
