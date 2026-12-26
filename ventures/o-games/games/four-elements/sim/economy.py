"""Follows thousands of simulated players from their first minute until they own everything.
Fight results (length, skills landed, combos, KOs) come from the bot fights via out/tables.json; prices and payouts from config.luau.
python3 economy.py [players] [match minutes override]"""
import json, os, random, subprocess, sys, statistics as st, collections
import guardian as G
here = os.path.dirname(os.path.abspath(__file__))
C = json.loads(subprocess.check_output(["lune", "run", "config_json"], cwd=here))
for k, v in json.loads(os.environ.get("CHANGE", "{}")).items():  # CHANGE='{"pay.loss": 40}'
    a, b = k.split("."); assert b in C[a]; C[a][b] = v
T = json.load(open(here + "/out/tables.json"))
PAY, PRICE, M = C["pay"], C["price"], C["match"]
N = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
FORCE = float(sys.argv[2]) if len(sys.argv) > 2 else None
LOSE_ROUND = 23.0  # seconds, from idle.luau
WIN = float(os.environ.get("WIN", .5))  # share of fights won, .46 for a beginner in Quick Match, .26 on challenge pads
FRIEND_ROUND = 22.0  # a strong player against a friend who does not fight back
def match_minutes(fight_s, rounds, queue=True):
    if FORCE: return FORCE if queue else FORCE - .25
    return (M["INTRO"] + fight_s + (rounds-1)*M["BETWEEN_ROUNDS"] + M["OUTRO"] + M["LOBBY"] + (M["QUEUE"] if queue else 0)) / 60
def lvl(s): return str(max(1, min(8, round(s))))
# solo Guardian clear chance by level and number of earlier tries
BOSS = G.calibrate(.6, 20); GT = {}
def clear(level, tries, tier):
    k = (round(level), min(tries, 14), tier)
    if k not in GT: GT[k] = G.rate(1, k[0] - (.8 if tier else 0), k[1], BOSS, 20, .6, 250, legend=tier == 2, scale=G.NEW[('Challenger','Champion','Legend')[tier]])[0]
    return GT[k]

class P: pass
def new(kind, minutes_day, rng):
    p = P(); p.kind, p.day_len, p.rng = kind, minutes_day/60, rng
    p.s = max(1, min(6.5, rng.gauss(2.5, 1.2))); p.h = 0; p.E = 0; p.fights = 0; p.day = -1
    p.elements = 1; p.temples = 0; p.set2 = False; p.chap = 0; p.log = []; p.src = collections.Counter(); p.spent = 0
    p.third = [False]*4; p.ults = [1, 0, 0, 0]; p.gult = [False]*4; p.adv = [0]*4; p.queue_goal = None
    p.g = {(b, t): [0, False] for b in range(4) for t in range(3)}; p.quests = []; p.qdone = collections.Counter(); p.qseen = collections.Counter()
    p.story = kind != "battles only"; p.wait_gate = 0
    p.brawl, p.team = 0, 0
    return p
def shop(p):
    out = []
    if not p.third[0]: out.append((PRICE["thirdBasicFirst"], "skill", ("t", 0)))
    if p.ults[0] < 2: out.append((PRICE["secondUltFirst"], "ultimate", ("u", 0)))
    n = sum(p.adv); a = PRICE["advanced"][min(n, 5)]
    for e in range(p.elements):
        if e and not p.third[e]: out.append((PRICE["thirdBasicLater"], "skill", ("t", e)))
        if e and p.ults[e] < 2: out.append((PRICE["basicUltLater"], "ultimate", ("u", e)))
        if p.adv[e] < 2: out.append((a, "skill", ("a", e)))
        if not p.gult[e]: out.append((PRICE["guardianUlt"], "ultimate", ("g", e)))
    if not p.story:
        if not p.set2: out.append((PRICE["secondSet"], "second set", ("s", 0)))
        if p.elements < 4 and p.fights >= [0, C["gates"]["element3"], C["gates"]["element4"]][p.elements-1]:
            out.append((PRICE["elements"][p.elements-1], "element", ("e", 0)))
    return out
def owned_all(p): return p.elements == 4 and p.set2 and not shop(p)
def spend(p):
    while True:
        s = shop(p)
        if not s: return
        if p.queue_goal is None or p.queue_goal not in [x[2] for x in s]:
            must = [x for x in s if x[1] in ("element", "second set")]
            cheap = min(s)
            p.queue_goal = (must[0] if must and p.rng.random() < .5 else cheap if p.rng.random() < .6 else p.rng.choice(s))[2]
        item = next(x for x in s if x[2] == p.queue_goal)
        if p.E < item[0]: return
        p.E -= item[0]; p.spent += item[0]; k, e = item[2]; p.queue_goal = None
        if k == "t": p.third[e] = True
        elif k == "u": p.ults[e] += 1
        elif k == "a": p.adv[e] += 1
        elif k == "g": p.gult[e] = True
        elif k == "s": p.set2 = True
        elif k == "e": p.elements += 1
        p.log.append((p.h, item[1]))
def earn(p, n, src): p.E += n; p.src[src] += n
def band(p): return 0 if p.fights < 15 else 1 if p.fights < 65 else 2
def draw(p):
    r, b = p.rng, band(p)
    mode = "Brawl" if p.brawl > p.team else "Duel"
    g1 = [("play matches", [2,3,4][b]), ("win matches", [1,2,3][b])] + ([("KOs in Brawl", [3,5,8][b])] if mode == "Brawl" else [])
    g2 = [("land element skills", [10,15,25][b]), ("reactions", [10,20,30][b]), ("combo hits", [5,6,8][b]), ("land ultimates", [1,3,5][b]), ("perfect guards", [2,5,8][b]), ("defensive stops", [1,2,3][b])] + ([("win with both sets", 1)] if p.set2 else [])
    g3 = [("new mode", 1)] + ([("story chapter", 2 if b == 2 else 1)] if p.story and p.chap < 32 and can_story(p) else []) + ([("guardian", b+1)] if any(not v[1] for v in p.g.values()) else [])
    p.quests = [[n, need, 0, False] for n, need in (r.choice(g1), r.choice(g2), r.choice(g3))]
    for q in p.quests: p.qseen[(q[0], b)] += 1
    p.qb = b
def note(p, name, n, best=False):
    for q in p.quests:
        if q[0] == name and not q[3]:
            q[2] = max(q[2], n) if best else q[2] + n
            if q[2] >= q[1]: q[3] = True; p.qdone[(name, p.qb)] += 1; earn(p, PAY["dailyQuest"], "daily quests")
def tick(p, minutes):
    p.h += minutes/60
    d = int(p.h / p.day_len)
    if d != p.day: p.day = d; draw(p)
def fought(p, seconds_scale=1):
    t, r = T["level"][lvl(p.s)], p.rng
    i = r.randrange(len(t["skillHits"]))
    share = 1 / max(1, min(p.elements, 3))
    note(p, "land element skills", t["skillHits"][i]*share); note(p, "reactions", t["reactions"][i]); note(p, "combo hits", t["maxCombo"][i], True)
    note(p, "land ultimates", t["ultHits"][i]); note(p, "perfect guards", t["perfect"][i]); note(p, "defensive stops", t["defended"][i])
    p.fights += 1; p.s += (8 - p.s) * .004
    note(p, "play matches", 1)
def battle(p):
    r = p.rng; x = r.random(); L = lvl(p.s)
    if x < .2:                                     # Brawl, a whole round
        t = T["brawl"][L]; i = r.randrange(len(t["kos"])); tick(p, 480/60 + .5)
        fought(p); note(p, "KOs in Brawl", t["kos"][i]); note(p, "new mode", 1); p.brawl += 1
        earn(p, min(PAY["brawlMax"], PAY["brawlMinute"]*t["minutes"][i] + PAY["brawlKo"]*t["kos"][i]), "matches")
        return
    pc = x < .35
    if pc or x < .7: t = T["level"][L]; mins = match_minutes(t["seconds"], t["rounds"], not pc)
    else: t = T["team"][r.choice(("team2", "team3"))]; mins = match_minutes(t["seconds"], t["rounds"])
    tick(p, mins * r.uniform(.8, 1.2)); p.team += 1
    won = r.random() < (.9 if p.fights < 3 else WIN)
    fought(p)
    if won: note(p, "win matches", 1); note(p, "win with both sets", r.random() < .7)
    if pc or x > .9: note(p, "new mode", 1)
    earn(p, (PAY["win"] if won else PAY["loss"]) * (PAY["pcSame"] if pc else 1), "matches")
def can_story(p):
    if p.chap >= 32: return False
    # prologue, 9, Ash, 9, Ash, 9, two finale chapters
    return not (p.chap == 11 and p.fights < C["gates"]["temple2"]) and not (p.chap == 21 and p.fights < C["gates"]["temple3"])
def story(p):
    c, r = p.chap, p.rng; S = PAY["story"]
    slow = 2 ** ((4 - p.s) / 3)
    if c == 0: tick(p, 5); earn(p, S["prologue"], "story")
    elif c in (10, 20): tick(p, 7*slow); earn(p, S["boss"], "story")
    elif c == 30: tick(p, 12*slow); earn(p, S["chapter"], "story")
    elif c == 31: tick(p, 18*slow); earn(p, S["finale"], "story")
    else:
        k = (c - 1) % 10
        if k == 8:
            tick(p, 30*slow*r.uniform(.6, 1.5)); earn(p, S["guardian"], "story")
            p.temples += 1; p.log.append((p.h, "element")); p.gult[p.elements] = True; p.elements += 1
            if not p.set2: p.set2 = True; p.log.append((p.h, "second set"))
        elif k in (2, 5, 6) and k != 6 or k == 6: tick(p, 9*slow if k != 5 else 8*slow); earn(p, S["boss"] if k in (2, 6) else S["chapter"], "story")
        else: tick(p, 7.3*slow*r.uniform(.8, 1.2)); earn(p, S["chapter"], "story")
    p.chap += 1; note(p, "story chapter", 1)
def guard(p):
    todo = [k for k, v in p.g.items() if not v[1] and (k[1] == 0 or p.g[(k[0], k[1]-1)][1])]
    k = min(todo, key=lambda k: (k[1], p.g[k][0])) if todo else (p.rng.randrange(4), 0)
    tick(p, 5.2 + .5); v = p.g[k]; note(p, "guardian", 1 + (p.rng.random() < .8) + (p.rng.random() < .5), True)
    if p.rng.random() < clear(min(8, p.s), v[0], k[1]):
        if not v[1]: v[1] = True; earn(p, PAY["guardianFirst"][k[1]], "Guardian first clears")
        else: earn(p, PAY["guardianRepeat"], "Guardian repeats")
    v[0] += 1
def live(kind, minutes_day, rng, hours=120):
    p = new(kind, minutes_day, rng); tick(p, 0); p.trace = []; p.all_at = None; p.finish = None; nxt = 0
    earn(p, C["group"] if rng.random() < .3 else 0, "group")
    while p.h < hours:
        x = rng.random()
        if p.story and p.chap == 0: story(p)
        elif p.story and can_story(p) and x < {"story first": .9, "a bit of everything": .5, "Guardian hunter": .35}[kind]:
            story(p)
            if p.chap == 32: p.finish = p.h
        elif kind == "Guardian hunter" and x < .75 or kind == "a bit of everything" and x > .85 or kind == "story first" and x > .97: guard(p)
        else: battle(p)
        spend(p)
        while nxt <= p.h: p.trace.append(p.spent + p.E); nxt += 1
        if p.all_at is None and owned_all(p): p.all_at = p.h; break
    return p
def q(v, a): v = sorted(v); return v[min(len(v)-1, int(a*len(v)))]
if __name__ == "__main__":
    print("## Essence an hour by activity (average player, level 4)")
    t = T["level"]["4"]; mm = match_minutes(t["seconds"], t["rounds"]); avg = (PAY["win"]+PAY["loss"])/2; b = T["brawl"]["4"]
    bp = [min(PAY["brawlMax"], PAY["brawlMinute"]*m + PAY["brawlKo"]*k) for m, k in zip(b["minutes"], b["kos"])]
    lose = match_minutes(2*LOSE_ROUND, 2); pc = match_minutes(t["seconds"], t["rounds"], False)
    print(f"Duel, half won: {mm:.1f} min a match, {60/mm*avg:.0f}")
    print(f"Duel, losing on purpose: {lose:.1f} min, {60/lose*PAY['loss']:.0f}")
    print(f"Versus PC at own level: {pc:.1f} min, {60/pc*avg*PAY['pcSame']:.0f};  losing on purpose {60/match_minutes(2*LOSE_ROUND,2,False)*PAY['loss']*PAY['pcSame']:.0f}")
    for k in ("team2", "team3"): x = T["team"][k]; z = match_minutes(x["seconds"], x["rounds"]); print(f"{k}: {z:.1f} min, {60/z*avg:.0f}")
    print(f"Brawl: {st.mean(bp)/8.5*60:.0f}, {100*sum(v>=PAY['brawlMax'] for v in bp)/len(bp):.0f}% of rounds hit the limit")
    print(f"Guardian repeat clears: {60/5.7*PAY['guardianRepeat']:.0f};  a failed attempt: 0")
    print(f"Duel, half won, VIP + friend + Double Essence: {60/mm*avg*1.32*2:.0f}")
    # Two friends on a challenge pad: one stands still, they swap roles, 5 s countdown and 10 s to walk back onto the pad.
    for name, rounds in (("as fast as possible", 2*FRIEND_ROUND), ("stretched to one minute", 60)):
        z = (M["INTRO"] + rounds + M["BETWEEN_ROUNDS"] + M["OUTRO"] + 15) / 60
        print(f"Two friends trading wins, {name}: {z:.1f} min a battle, {60/z*avg:.0f} each an hour, at most {PAY["sameOpponent"]*avg:.0f} a day with the {PAY["sameOpponent"]}-battle limit")
    kinds = {"story first": .3, "a bit of everything": .35, "battles only": .2, "Guardian hunter": .15}
    print("\n## Hours until every skill, ultimate, element and set is owned")
    seen, done = collections.Counter(), collections.Counter(); allp = []
    for kind, share in kinds.items():
        for md in (30, 90):
            rng = random.Random(hash((len(kind), md)) & 0xffff); ps = [live(kind, md, rng) for _ in range(int(N*share/2))]; allp += ps
            for p in ps: seen.update(p.qseen); done.update(p.qdone)
            fin = [p.all_at or 999 for p in ps]
            two = [next(h for h, w in p.log if w == "element") for p in ps if any(w == "element" for _, w in p.log)]
            four = [[h for h, w in p.log if w == "element"][2] for p in ps if sum(w == "element" for _, w in p.log) >= 3]
            s2 = [next(h for h, w in p.log if w == "second set") for p in ps if p.set2]
            gaps = []
            for p in ps:
                hs = [0] + [h for h, _ in p.log]; gaps.append(max(((b-a), a) for a, b in zip(hs, hs[1:])))
            src = collections.Counter()
            for p in ps: src.update(p.src)
            tot = sum(src.values())
            print(f"{kind:20} {md} min/day: all owned at {q(fin,.1):.0f} / {q(fin,.5):.0f} / {q(fin,.9):.0f} h (fast/middle/slow) = {q(fin,.5)*60/md:.0f} days | 2nd element {q(two,.5):.1f} h, 2nd set {q(s2,.5):.1f} h, 4th element {q(four,.5) if four else 0:.1f} h | story done {q([p.finish or 999 for p in ps],.5):.1f} h | longest wait with nothing new {q([g[0] for g in gaps],.5):.1f} h, starting at {q([g[1] for g in gaps],.5):.0f} h")
            print("     Essence from: " + ", ".join(f"{k} {100*v/tot:.0f}%" for k, v in src.most_common()) + f"; {tot/len(ps):.0f} each, {sum(src.values())/sum(p.h for p in ps):.0f} an hour")
    print("\n## Daily quests finished on the day they were given")
    for n in sorted({k[0] for k in seen}): print(f"{n:22}", "  ".join(f"{w} {100*done[(n,b)]/seen[(n,b)]:3.0f}%" if seen[(n,b)] else f"{w}   -" for b, w in enumerate(("newcomer", "regular", "veteran"))))

    print("\n## Matches needed to finish a skill quest: middle player / unlucky one in ten (newcomer level 2, regular 4, veteran 6)")
    for name, key, need, best in (("land element skills","skillHits",(10,15,25),0),("reactions","reactions",(10,20,30),0),("combo hits","maxCombo",(5,6,8),1),("land ultimates","ultHits",(1,3,5),0),("perfect guards","perfect",(2,5,8),0),("defensive stops","defended",(1,2,3),0)):
        row = []
        for b, l in enumerate(("2","4","6")):
            rng = random.Random(b); v = T["level"][l][key]; out = []
            for _ in range(1000):
                x = k = 0
                while x < need[b] and k < 99:
                    y = rng.choice(v) * (.5 if key == "skillHits" and b else 1); x = max(x, y) if best else x + y; k += 1
                out.append(k)
            row.append(f"{q(out,.5)} / {q(out,.9)}")
        print(f"{name:22}", "   ".join(row))
    v = [T["brawl"][l]["kos"] for l in ("2","4","6")]; print("KOs in one Brawl round  ", "   ".join(f"{100*sum(x>=n for x in a)/len(a):.0f}% reach {n}" for a, n in zip(v, (3,5,8))))
    print("Brawl pay by level: " + "  ".join(f"{l}: {st.mean([min(PAY['brawlMax'], PAY['brawlMinute']*m+PAY['brawlKo']*k) for m,k in zip(T['brawl'][l]['minutes'],T['brawl'][l]['kos'])]):.0f}" for l in T["brawl"]))
