"""Guardian Fights as a race: the team empties the Guardian's health before it runs out of lives.
The plan gives scaling by player count but no health or damage, so those two are calibrated to the plan's own
goal (plan/build.md): an average player alone clears Challenger in under 10% of first tries and about 60% by the tenth."""
import random, sys, collections
SCALE = {1:(1.00,1.00,3,0), 2:(1.70,.85,2,2), 3:(2.35,.78,2,3), 4:(3.00,.75,2,4)}  # boss health, player health, KOs each, shared revives
def fight(n, dodge, dps, rng, boss, dmg, allshare, legend=False, scale=SCALE, gap=6.0):
    """One attempt. allshare = share of attacks that threaten everyone instead of one player."""
    H, P, lives, rev = scale[n]
    if legend: lives -= 1; rev //= 2; gap *= .8
    hp = [120*P]*n; left = [lives]*n; down = [None]*n; h = boss*H; t = 0.0
    limit = 360 if legend else 900
    group = {1:0, 2:.10, 3:.20, 4:.28}[n]                      # extra group attacks, always aimed at everyone
    while t < limit:
        t += gap
        for i in range(n):                                     # a knocked-out player returns after 5 s while lives last
            if down[i] is not None and down[i] > 0 and t >= down[i]: down[i] = None; hp[i] = 120*P
        up = [i for i in range(n) if down[i] is None]
        if not up:                                             # everyone down at once loses; alone, only the last knock-out does
            if n == 1 and down[0] is not None and down[0] > 0: continue
            return False, t, h/(boss*H)
        busy = 1 if rev > 0 and any(d == -1 for d in down) and len(up) > 1 else 0
        h -= sum(dps[i] for i in up[busy:]) * gap * rng.uniform(.7, 1.3)
        if h <= 0: return True, t, 0
        if busy and rng.random() < .55:                        # 3 s beside them without being hit
            j = down.index(-1); down[j] = None; hp[j] = 60*P; rev -= 1
        targets = up if rng.random() < allshare + group else [rng.choice(up)]
        for i in targets:
            if rng.random() > dodge[i]:
                hp[i] -= dmg * rng.uniform(.7, 1.3)
                if hp[i] <= 0:
                    left[i] -= 1
                    down[i] = t + 5 if left[i] > 0 else -1
    return False, t, h/(boss*H)
def player(level, tries):
    """Chance to avoid an attack and damage per second. Both grow with skill and with knowing the pattern."""
    know = 1 - .8**tries
    return min(.95, .42 + .035*level + .20*know), (3.2 + .45*level) * (1 + .25*know)
def rate(n, level, tries, boss, dmg, allshare, N=1500, seed=1, **k):
    rng = random.Random(seed); w = 0; T = 0
    for _ in range(N):
        ps = [player(max(1, min(8, rng.gauss(level, .7))), tries) for _ in range(n)]
        ok, t, _ = fight(n, [p[0] for p in ps], [p[1] for p in ps], rng, boss, dmg, allshare, **k)
        w += ok; T += t
    return w/N, T/N
def calibrate(allshare=.5, dmg=20):
    lo, hi = 200, 9000
    for _ in range(12):
        mid = (lo+hi)/2
        if rate(1, 4.5, 0, mid, dmg, allshare, 800)[0] > .07: lo = mid
        else: hi = mid
    return (lo+hi)/2
if __name__ == "__main__":
    dmg = 20
    for a in (.3, .6, 1.0):
        boss = calibrate(a, dmg)
        print(f"\nattacks that threaten everyone: {a:.0%}  (Guardian health found: {boss:.0f})")
        print("players  1st try  5th try  10th try  minutes  | Legend 10th try  Legend 25th try")
        for n in (1,2,3,4):
            r = [rate(n, 4.5, k, boss, dmg, a) for k in (0,4,9)]
            L = [rate(n, 4.5, k, boss, dmg, a, legend=True)[0] for k in (9,24)]
            print(f"{n:7}  {r[0][0]:7.0%}  {r[1][0]:7.0%}  {r[2][0]:8.0%}  {r[2][1]/60:7.1f}  | {L[0]:8.0%} {L[1]:14.0%}")
    a = .6; boss = calibrate(a, dmg)
    print("\nsolo by skill level, tries until first clear (median, 200 = never)")
    for l in range(1, 9):
        rng = random.Random(l); out = []
        for _ in range(300):
            k = 0
            while k < 200:
                d, q = player(l, k); k += 1
                if fight(1, [d], [q], rng, boss, dmg, a)[0]: break
            out.append(k)
        out.sort(); print(l, out[150], "90th percentile", out[270])
    print("\nother scalings, average players: 1st try / 10th try for 1, 2, 3, 4 players")
    for name, f, lives, rev in (("plan", (1,1.7,2.35,3.0), (3,2,2,2), (0,2,3,4)),
            ("3 KOs each at two players", (1,1.7,2.35,3.0), (3,3,2,2), (0,2,3,4)),
            ("pair health 150%", (1,1.5,2.35,3.0), (3,2,2,2), (0,2,3,4)),
            ("pair health 150%, 3 revives", (1,1.5,2.2,2.8), (3,2,2,2), (0,3,4,5)),
            ("health 150/210/270, revives 3/4/5", (1,1.5,2.1,2.7), (3,2,2,2), (0,3,4,5)),
            ("health 140/200/260, revives 3/4/5", (1,1.4,2.0,2.6), (3,2,2,2), (0,3,4,5))):
        sc = {n:(f[n-1], SCALE[n][1], lives[n-1], rev[n-1]) for n in SCALE}
        for sh in (.3, .6):
            b = calibrate(sh, dmg)
            print(f"{name:42} shared {sh:.0%}", "  ".join(f"{rate(n,4.5,0,b,dmg,sh,scale=sc)[0]:.0%}/{rate(n,4.5,9,b,dmg,sh,scale=sc)[0]:.0%}" for n in (1,2,3,4)), " Legend 25th:", " ".join(f"{rate(n,4.5,24,b,dmg,sh,scale=sc,legend=True)[0]:.0%}" for n in (1,2,3,4)))
