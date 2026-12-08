"""Page framework: CSS, page shell, header/footer."""
import os
from art import *

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "fonts")

SIZES = {"A4": (210, 297), "Letter": (215.9, 279.4)}

BRAND_AR = "رمضاننا"
BRAND_EN = "Our Ramadan"


def css(size, ink):
    w, h = SIZES[size]
    night = "#FFFFFF" if ink else NIGHT
    hdr_txt = INK if ink else CREAM
    page_bg = "#FFFFFF" if ink else CREAM
    return f"""
@font-face {{ font-family: 'Baloo'; src: url('file://{FONTS}/BalooBhaijaan2wght.ttf'); font-weight: 400 800; }}
@font-face {{ font-family: 'Amiri'; src: url('file://{FONTS}/Amiri-Regular.ttf'); font-weight: 400; }}
@font-face {{ font-family: 'Amiri'; src: url('file://{FONTS}/Amiri-Bold.ttf'); font-weight: 700; }}
@font-face {{ font-family: 'Nunito'; src: url('file://{FONTS}/Nunitowght.ttf'); font-weight: 200 1000; }}
@page {{ size: {size}; margin: 0; }}
* {{ box-sizing: border-box; margin: 0; padding: 0; }}
html, body {{ background: #888; }}
body {{ font-family: 'Nunito', sans-serif; color: {INK}; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
.ar {{ font-family: 'Baloo', sans-serif; direction: rtl; unicode-bidi: isolate; }}
.en {{ font-family: 'Nunito', sans-serif; direction: ltr; }}
.q {{ font-family: 'Amiri', serif; direction: rtl; }}
.page {{ width: {w}mm; height: {h}mm; position: relative; overflow: hidden; background: {page_bg};
         page-break-after: always; break-after: page; display: flex; flex-direction: column;
         padding: 11mm 12mm 9mm 12mm; }}
.page:last-child {{ page-break-after: auto; }}
@media screen {{ .page {{ margin: 6mm auto; box-shadow: 0 2px 8px rgba(0,0,0,.3); }} }}
.ph {{ position: relative; height: 27mm; border-radius: 5mm; overflow: hidden; background: {night};
       display: flex; align-items: center; justify-content: space-between; padding: 0 7mm; flex: none;
       {'border: 0.5mm solid ' + INK + ';' if ink else ''} }}
.ph .pat {{ position: absolute; inset: 0; opacity: {0.5 if ink else 1}; -webkit-mask-image: linear-gradient(90deg, transparent 0%, transparent 22%, #000 40%, #000 60%, transparent 78%, transparent 100%); mask-image: linear-gradient(90deg, transparent 0%, transparent 22%, #000 40%, #000 60%, transparent 78%, transparent 100%); }}
.ph .t-en, .ph .t-ar {{ position: relative; color: {hdr_txt}; z-index: 1; padding: 1.2mm 4mm; border-radius: 3mm;
       background: transparent; }}
.ph .t-en {{ font-family: 'Nunito'; font-weight: 900; font-size: 17pt; line-height: 1.05; }}
.ph .t-en small {{ display: block; font-weight: 700; font-size: 9pt; color: {INK if ink else GOLD}; letter-spacing: .02em; }}
.ph .t-ar {{ font-family: 'Baloo'; font-weight: 800; font-size: 21pt; line-height: 1.15; direction: rtl; text-align: right; }}
.ph .t-ar small {{ display: block; font-weight: 600; font-size: 10.5pt; color: {INK if ink else GOLD}; }}
.pb {{ flex: 1; display: flex; flex-direction: column; padding-top: 5mm; min-height: 0; }}
.pf {{ flex: none; display: flex; justify-content: space-between; align-items: center; font-size: 7.5pt; color: #7a7894;
       padding-top: 2.5mm; }}
.pf .ar {{ font-size: 9pt; }}
.pf .mid {{ display: flex; align-items: center; gap: 2mm; }}
.instr {{ display: flex; justify-content: space-between; gap: 6mm; margin-bottom: 4mm; align-items: flex-start; }}
.instr .en {{ font-size: 10.5pt; font-weight: 600; flex: 1; line-height: 1.3; }}
.instr .ar {{ font-size: 12.5pt; font-weight: 500; flex: 1; text-align: right; line-height: 1.45; }}
.name {{ display: flex; justify-content: space-between; gap: 8mm; margin-bottom: 4mm; font-size: 10pt; }}
.name > div {{ flex: 1; border-bottom: 0.35mm solid {INK}; padding-bottom: 1mm; display: flex; justify-content: space-between; }}
.cut {{ border: 0.35mm dashed #9a98b0; }}
.grow {{ flex: 1; min-height: 0; }}
.svgfill {{ flex: 1; min-height: 0; display: flex; align-items: center; justify-content: center; }}
.svgfill svg {{ width: 100%; height: 100%; }}
.bi {{ display: flex; justify-content: space-between; align-items: baseline; gap: 2mm; }}
.chip {{ display: inline-block; padding: .6mm 2.5mm; border-radius: 10mm; font-weight: 800; font-size: 8pt; }}
"""


def header_pattern(ink):
    return pattern_svg("star8sq", 400, 60, 30, stroke=(INK if ink else GOLD), sw=1.1, opacity=(0.18 if ink else 0.5))


def page(title_en, title_ar, body, sub_en="", sub_ar="", ink=False, footer_note="", cls="", bare=False, style=""):
    if bare:
        return f'<section class="page {cls}" style="{style}">{body}</section>'
    sub_en_html = f"<small>{sub_en}</small>" if sub_en else ""
    sub_ar_html = f"<small>{sub_ar}</small>" if sub_ar else ""
    return f"""
<section class="page {cls}" style="{style}">
  <header class="ph"><div class="pat">{header_pattern(ink)}</div>
    <div class="t-en">{title_en}{sub_en_html}</div>
    <div class="t-ar">{title_ar}{sub_ar_html}</div>
  </header>
  <div class="pb">{body}</div>
  <footer class="pf"><span class="en">{BRAND_EN} · Family Activity Pack</span>
    <span class="mid" style="font-family:Nunito;font-weight:900;font-size:9pt;color:#5d5a7a">%%PN%%</span>
    <span class="ar">{BRAND_AR} · باقة الأنشطة العائلية</span></footer>
</section>"""


def instr(en, ar):
    return f'<div class="instr"><div class="en">{en}</div><div class="ar">{ar}</div></div>'


def name_line(ink=False):
    return ('<div class="name"><div><span class="en">Name:</span></div>'
            '<div><span></span><span class="ar">الاسم:</span></div></div>')


def document(pages_html, size, ink):
    return f"""<!DOCTYPE html><html lang="ar"><head><meta charset="utf-8"><title>{BRAND_EN} / {BRAND_AR}</title>
<style>{css(size, ink)}</style></head><body>{''.join(pages_html)}</body></html>"""
