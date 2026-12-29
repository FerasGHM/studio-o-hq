"""Measures the balance of the game's own rules with bots and lays it beside the simulation's results.

  python3 tests/rules/balance.py                       everything, about 25,000 matches (some minutes)
  python3 tests/rules/balance.py --jobs basic,styles   only these
  python3 tests/rules/balance.py --scale 2 GustPalm.push=70   more matches, with changed numbers
  python3 tests/rules/balance.py --sets                all 1,140 possible sets, then the best 60 again

± is the 95% range of our number. "sim" is sim/RESULTS.md, which has a range of its own.
"""
import collections, json, math, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
args = sys.argv[1:]
def option(name, default):
    if name not in args: return default
    i = args.index(name); v = args[i + 1]; del args[i:i + 2]; return v
scale = float(option("--scale", 1)); only = option("--jobs", None)
sets = "--sets" in args
if sets: args.remove("--sets")
rules, CORES = args, os.cpu_count() or 4
COUNT = dict(pop=6400, sets=3200, basic=2400, elements=2400, styles=3200, theme=1600, ladder=1600, team2=640, team3=480, brawl=48, quick=1600, open=1600, far=1600, mirror=3200, basicFire=2400, basicWater=2400, basicEarth=2400, basicAir=2400)
SIM = {
    "pop": dict(round=35.5, gap1=68.7, gap2=78.1, gap3=84.7, TideWhip=54.7, Slipstream=54.6, CometDrive=52.2, Crescent=52.1, Skystep=51.9, GustPalm=51.4, StoneShot=51.3, EmberRush=50.8, Undertow=50.5, FlareBurst=50.3, CinderKick=50.3, Geyser=49.9, FaultLine=49.4, Downburst=49.2, Pillar=48.5, Quake=47.8, Bulwark=46.8, TideShell=46.6, Backdraft=46.6, Deflect=45.2),
    "sets": {"2v1": 55.1}, "basic": dict(Water=51.7, Earth=52.0, Air=42.2, Fire=49.0),
    "theme": dict(defend=27.5, ranged=52.2, launch=55.0, rush=60.3, guardbreak=54.4),
    "elements": dict(Water=54.9, Fire=49.9, Earth=50.8, Air=44.4),
    "styles": dict(rusher=53.8, balanced=54.1, turtle=46.9, sniper=38.1, striker=57.1),
    "team2": dict(round=41, firstko=83, locked=26), "team3": dict(round=44, firstko=81, locked=23),
}
pool = ThreadPoolExecutor(CORES)
def run(job, n, first=1):
    parts = CORES * 4; c = max(1, round(n / parts))
    def one(k):
        p = subprocess.run(["lune", "run", "tests/rules/jobs", job, str(first + k * c), str(c), *rules], capture_output=True, text=True)
        if p.returncode: sys.exit(p.stderr[-2000:])
        return [json.loads(l) for l in p.stdout.splitlines()]
    return [r for part in pool.map(one, range(parts)) for r in part]
S = {0: .5, 1: 1, 2: 0}
class Rate:
    def __init__(self): self.w = self.n = 0
    def add(self, w): self.w += w; self.n += 1
    def pct(self): return 100 * self.w / max(1, self.n)
    def pm(self): p = self.pct() / 100; return 196 * math.sqrt(max(p * (1 - p), 1e-9) / max(1, self.n))
far, compared = [], 0
def show(job, table):
    global compared
    for k, r in sorted(table.items(), key=lambda x: -x[1].pct()):
        sim = SIM.get(job, {}).get(k)
        line = f"  {k:12} {r.pct():5.1f} ±{r.pm():.1f}  (n={r.n})"
        if sim is not None:
            d = r.pct() - sim; compared += 1
            line += f"   sim {sim:5.1f}  {d:+.1f}"
            if abs(d) > 3: far.append(f"{job} {k} {d:+.1f}")
        print(line)
table = lambda: collections.defaultdict(Rate)
def versus(rows):  # tags "a" or "a>b"
    t = table()
    for r in rows:
        a, _, b = str(r["tag"]).partition(">")
        t[a].add(S[r["w"]])
        if b: t[b].add(1 - S[r["w"]])
    return t
def seconds(rows): return sum(r["t"] for r in rows) / sum(r["r"] for r in rows)

if sets:
    rows = run("every", 1140 * 12 * scale); t = versus(rows); sk = table()
    for r in rows:
        for i in r["tag"].split("+"): sk[i].add(S[r["w"]])
    print("Every possible set against random ones, by skill:"); print("  " + "  ".join(f"{k} {v.pct():.0f}" for k, v in sorted(sk.items(), key=lambda x: -x[1].pct())))
    guess = lambda k: sum(sk[i].pct() / 100 for i in k.split("+")) - 1
    rank = sorted(t, key=lambda k: -(t[k].w + 10 * guess(k)) / (t[k].n + 10))
    os.makedirs("build/balance", exist_ok=True)
    json.dump([k.split("+") for k in rank[:60]], open("build/balance/top.json", "w"))
    T = versus(run("top", 6000 * scale, 200001)); best = sorted(T, key=lambda k: -T[k].pct())
    print(f"Strongest (±{T[best[0]].pm():.0f}): " + "  ".join(f"{k} {T[k].pct():.0f}" for k in best[:10]))
    F = versus(run("field", 6000 * scale, 400001)); b = sorted(F, key=lambda k: -F[k].pct())
    print("Best 60 against each other: " + "  ".join(f"{k} {F[k].pct():.0f}" for k in b[:6]) + f"  ... worst {F[b[-1]].pct():.0f}")
    sys.exit()

for job in (only.split(",") if only else COUNT):
    rows = run(job, COUNT[job] * scale)
    print(f"\n## {job}: {len(rows)} matches")
    if job == "pop":
        gap, skill, style, ult = table(), table(), table(), table()
        worst = {"maxComboDmg": 0}; wait = time = 0; moves = collections.defaultdict(lambda: [0, 0, 0])
        for r in rows:
            for me, foe, s in ((r["a"], r["b"], S[r["w"]]), (r["b"], r["a"], 1 - S[r["w"]])):
                g = me["l"] - foe["l"]
                if g > 0: gap[f"gap{g}"].add(s)
                if g == 0:
                    style[me["s"]].add(s)
                    for st in me["sets"]:
                        ult[st["ult"]].add(s)
                        for i in st["skills"]: skill[i].add(s)
                worst["maxComboDmg"] = max(worst["maxComboDmg"], me["maxComboDmg"]); time += r["t"]
                if len(me["sets"]) == 1: wait += me["waiting"]
                for i, m in me["by"].items():
                    for k, f in enumerate(("casts", "hits", "dmg")): moves[i][k] += m[f]
        print(f"  a round lasts {seconds(rows):.1f} s (sim 35.5); biggest combo {worst['maxComboDmg']:.0f} damage; one-set players wait for energy {100*wait/time:.1f}% of the time")
        show(job, gap); show(job, skill); print("  ultimates"); show(job, ult); print("  styles"); show(job + "x", style)
        print("  hits per use: " + "  ".join(f"{i} {m[1]/max(1,m[0]):.2f}" for i, m in sorted(moves.items()) if "Strike" not in i))
    elif job in ("team2", "team3"):
        n = sum(r["firstKo"] for r in rows)
        print(f"  round {seconds(rows):.0f} s (sim {SIM[job]['round']}); first knockout wins {100*sum(r['kept'] for r in rows)/n:.0f}% (sim {SIM[job]['firstko']}); unable to act {100*sum(r['locked'] for r in rows)/len(rows):.0f}% (sim {SIM[job]['locked']}); biggest combo {max(r['dmg'] for r in rows):.0f}")
    elif job == "brawl":
        by = collections.defaultdict(list)
        for r in rows:
            for x in r["rows"]: by[(x["l"] + 1) // 2].append(x)
        for l, xs in sorted(by.items()): print(f"  levels {2*l-1}-{2*l}: " + "  ".join(f"{k} {sum(x[k] for x in xs)/len(xs):.2f}" for k in ("kos", "deaths", "assists", "locked")))
    elif job == "quick" or job == "open":
        t = table()
        for r in rows:
            a, b, s = r["a"], r["b"], S[r["w"]]
            for me, foe, v in ((a, b, s), (b, a, 1 - s)):
                if me["l"] <= 2: t["beginners"].add(v)
                if me["l"] >= 6: t["experts"].add(v)
                if len(me["sets"]) < len(foe["sets"]): t["one set v two"].add(v)
        show(job, t)
    else:
        show(job, versus(rows))
if compared: print(f"\n{compared - len(far)} of {compared} numbers within 3 points of the simulation" + (". Further away: " + ", ".join(far) if far else ""))
