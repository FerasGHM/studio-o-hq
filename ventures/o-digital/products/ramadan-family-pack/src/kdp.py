"""Amazon KDP paperback edition: 8.5x11 in, black-ink interior, no bleed, plus a full-wrap colour cover.

python3 kdp.py  ->  ../dist/kdp-interior.pdf, ../dist/kdp-cover.pdf

Differences from the printable PDF:
- every colour becomes the grey of the same lightness (vector, not rasterised);
- text that talks about printing files, or about red/gold, is rewritten for a printed book;
- pages meant to be cut out or coloured get a blank back, so cutting never destroys another activity;
- a copyright page follows the title page; margins are mirrored with a wider gutter.
"""
import os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core import *
import build, pages1

DIST = os.path.join(HERE, "..", "dist")

# Sections whose pages are cut out, hung up or coloured with markers: give each page a blank back.
BLANK_BACK = {"30 lanterns to Eid (countdown)", "30 good-deed cards", "Verses and duas cards", "Colouring pages",
              "Ramadan Star certificate", "Eid cards", "Eidiya envelope", "Eid bunting (English and Arabic)"}

TEXT = [  # (pdf wording, book wording) -- every pair must match at least once
    ("Print the countdown and trackers before Ramadan starts, and hang them where everyone can see them.",
     "Before Ramadan starts, cut out the countdown and hang it where everyone can see it. Photocopy the trackers if you have more than one child."),
    ("اطبعوا تقويم العدّ وجداول المتابعة قبل بداية رمضان، وعلّقوها حيث يراها الجميع.",
     "قبل بداية رمضان، قصّوا تقويم العدّ وعلّقوه حيث يراه الجميع، وصوّروا جداول المتابعة إن كان لديكم أكثر من طفل."),
    ("Print at <b>Actual size</b> or <b>Fit to page</b>; both A4 and US Letter files are included.",
     "Pages you cut out or colour have a <b>blank back</b>, so you never lose another activity."),
    ("Use thicker paper (160–200 gsm) for cards, bunting and envelopes.",
     "Glue cards and bunting onto thin card if you want them to last."),
    ("The <b>ink-saver</b> file has the same pages with white backgrounds.",
     "Crayons and coloured pencils work best; thick markers may show through."),
    ("اطبعوا بخيار <b>الحجم الفعلي</b> أو <b>ملاءمة الصفحة</b>، وستجدون ملفَّين بمقاسَي A4 وLetter.",
     "الصفحات التي تُقصّ أو تُلوَّن <b>ظهرها فارغ</b>، فلا يضيع أي نشاط آخر."),
    ("استخدموا ورقًا سميكًا (160–200 غرام) للبطاقات والزينة والأظرف.",
     "ألصقوا البطاقات والزينة على ورق مقوّى إن أردتم أن تدوم."),
    ("ملف <b>توفير الحبر</b> فيه الصفحات نفسها بخلفيات بيضاء.",
     "الألوان الخشبية والشمعية هي الأفضل، فالأقلام العريضة قد تنفذ إلى الصفحة الخلفية."),
    ('"Printing tips"', '"Good to know"'),
    ('"نصائح للطباعة"', '"معلومات مفيدة"'),
    ("طريقة استخدام الباقة", "طريقة استخدام الكتاب"),
    ("صمّمنا هذه الباقة", "صمّمنا هذا الكتاب"),
    ("The gold stars are the odd nights.", "The shaded stars are the odd nights."),
    ("النجوم الذهبية هي الليالي الوتر", "النجوم المظلّلة هي الليالي الوتر"),
    ("along the red line", "along the solid line"),
    ("على الخط الأحمر", "على الخط المتصل"),
    ("عند الخط الأحمر", "عند الخط المتصل"),
    ("على الخطوط الحمراء", "على الخطوط المتصلة"),
    ("How to use this pack", "How to use this book"),
    ("This pack helps your family", "This book helps your family"),
    ("the gold circle", "the shaded circle"),
    ("الدائرة الذهبية", "الدائرة المظلّلة"),
    ("A bilingual family activity pack", "A bilingual family activity book"),
    ("باقة أنشطة عائلية بالعربية والإنجليزية", "كتاب أنشطة عائلية بالعربية والإنجليزية"),
    ("محتويات الباقة", "محتويات الكتاب"),
    ("For the whole family · print one per week", "For the whole family · photocopy one per week"),
    ("لكل العائلة · اطبعوا نسخة لكل أسبوع", "لكل العائلة · صوّروا نسخة لكل أسبوع"),
    ("Cut, fold and glue · use thick paper", "Cut, fold and glue"),
    ("قصّ واطوِ وألصق · ورق سميك", "قصّ واطوِ وألصق"),
    (" Print as many as you need.", " Trace it onto paper to make more."),
    (" اطبع ما تحتاجه من نسخ.", " يمكنك نسخه على ورقة لصنع المزيد."),
]
SRC_FILES = ["pages1.py", "pages2.py", "pages3.py"]


def check_text_pairs():
    src = "".join(open(os.path.join(HERE, f)).read() for f in SRC_FILES)
    missing = [a for a, _ in TEXT if a.strip('"') not in src]
    assert not missing, f"book wording no longer matches source: {missing}"


def to_grey(html):
    def g(m):
        h = m.group(1)
        if len(h) == 3:
            h = "".join(c * 2 for c in h)
        r, gg, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
        y = round(0.2126 * r + 0.7152 * gg + 0.0722 * b)
        return "#%02x%02x%02x" % (y, y, y)
    return re.sub(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b", g, html)


def blank_back(pn):
    body = (f'<div style="height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:3mm;color:#8a8a8a">'
            f'<div class="en" style="font-size:9.5pt;font-weight:700">This page is blank on purpose, so you can cut out or colour the other side.</div>'
            f'<div class="ar" style="font-size:11pt;font-weight:600">هذه الصفحة فارغة عمدًا لتتمكّن من قصّ الوجه الآخر أو تلوينه.</div></div>'
            f'<div style="position:absolute;bottom:9mm;left:0;right:0;text-align:center;font-family:Nunito;font-weight:900;font-size:9pt;color:#5d5a7a">{pn}</div>')
    return page("", "", body, bare=True)


def copyright_page():
    body = f"""<div style="height:100%;display:flex;flex-direction:column;justify-content:flex-end;padding:0 6mm 14mm;gap:3.5mm;font-size:8.5pt;line-height:1.45">
<div class="en" style="font-size:12pt;font-weight:900">{BRAND_EN} · {'<span class="ar">' + BRAND_AR + '</span>'}</div>
<div class="en">A bilingual Ramadan activity book for families with children aged 3–12.</div>
<div class="en">Copyright © 2026 O Digital. All rights reserved. You may photocopy pages for use in your own home or class. No part of this book may be sold or shared online.</div>
<div class="en"><b>About the religious texts.</b> Verses are copied from the Uthmani text at Quran.com. Hadith are quoted from named collections (Sunan Abu Dawud, Sunan Ibn Majah, Sahih al-Bukhari), and each one is printed with its reference. English lines give the meaning in simple words and are not a translation of the Quran.</div>
<div class="en"><b>Safety.</b> Children should use child-safe scissors, with an adult nearby.</div>
<div class="ar" style="text-align:right;font-size:10pt">جميع الحقوق محفوظة © 2026. يُسمح بتصوير الصفحات للاستخدام في البيت أو الصف فقط.</div>
</div>"""
    return page("", "", body, bare=True)


def interior():
    check_text_pairs()
    ink = True
    secs = []
    for en, ar, fn in build.SECTIONS:
        pgs = fn(ink)
        if en in BLANK_BACK:
            pgs = [x for p in pgs for x in (p, None)]  # None = blank back, numbered later
        secs.append((en, ar, pgs))
    toc, n = [], 4  # 1 title, 2 copyright, 3 contents
    for en, ar, pgs in secs:
        toc.append((n, en, ar))
        n += len(pgs)
    total = n - 1
    pages = [pages1.cover(ink, total), copyright_page(), pages1.contents(ink, toc)] + [p for _, _, pgs in secs for p in pgs]
    if len(pages) % 2:
        pages.append(None)
    out = []
    for i, p in enumerate(pages):
        out.append(blank_back(i + 1) if p is None else p.replace("%%PN%%", str(i + 1)))
    html = document(out, "Letter", ink)
    # title page wording, then book wording everywhere
    html = html.replace(f"{total} printable pages", "activity book").replace(f"{total} صفحة للطباعة", "كتاب أنشطة")
    html = html.replace("Family Activity Pack", "Family Activity Book").replace("باقة الأنشطة العائلية", "كتاب الأنشطة العائلية")
    for a, b in TEXT:
        html = html.replace(a.strip('"'), b.strip('"'))
    # mirrored margins: 15 mm gutter, 11 mm outside (KDP minimum for 24-150 pages is 0.375 in = 9.5 mm inside, 6.4 mm outside)
    html = html.replace("</style>", ".page:nth-child(odd){padding-left:15mm!important;padding-right:11mm!important}"
                                    ".page:nth-child(even){padding-left:11mm!important;padding-right:15mm!important}"
                                    ".page[style*='padding:0']{padding:0!important}"
                                    # no-bleed book: keep a clean 0.25 in white edge so nothing runs to the trim
                                    ".page::after{content:'';position:absolute;inset:0;border:6.35mm solid #fff;pointer-events:none;z-index:99}</style>")
    return to_grey(html), len(pages)


def main():
    os.makedirs(DIST, exist_ok=True)
    html, n = interior()
    hp = os.path.join(DIST, "kdp-interior.html")
    open(hp, "w").write(html)
    subprocess.run(["node", os.path.join(HERE, "render.js"), hp, os.path.join(DIST, "kdp-interior.pdf")], check=True)
    print("interior", n, "pages")
    import kdp_cover
    kdp_cover.build(n)


if __name__ == "__main__":
    main()
