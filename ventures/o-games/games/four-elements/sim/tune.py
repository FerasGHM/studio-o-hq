"""Moves every skill toward a 50% win rate by changing only its cooldown and damage.  python3 tune.py <rounds>"""
import json, math, subprocess, sys, os, re, collections
os.chdir(os.path.dirname(os.path.abspath(__file__)))
D = {  # cooldown, damage today
 "EmberRush":(6,10),"FlareBurst":(8,11),"Backdraft":(10,8),"CinderKick":(7,9.5),"CometDrive":(12,13),"TideWhip":(5,7),"Geyser":(9,9),"TideShell":(10,0),
 "Slipstream":(8,5),"Undertow":(10,13),"StoneShot":(5,9),"Pillar":(8,9),"Bulwark":(10,5),"Quake":(12,14),"FaultLine":(9,10),"GustPalm":(5,6),"Skystep":(6,5),
 "Deflect":(10,0),"Crescent":(6,7),"Downburst":(9,11)}
FIXED = ("ENERGY_REGEN=3 PERFECT_STAGGER=0.8 EmberRush.startup=0.35 CometDrive.startup=0.38 Quake.startup=0.4 Undertow.startup=0.35 Downburst.startup=0.35 FlareBurst.startup=0.35 Geyser.startup=0.35 "
 "EarthStrike1.damage=5 EarthStrike2.damage=5 EarthStrike3.damage=5 EarthStrike4.damage=8 WaterStrike1.damage=3.6 WaterStrike2.damage=3.6 WaterStrike3.damage=3.6 WaterStrike4.damage=5.8").split()
def rules(N): return FIXED + [f"{k}.cooldown={round(c*2)/2:g}" for k,(c,_) in N.items()] + [f"{k}.damage={round(d*2)/2:g}" for k,(_,d) in N.items() if d]
if __name__ == "__main__":
    N = {k: list(v) for k, v in D.items()}
    if os.path.exists("out/start.json"): N = json.load(open("out/start.json"))
    for it in range(int(sys.argv[1])):
        o = subprocess.run(["python3", "tour.py", *rules(N)], env={**os.environ, "N1": "9120", "N2": "2400"}, capture_output=True, text=True).stdout
        W = {k: int(v)/100 for k, v in re.findall(r"(\w+) (\d+)", o.splitlines()[0])}
        print(it, o, "\n   " + " ".join(rules(N)), flush=True)
        for k, (c, d) in N.items():
            x = W[k] - sum(W.values())/len(W)
            N[k][0] = min(16, max(5 if D[k][1] else 4, c*math.exp(4*x)))
            if d: N[k][1] = min(D[k][1]*(1.8 if k in ("Backdraft","Bulwark") else 1.4), max(D[k][1]*.6, d*math.exp(-2.2*x)))
