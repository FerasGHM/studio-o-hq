"""Store images and pins from real rendered pages.  python3 images.py  (expects /tmp/plm-NN.png from preview.py at scale 2)"""
import os, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
F = os.path.join(HERE, "..", "src", "fonts")
OUT = os.path.join(HERE, "out"); os.makedirs(OUT, exist_ok=True)
CSS = f"""@font-face{{font-family:Fraunces;src:url(file://{F}/Fraunces.ttf)}}@font-face{{font-family:Inter;src:url(file://{F}/Inter.ttf)}}
*{{margin:0;box-sizing:border-box}}body{{background:#F3EDE4;font-family:Inter;color:#2E2B28;overflow:hidden}}
.pg{{background:#fff;box-shadow:0 18px 40px rgba(46,43,40,.22);border-radius:4px;display:block}}
h1{{font-family:Fraunces;font-weight:600;letter-spacing:-.01em;line-height:1.02}}.e{{font-size:20px;letter-spacing:.2em;text-transform:uppercase;font-weight:700;color:#7E9C8C}}"""
def img(n): return f"file:///tmp/plm-{n:02d}.png"
def shot(name, w, h, body):
    p = os.path.join(OUT, name + ".html"); open(p, "w").write(f"<!DOCTYPE html><html><head><meta charset=utf-8><style>{CSS}</style></head><body style='width:{w}px;height:{h}px'>{body}</body></html>")
    subprocess.run(["node", os.path.join(HERE, "shot.js"), p, os.path.join(OUT, name + ".png"), str(w), str(h)], check=True)
# store cover 1280x720
shot("01-store-cover", 1280, 720, f"""<div style="display:flex;height:100%;align-items:center;padding:0 60px;gap:40px">
<div style="flex:1"><div class=e>Printable planner · {36} pages</div><h1 style="font-size:84px;margin:18px 0">Fresh Start 2027</h1>
<div style="font-size:24px;line-height:1.45;color:#5b554e">Goals, a dated 2027 calendar, habit trackers, budget and savings challenges.<br>US Letter (Sunday start) and A4 (Monday start).</div></div>
<div style="position:relative;width:520px;height:640px"><img class=pg src="{img(10)}" style="position:absolute;width:380px;left:0;top:70px;transform:rotate(-5deg)">
<img class=pg src="{img(1)}" style="position:absolute;width:400px;right:0;top:20px;transform:rotate(3deg)"></div></div>""")
pins = [("02-pin-66-days", 23, "One study found a habit took 66 days on average, not 21.", "The 66-day habit builder"),
        ("03-pin-envelopes", 27, "Save $5,050 one envelope at a time.", "100-envelope savings tracker"),
        ("04-pin-calendar", 4, "2027 at a glance, Sunday or Monday start.", "Dated calendars, checked day by day"),
        ("05-pin-budget", 25, "Plan the money on the 1st, check it weekly.", "Monthly budget, bills and no-spend month")]
for name, n, head, sub in pins:
    shot(name, 1000, 1500, f"""<div style="padding:70px 70px 0"><div class=e>Fresh Start 2027 planner</div>
<h1 style="font-size:64px;margin:20px 0 14px">{head}</h1><div style="font-size:28px;color:#5b554e">{sub}</div></div>
<img class=pg src="{img(n)}" style="width:760px;margin:50px auto 0"><div style="position:absolute;bottom:0;left:0;right:0;height:90px;background:#2E2B28;color:#FBF8F3;display:flex;align-items:center;justify-content:center;font-size:26px;letter-spacing:.04em">36-page printable · free sample available</div>""")
print("done")
