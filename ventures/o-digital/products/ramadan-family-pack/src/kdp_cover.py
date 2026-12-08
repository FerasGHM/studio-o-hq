"""Full-wrap paperback cover for KDP (8.5x11 in trim, 0.125 in bleed, white paper, black-ink interior).

Spine width = pages x 0.002252 in (KDP, white paper, black ink). KDP allows spine text only above 79 pages.
KDP prints the barcode 2 x 1.2 in at the back cover's bottom right; that area is kept clear and white.
"""
import base64, io, os, subprocess
from core import *
import pages1

IN = 25.4
BLEED = 0.125 * IN
TRIM_W, TRIM_H = 8.5 * IN, 11 * IN


def thumbs(pdf, idx, scale=1.2):
    import pypdfium2 as pdfium
    doc = pdfium.PdfDocument(pdf)
    out = []
    for i in idx:
        im = doc[i].render(scale=scale).to_pil()
        b = io.BytesIO()
        im.save(b, "PNG")
        out.append("data:image/png;base64," + base64.b64encode(b.getvalue()).decode())
    return out


def find_pages(pdf, wanted):
    """Page index of the first page whose text contains each wanted string."""
    import pypdfium2 as pdfium
    doc = pdfium.PdfDocument(pdf)
    texts = [doc[i].get_textpage().get_text_range() for i in range(len(doc))]
    return [next(i for i, t in enumerate(texts) if w in t) for w in wanted]


def build(n_pages):
    spine = n_pages * 0.002252 * IN
    W = 2 * BLEED + 2 * TRIM_W + spine
    H = 2 * BLEED + TRIM_H
    dist = os.path.join(HERE, "..", "dist")
    interior = os.path.join(dist, "kdp-interior.pdf")
    idx = find_pages(interior, ["Colour one lantern every evening", "Tick each box", "Use as many colours", "Find the 14 words"])
    th = thumbs(interior, idx)

    front_page = pages1.cover(False, 0).replace("Ages 3–12 · 0 printable pages", "Ages 3–12 · Activity book") \
                                       .replace("للأعمار من 3 إلى 12 · 0 صفحة للطباعة", "للأعمار من 3 إلى 12 · كتاب أنشطة")
    front_page = front_page.replace("A bilingual family activity pack", "A bilingual family activity book").replace("باقة أنشطة عائلية", "كتاب أنشطة عائلية")
    assert "printable" not in front_page and "pack" not in front_page
    sky = pattern_svg("star8sq", 420, 600, 46, stroke=GOLD, sw=1.0, opacity=0.16)
    imgs = "".join(f'<div style="background:#fff;border-radius:2mm;padding:1.2mm;box-shadow:0 1mm 3mm rgba(0,0,0,.35);transform:rotate({r}deg)">'
                   f'<img src="{s}" style="width:100%;display:block;border-radius:1mm"></div>'
                   for s, r in zip(th, (-3, 2, -2, 3)))
    items_en = ["A 30-lantern countdown to Eid", "Daily trackers for ages 3–6 and 7–12", "30 good-deed cards to cut out",
                "Verses and duas, each with its reference", "8 colouring pages and 8 puzzles, with answers",
                "Eid cards, envelope, certificate and bunting"]
    items_ar = ["تقويم من 30 فانوسًا حتى العيد", "جداول يومية لعمر 3–6 و7–12", "30 بطاقة للأعمال الطيبة",
                "آيات وأدعية مع مصادرها", "8 صفحات تلوين و8 ألغاز مع الحلول", "بطاقات وظرف وشهادة وزينة للعيد"]
    li = lambda xs, cls: "".join(f'<li class="{cls}" style="margin-bottom:1.6mm">{x}</li>' for x in xs)
    back = f"""
<div style="position:absolute;left:0;top:0;width:{BLEED + TRIM_W}mm;height:{H}mm;background:{NIGHT};overflow:hidden">
  <div style="position:absolute;inset:0;opacity:.6">{sky}</div>
  <div style="position:absolute;left:{BLEED + 14}mm;top:{BLEED + 14}mm;right:14mm;bottom:{BLEED + 14}mm;color:{CREAM};display:flex;flex-direction:column">
    <div style="display:flex;justify-content:space-between;align-items:baseline">
      <div class="en" style="font-size:20pt;font-weight:900">A month to remember</div>
      <div class="ar" style="font-size:24pt;font-weight:800;color:{GOLD}">شهرٌ لا يُنسى</div>
    </div>
    <div style="display:flex;gap:8mm;margin-top:4mm;font-size:10.5pt;line-height:1.4">
      <div class="en" style="flex:1">Everything a family needs to make Ramadan special at home, in English and Arabic side by side. Little ones collect stars, older children keep a tracker and a journal, and the whole family counts down 30 lanterns to Eid.</div>
      <div class="ar" style="flex:1;text-align:right;font-size:12pt;line-height:1.55">كل ما تحتاجه العائلة لتجعل رمضان مميزًا في البيت، بالعربية والإنجليزية جنبًا إلى جنب: نجوم للصغار، وجدول ودفتر خواطر للأكبر سنًّا، وثلاثون فانوسًا تعدّها العائلة حتى العيد.</div>
    </div>
    <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:5mm;margin:7mm 2mm 6mm">{imgs}</div>
    <div style="display:flex;gap:8mm;font-size:10pt">
      <ul class="en" style="flex:1;padding-left:4.5mm">{li(items_en, "en")}</ul>
      <ul class="ar" style="flex:1;padding-right:4.5mm;font-size:11.5pt">{li(items_ar, "ar")}</ul>
    </div>
    <div style="margin-top:auto;display:flex;justify-content:space-between;align-items:flex-end">
      <div class="en" style="font-size:9pt;line-height:1.45;max-width:105mm;opacity:.9">Black-and-white interior, 8.5 × 11 in. Pages you cut out or colour have a blank back. Verses from Quran.com and hadith from named collections, each with its reference.</div>
      <div style="width:{2 * IN + 6}mm;height:{1.2 * IN + 6}mm;background:#fff;border-radius:1.5mm"></div>
    </div>
  </div>
</div>"""
    spine_div = f'<div style="position:absolute;left:{BLEED + TRIM_W}mm;top:0;width:{spine}mm;height:{H}mm;background:{NIGHT}"></div>'
    front = (f'<div style="position:absolute;left:{BLEED + TRIM_W + spine}mm;top:0;width:{TRIM_W + BLEED}mm;height:{H}mm;background:{NIGHT};overflow:hidden">'
             f'<div style="position:absolute;inset:0;opacity:1">{sky}</div>'
             f'<div style="position:absolute;left:0;top:{BLEED}mm">{front_page}</div></div>')
    html = (f'<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css("Letter", False)}'
            f'@page {{ size: {W}mm {H}mm; margin: 0; }} html,body{{background:{NIGHT}}}'
            f'.page{{margin:0!important;box-shadow:none!important}}</style></head>'
            f'<body><div style="position:relative;width:{W}mm;height:{H}mm;overflow:hidden">{back}{spine_div}{front}</div></body></html>')
    hp = os.path.join(dist, "kdp-cover.html")
    open(hp, "w").write(html)
    subprocess.run(["node", os.path.join(HERE, "render.js"), hp, os.path.join(dist, "kdp-cover.pdf")], check=True)
    print(f"cover {W / IN:.3f} x {H / IN:.3f} in, spine {spine / IN:.4f} in")
