"""Guardian Fights as a race: the team empties the Guardian's health before it runs out of lives.
The plan gives scaling by player count but no health or damage, so those two are calibrated to the plan's own
goal (plan/build.md): an average player alone clears Challenger in under 10% of first tries and about 60% by the tenth."""
import random, sys, collections
SCALE = {1:(1.00,1.00,3,0), 2:(1.70,.85,2,2), 3:(2.35,.78,2,3), 4:(3.00,.75,2,4)}  # boss health, player health, KOs each, shared revives
# Second round: tuned so every added player makes it easier, at every level. Rule that goes with it: at most half of a
# Guardian's ordinary attacks may threaten everyone; the rest aim at one player.
NEW = {"Challenger": {1:(1.00,1.00,3,0), 2:(1.25,.85,2,2), 3:(1.95,.78,2,3), 4:(2.35,.75,2,4)},
       "Legend":     {1:(1.00,1.00,2,0), 2:(0.95,.85,1,2), 3:(1.70,.78,1,3), 4:(2.15,.75,1,4)}}
NEW["Champion"] = NEW["Challenger"]
def fight(n, dodge, dps, rng, boss, dmg, allshare, legend=False, scale=SCALE, gap=6.0):
    """One attempt. allshare = share of attacks that threaten everyone instead of one player."""
    H, P, lives, rev = scale[n]
    if legend: gap *= .8                                      # knock-outs and revives per level come from the table passed in
    if legend and scale is SCALE: lives -= 1; rev //= 2       # the first plan's rule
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
    for name, tables in (("first plan", None), ("new numbers", NEW)):
        print(f"\n{name}: chance to win for 1, 2, 3, 4 players")
        for a in (.3, .5, .6):
            boss = calibrate(a, dmg); print(f" {a:.0%} of attacks threaten everyone")
            for lvl, tries, down, leg in (("Challenger", 0, 0, False), ("Challenger", 4, 0, False), ("Champion", 4, .8, False), ("Legend", 4, 0, True), ("Legend", 14, 0, True)):
                row = []
                for skill in (3, 4.5, 6):
                    row.append("/".join(f"{100*rate(n, skill-down, tries, boss, dmg, a, 1000, legend=leg, scale=tables[lvl] if tables else SCALE)[0]:.0f}" for n in (1,2,3,4)))
                print(f"   {lvl:10} try {tries+1:2}:  beginners {row[0]:14} average {row[1]:14} good {row[2]}")
