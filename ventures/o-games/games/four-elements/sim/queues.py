"""How often a player meets real people, by how many are online. Queue rules from plan/modes.md: the search widens every
5 s, seats are filled by bots after 20 s. Assumed: 40% of people are in story, Guardian Fights or Versus PC at any time,
the rest choose Duel 35%, 2v2 20%, 3v3 15%, Brawl 30%; matches last as long as in the bot fights."""
import heapq, random
MODES = {"Duel": (2, 2.0), "2v2": (4, 2.3), "3v3": (6, 2.5)}
def run(online, seed=1, minutes=240):
    rng = random.Random(seed); fighters = int(online*.6)
    ev = [(rng.uniform(0, 180), i, "join", None) for i in range(fighters)]; heapq.heapify(ev); k = fighters
    skill = [max(1, min(8, rng.gauss(3.5, 1.5))) for _ in range(fighters)]; two = [rng.random() < .5 for _ in range(fighters)]
    wait = {m: [] for m in MODES}; res = {m: [0, 0, 0, 0, 0] for m in MODES}; inbrawl = 0; brawl = []
    def start(m, group, t):
        nonlocal k
        need, mins = MODES[m]; r = res[m]
        r[0] += len(group); r[1] += len(group)*(len(group)-1); r[2] += len(group)*(need-1); r[3] += len(group) if len(group) == 1 else 0
        r[4] += sum(t - j for j, _ in group)
        for _, i in group: heapq.heappush(ev, (t + mins*60*rng.uniform(.7, 1.3) + 30, k, "join", i)); k += 1
    while ev:
        t, _, kind, i = heapq.heappop(ev)
        if t > minutes*60: break
        if kind == "join":
            i = _ if i is None else i
            x = rng.random()
            if x < .3:
                inbrawl += 1; brawl.append(inbrawl); heapq.heappush(ev, (t + 510, k, "leave", i)); k += 1; continue
            m = "Duel" if x < .65 else "2v2" if x < .85 else "3v3"
            wait[m].append((t, i))
            for d in (5, 10, 15, 20): heapq.heappush(ev, (t + d, k, "look", m)); k += 1
            i = m
        elif kind == "leave": inbrawl -= 1; heapq.heappush(ev, (t + 5, k, "join", i)); k += 1; continue
        m = i; need = MODES[m][0]
        for me in list(wait[m]):
            if me not in wait[m]: continue
            age = t - me[0]; tol = .75 + .5*int(age/5)
            ok = [o for o in wait[m] if o == me or (abs(skill[o[1]]-skill[me[1]]) <= max(tol, .75+.5*int((t-o[0])/5)) and (m == "Duel" or age >= 10 or two[o[1]] == two[me[1]]))]
            ok.sort(key=lambda o: (o != me, o[0]))
            if len(ok) >= need or age >= 19.99:
                g = ok[:need]
                for o in g: wait[m].remove(o)
                start(m, g, t)
    return res, sum(brawl)/max(1, len(brawl))
if __name__ == "__main__":
    print("online  " + "  ".join(f"{m}: real opponents+mates / nobody real / wait" for m in MODES) + "   people in Brawl")
    for n in (10, 30, 100, 300, 1000):
        r, b = run(n)
        print(f"{n:6}  " + "     ".join(f"{100*v[1]/max(v[2],1):4.0f}% / {100*v[3]/max(v[0],1):3.0f}% / {v[4]/max(v[0],1):4.1f}s" for v in r.values()), f"      {b:.0f} for {max(1,round(b/12))} server(s) of 12")
