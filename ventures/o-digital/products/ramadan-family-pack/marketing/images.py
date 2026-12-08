"""Store and Pinterest images, built from real page renders (python3 images.py PAGES_DIR OUT_DIR)."""
import os, sys, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "src"))
from art import *
from core import FONTS

PG, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)

def pg(n):
    return f"file://{PG}/p-{n:02d}.png"

HEAD = f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
@font-face {{ font-family: 'Baloo'; src: url('file://{FONTS}/BalooBhaijaan2wght.ttf'); font-weight: 400 800; }}
@font-face {{ font-family: 'Nunito'; src: url('file://{FONTS}/Nunitowght.ttf'); font-weight: 200 1000; }}
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ width:var(--w); height:var(--h); overflow:hidden; background:{NIGHT}; position:relative; font-family:Nunito; color:{CREAM}; }}
.bg {{ position:absolute; inset:0; opacity:.9 }}
.pg {{ position:absolute; box-shadow: 0 18px 40px rgba(0,0,0,.45); border-radius:6px; }}
.ar {{ font-family:Baloo; direction:rtl; }}
.gold {{ color:{GOLD}; }}
</style></head><body style="--w:{{W}}px;--h:{{H}}px">
<div class="bg">{pattern_svg("star8sq", 800, 800, 60, stroke=GOLD, sw=1, opacity=.13)}</div>"""

def build(name, W, H, body):
    html = HEAD.replace("{W}", str(W)).replace("{H}", str(H)) + body + "</body></html>"
    hp = os.path.join(OUT, name + ".html")
    open(hp, "w").write(html)
    subprocess.run(["node", os.path.join(HERE, "shot.js"), hp, os.path.join(OUT, name + ".png"), str(W), str(H)], check=True)
    os.remove(hp)

def page_img(n, x, y, w, rot=0, z=1):
    return f'<img class="pg" src="{pg(n)}" style="left:{x}px;top:{y}px;width:{w}px;transform:rotate({rot}deg);z-index:{z}">'

def bullets(items, size=22):
    return "".join(f'<div style="display:flex;gap:12px;align-items:center;margin:9px 0;font-size:{size}px;font-weight:800"><span style="width:10px;height:10px;background:{GOLD};transform:rotate(45deg);flex:none"></span>{t}</div>' for t in items)

# 1. Gumroad cover 1280x720
build("01-store-cover", 1280, 720, f"""
<div style="position:absolute;left:70px;top:70px;width:520px">
  <div class="ar gold" style="font-size:92px;font-weight:800;line-height:1.1">رمضاننا</div>
  <div style="font-size:52px;font-weight:900;margin-top:-6px">Our Ramadan</div>
  <div style="font-size:24px;font-weight:700;margin:14px 0 22px;opacity:.9">Bilingual family activity pack · باقة أنشطة عائلية</div>
  {bullets(["Every page in Arabic and English", "50 printable pages · ages 3–12", "Trackers, 30 good-deed cards, duas, puzzles, Eid crafts", "A4 + US Letter · ink-saver version"])}
</div>
{page_img(46, 1000, 150, 250, 9, 1)}{page_img(10, 860, 110, 260, 4, 2)}{page_img(8, 760, 90, 260, -3, 3)}{page_img(1, 640, 60, 290, -8, 4)}
""")

# 2. Thumbnail 600x600
build("02-thumbnail", 600, 600, f"""{page_img(1, 165, 40, 270, 0, 2)}
<div style="position:absolute;left:0;right:0;bottom:22px;text-align:center;font-size:24px;font-weight:900;z-index:3">Arabic + English · 50 pages</div>""")

# 3. Bilingual close-up
build("03-bilingual", 1280, 720, f"""
<div style="position:absolute;left:0;right:0;top:36px;text-align:center;z-index:3">
  <div style="font-size:44px;font-weight:900">Every page in <span class="gold">Arabic and English</span></div>
  <div class="ar" style="font-size:36px;font-weight:800;margin-top:2px">كل صفحة بالعربية والإنجليزية</div></div>
{page_img(17, 110, 190, 330, -4, 2)}{page_img(10, 475, 170, 330, 0, 3)}{page_img(6, 840, 190, 330, 4, 2)}
""")

# 4. What's inside grid
pages = [4, 6, 8, 10, 16, 19, 26, 27, 31, 34, 39, 41, 44, 46]
cells = "".join(f'<img src="{pg(n)}" style="width:100%;border-radius:4px;box-shadow:0 8px 18px rgba(0,0,0,.4)">' for n in pages)
build("04-whats-inside", 1280, 720, f"""
<div style="position:absolute;left:0;right:0;top:26px;text-align:center;font-size:38px;font-weight:900;z-index:3">What's inside <span class="ar gold" style="font-size:34px">· ماذا في الباقة</span></div>
<div style="position:absolute;left:60px;right:60px;top:100px;display:grid;grid-template-columns:repeat(7,1fr);gap:22px 20px;z-index:2">{cells}</div>
""")

# 5. Free sample promo 1280x720
build("05-free-sample", 1280, 720, f"""
<div style="position:absolute;left:70px;top:120px;width:560px">
  <div style="font-size:30px;font-weight:900" class="gold">FREE SAMPLE · عيّنة مجانية</div>
  <div style="font-size:56px;font-weight:900;line-height:1.1;margin-top:10px">Try 7 pages before Ramadan</div>
  <div class="ar" style="font-size:40px;font-weight:800;margin-top:10px">جرّبوا 7 صفحات قبل رمضان</div>
  <div style="font-size:22px;font-weight:700;margin-top:24px;opacity:.9">Countdown, star tracker, good-deed cards, verse cards, a colouring page and an Arabic word search.</div>
</div>
{page_img(40, 960, 150, 250, 8, 1)}{page_img(4, 820, 110, 260, 2, 2)}{page_img(10, 700, 80, 270, -5, 3)}
""")

# Pinterest pins 1000x1500
def pin(name, title_en, title_ar, pages_html, sub=""):
    build(name, 1000, 1500, f"""
<div style="position:absolute;left:60px;right:60px;top:70px;text-align:center;z-index:3">
  <div class="ar gold" style="font-size:72px;font-weight:800;line-height:1.2">{title_ar}</div>
  <div style="font-size:60px;font-weight:900;line-height:1.1">{title_en}</div>
  <div style="font-size:30px;font-weight:700;margin-top:18px;opacity:.9">{sub}</div></div>
{pages_html}
<div style="position:absolute;left:0;right:0;bottom:40px;text-align:center;font-size:30px;background:{NIGHT};padding:14px 0;font-weight:900;z-index:5">رمضاننا · Our Ramadan <span class="gold">· 50-page pack · free sample</span></div>""")

pin("pin-01-countdown", "30 lanterns to Eid", "ثلاثون فانوسًا حتى العيد",
    page_img(4, 150, 330, 700, -2, 2), "A Ramadan countdown kids colour every evening")
pin("pin-02-good-deeds", "30 good-deed cards", "ثلاثون عملًا طيبًا",
    page_img(10, 40, 360, 560, -6, 2) + page_img(14, 400, 420, 560, 5, 3), "Pick one each morning · Arabic and English")
pin("pin-03-tracker", "Kids' Ramadan tracker", "متابعتي الرمضانية",
    page_img(6, 40, 360, 560, -5, 2) + page_img(8, 400, 420, 560, 5, 3), "Two age groups: 3–6 and 7–12")
pin("pin-04-colouring", "Islamic pattern colouring", "لوّن الزخرفة",
    page_img(31, 40, 360, 560, -5, 2) + page_img(27, 400, 420, 560, 5, 3), "Printable Ramadan colouring pages")
pin("pin-05-puzzles", "Arabic word search", "ابحث عن الكلمات",
    page_img(40, 150, 330, 700, 2, 2), "Ramadan puzzles for ages 7–12, answers included")
print("ok")
