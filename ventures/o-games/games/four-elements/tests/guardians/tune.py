"""Chooses the Guardians' health. For every Guardian, level and team size it plays bot fights at many healths, fits
the chance to win against health, and reads off the health that gives the wanted chance.
  python3 tests/guardians/tune.py [fights]          suggests numbers (about 12 minutes on 4 cores with 240)
  python3 tests/guardians/tune.py [fights] check    measures the numbers in the tables
Wanted: Challenger's first tries as in sim/RESULTS.md, so a player alone wins under 10%. Champion and Legend at the
fifth try. Every added player makes each of them easier."""
import math, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
GUARDIANS = ["EmberFox", "FrostStag", "SandWyrm", "ThunderRoc"]
WANT = {"Challenger": (0, (7, 17, 22, 33)), "Champion": (4, (20, 30, 38, 50)), "Legend": (4, (4, 8, 15, 20))}
fights = int(sys.argv[1]) if len(sys.argv) > 1 else 240
check = "check" in sys.argv

def play(job, part):
    g, level, n = job
    out = subprocess.run(["lune", "run", "tests/guardians/measure.luau", g, level, str(n), str(WANT[level][0]), str(fights), "0" if check else "0.45"], capture_output=True, text=True, check=True).stdout
    return job, [(float(f[4]), int(f[5]), float(f[6])) for f in (line.split() for line in out.splitlines())]

def fit(rows, want):
    """Logistic regression of winning on log health, with a weak prior on the slope; returns the health for `want`."""
    mid = sum(math.log(h) for h, _, _ in rows) / len(rows)
    a, b = 0.0, -5.0
    for _ in range(60):
        ga, gb, aa, ab, bb = 0, -(b + 7) / 9, 1e-6, 0, 1 / 9
        for h, w, _ in rows:
            x = math.log(h) - mid
            p = 1 / (1 + math.exp(-max(-30, min(30, a + b * x))))
            q = p * (1 - p)
            ga += w - p; gb += (w - p) * x; aa += q; ab += q * x; bb += q * x * x
        d = aa * bb - ab * ab
        a += max(-1, min(1, (bb * ga - ab * gb) / d)); b += max(-2, min(2, (aa * gb - ab * ga) / d))
    return math.exp(mid + (math.log(want / (100 - want)) - a) / b), b

jobs = [(g, level, n) for level in WANT for g in GUARDIANS for n in (4, 3, 2, 1)]
with ThreadPoolExecutor(4) as pool: got = dict(pool.map(lambda j: play(j, 0), jobs))
for level, (_, want) in WANT.items():
    for g in GUARDIANS:
        cells = []
        for n in (1, 2, 3, 4):
            rows = got[(g, level, n)]
            if check: cells.append(f"{100 * sum(w for _, w, _ in rows) / len(rows):.0f}% ({want[n - 1]}) {sum(t for _, _, t in rows) / len(rows):.0f}s")
            else:
                h, slope = fit(rows, want[n - 1])
                cells.append(f"{h:.0f} [{slope:.1f}]")
        print(f"{level:10} {g:10} " + "  ".join(cells))
