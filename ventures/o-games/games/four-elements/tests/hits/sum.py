"""Adds up the result files of several runs of many.luau: python3 -I tests/hits/sum.py a.json b.json ... [--like text]"""
import json, sys
args = sys.argv[1:]
like = args[args.index("--like") + 1] if "--like" in args else None
files = [a for i, a in enumerate(args) if not a.startswith("--") and (i == 0 or args[i - 1] != "--like")]
counts, causes, moments = {}, {}, {}
for f in files:
    d = json.load(open(f))
    for k, n in (d["counts"] or {}).items(): counts[k] = counts.get(k, 0) + n
    for k, n in (d.get("moments") or {}).items(): moments[k] = moments.get(k, 0) + n
    for c in d["causes"] or []:
        x = causes.setdefault((c["code"], c["key"]), {"n": 0, "ex": []})
        x["n"] += c["n"]; x["ex"] += c["examples"]
if not like: print("  ".join(f"{k} {round(n)}" for k, n in sorted(counts.items())))
groups = {}
for (code, key), x in causes.items(): groups.setdefault(code, []).append((x["n"], key, x["ex"]))
for code, list_ in sorted(groups.items(), key=lambda g: -sum(x[0] for x in g[1])):
    if like and like not in code: continue
    print(f"\n{code}: {sum(x[0] for x in list_)} in {moments.get(code, 0)} moments")
    for n, key, ex in sorted(list_, key=lambda x: -x[0])[: 40 if like else 9]:
        print(f"  {n:5} {key}")
        for e in ex[: 3 if like else 1]: print(f"          {e[:230]}")
