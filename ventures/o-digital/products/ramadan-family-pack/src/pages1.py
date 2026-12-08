"""Cover, parents' pages, countdown, moon diary, trackers."""
from core import *


def lab(ar, en, ar_size=11, en_size=8, gap=0.3, align="center", color=INK):
    return (f'<div style="text-align:{align};line-height:1.1;color:{color}">'
            f'<div class="ar" style="font-size:{ar_size}pt;font-weight:700;text-align:{align}">{ar}</div>'
            f'<div class="en" style="font-size:{en_size}pt;font-weight:700;margin-top:{gap}mm;opacity:.8">{en}</div></div>')


# ------------------------------------------------------------------ cover
def cover(ink, total=50, sample=False):
    bg = "#fff" if ink else NIGHT
    sky = pattern_svg("star8sq", 420, 600, 46, stroke=(INK if ink else GOLD), sw=1.0, opacity=(0.12 if ink else 0.16))
    art = (f'<svg viewBox="0 0 200 200" width="100%" height="100%" preserveAspectRatio="xMidYMax meet">'
           f'{crescent(150, 40, 22, fill=("#fff" if ink else GOLD), stroke=(INK if ink else "none"), sw=1.2, tilt=-30)}'
           f'{sparkle(40,30,6,fill=("#fff" if ink else GOLD))}{sparkle(178,88,4,fill=("#fff" if ink else CREAM))}{sparkle(22,95,3.5,fill=("#fff" if ink else CREAM))}'
           f'{star8(118,20,4,fill=("#fff" if ink else CREAM))}'
           f'{mosque(10,200,180,95, fill=("#fff" if ink else NIGHT2), line=ink, sw=0.8)}'
           f'{lantern(100,22,150, line=ink, sw=(1.3 if ink else None))}'
           f'</svg>')
    txt = INK if ink else CREAM
    acc = INK if ink else GOLD
    body = f"""
<div style="position:absolute;inset:0;background:{bg}"></div>
<div style="position:absolute;inset:0">{sky}</div>
<div style="position:absolute;inset:10mm;border:0.8mm solid {acc};border-radius:7mm;opacity:.9"></div>
<div style="position:absolute;inset:12.5mm;border:0.3mm solid {acc};border-radius:5.5mm;opacity:.7"></div>
<div style="position:relative;z-index:1;display:flex;flex-direction:column;height:100%;padding:20mm 18mm 16mm">
  <div style="text-align:center">
    <div class="ar" style="font-size:62pt;font-weight:800;color:{acc};line-height:1.1">{BRAND_AR}</div>
    <div class="en" style="font-family:Nunito;font-size:32pt;font-weight:900;color:{txt};letter-spacing:.01em;margin-top:-1mm">{BRAND_EN}</div>
    <div style="display:flex;justify-content:center;gap:6mm;margin-top:5mm;color:{txt};align-items:center">
      <span class="en" style="font-size:12.5pt;font-weight:700">A bilingual family activity pack</span>
      <span style="width:2mm;height:2mm;background:{acc};transform:rotate(45deg)"></span>
      <span class="ar" style="font-size:15pt;font-weight:600">باقة أنشطة عائلية بالعربية والإنجليزية</span>
    </div>
  </div>
  <div class="grow" style="margin-top:4mm">{art}</div>
  <div style="display:flex;justify-content:space-between;align-items:center;color:{txt};margin-top:4mm">
    <div class="en" style="font-size:11pt;font-weight:800">{"FREE SAMPLE · 7 pages from the " + str(total) + "-page pack" if sample else "Ages 3–12 · " + str(total) + " printable pages"}</div>
    <div class="ar" style="font-size:13pt;font-weight:700">{"عيّنة مجانية · 7 صفحات من الباقة الكاملة (" + str(total) + " صفحة)" if sample else "للأعمار من 3 إلى 12 · " + str(total) + " صفحة للطباعة"}</div>
  </div>
</div>"""
    return page("", "", body, ink=ink, bare=True, style="padding:0")


# ------------------------------------------------------------------ welcome
def welcome(ink):
    steps_en = [
        "Print the countdown and trackers before Ramadan starts, and hang them where everyone can see them.",
        "Cut out the good-deed cards, fold them and drop them in a jar. Pick one card each morning.",
        "Save the colouring pages and puzzles for the hour before iftar.",
        "Use the reflection journal at bedtime with older children.",
        "Celebrate Eid with the certificate, cards, envelopes and bunting.",
    ]
    steps_ar = [
        "اطبعوا تقويم العدّ وجداول المتابعة قبل بداية رمضان، وعلّقوها حيث يراها الجميع.",
        "قصّوا بطاقات الأعمال الطيبة واطووها وضعوها في مرطبان، واسحبوا بطاقة كل صباح.",
        "احتفظوا بصفحات التلوين والألغاز للساعة التي تسبق الإفطار.",
        "استخدموا دفتر الخواطر قبل النوم مع الأطفال الأكبر سنًّا.",
        "احتفلوا بالعيد بالشهادة والبطاقات والأظرف وزينة الحروف.",
    ]
    tips_en = ["Print at <b>Actual size</b> or <b>Fit to page</b>; both A4 and US Letter files are included.",
               "Use thicker paper (160–200 gsm) for cards, bunting and envelopes.",
               "The <b>ink-saver</b> file has the same pages with white backgrounds."]
    tips_ar = ["اطبعوا بخيار <b>الحجم الفعلي</b> أو <b>ملاءمة الصفحة</b>، وستجدون ملفَّين بمقاسَي A4 وLetter.",
               "استخدموا ورقًا سميكًا (160–200 غرام) للبطاقات والزينة والأظرف.",
               "ملف <b>توفير الحبر</b> فيه الصفحات نفسها بخلفيات بيضاء."]
    def col(lang, title, intro, steps, tips_t, tips):
        cls = "ar" if lang == "ar" else "en"
        al = "right" if lang == "ar" else "left"
        fs = 11.5 if lang == "ar" else 10
        lh = 1.55 if lang == "ar" else 1.45
        items = "".join(
            f'<li style="display:flex;gap:2.5mm;margin-bottom:2.6mm"><span style="flex:none;width:6.5mm;height:6.5mm;border-radius:50%;background:{GOLD};color:{INK};font-family:Nunito;font-weight:900;font-size:9.5pt;display:flex;align-items:center;justify-content:center">{i+1}</span><span>{s}</span></li>'
            for i, s in enumerate(steps))
        tl = "".join(f'<li style="margin-bottom:1.6mm">{t}</li>' for t in tips)
        return f"""<div class="{cls}" style="flex:1;text-align:{al};font-size:{fs}pt;line-height:{lh}">
  <div style="font-size:{fs+5}pt;font-weight:800;margin-bottom:2mm;color:{NIGHT}">{title}</div>
  <p style="margin-bottom:4mm">{intro}</p>
  <ol style="list-style:none;margin-bottom:4mm">{items}</ol>
  <div style="font-size:{fs+1.5}pt;font-weight:800;margin:3mm 0 1.5mm;color:{NIGHT}">{tips_t}</div>
  <ul style="padding-{'right' if lang=='ar' else 'left'}:5mm">{tl}</ul></div>"""
    en = col("en", "How to use this pack",
             "This pack helps your family make Ramadan a month children look forward to every day. Every page is in Arabic and English, so children can enjoy it in both languages.",
             steps_en, "Printing tips", tips_en)
    ar = col("ar", "طريقة استخدام الباقة",
             "صمّمنا هذه الباقة لتجعل رمضان شهرًا ينتظره أطفالكم كل يوم. كل صفحة فيها بالعربية والإنجليزية، ليستمتع الأطفال باللغتين معًا.",
             steps_ar, "نصائح للطباعة", tips_ar)
    body = f'<div style="display:flex;gap:9mm;flex:1">{en}<div style="width:0.3mm;background:{SAND if not ink else "#ccc"}"></div>{ar}</div>'
    body += (f'<div style="display:flex;gap:8mm;padding:3.5mm 5mm;border-radius:4mm;background:{MINT if not ink else "#fff"};{"border:0.3mm solid #999;" if ink else ""}margin-bottom:3mm">'
             f'<div class="en" style="flex:1;font-size:9.5pt;line-height:1.4"><b>About the verses and duas.</b> Every verse is copied from Quran.com and every hadith from a named collection, with full vowel marks, and printed with its reference so you can check it. The English lines give the meaning in simple words.</div>'
             f'<div class="ar" style="flex:1;font-size:11pt;line-height:1.55;text-align:right"><b>عن الآيات والأدعية.</b> نقلنا كل آية من موقع Quran.com وكل حديث من كتاب سنّة مذكور باسمه، مشكولًا بالكامل، وطبعنا المصدر بجانبه لتتحقّقوا منه بأنفسكم. أما السطور الإنجليزية فتشرح المعنى بكلمات بسيطة.</div></div>')
    art = f'<svg viewBox="0 0 400 60" width="100%" height="18mm" preserveAspectRatio="xMidYMax meet">{mosque(110,60,180,58,fill=(SAND if not ink else "#fff"),line=ink,sw=0.8,win=GOLD)}</svg>'
    return page("Welcome, family!", "أهلًا بالعائلة!", body + art, sub_en="For parents", sub_ar="للأهل", ink=ink)


def contents(ink, toc):
    rows = ""
    for num, en, ar in toc:
        rows += (f'<div style="flex:1;min-height:0;display:flex;align-items:center;gap:3mm;border-bottom:0.25mm dotted #b9b6cc">'
                 f'<span class="en" style="flex:1;font-size:11.5pt;font-weight:700">{en}</span>'
                 f'<span style="flex:none;min-width:9mm;text-align:center;font-family:Nunito;font-weight:900;font-size:10pt;background:{MINT if not ink else "#eee"};border-radius:3mm;padding:.4mm 1.5mm">{num}</span>'
                 f'<span class="ar" style="flex:1;font-size:13pt;font-weight:600;text-align:right">{ar}</span></div>')
    return page("What's inside", "محتويات الباقة", f'<div style="flex:1;min-height:0;display:flex;flex-direction:column">{rows}</div>', ink=ink)


# ------------------------------------------------------------------ countdown
def countdown(ink):
    cells = ""
    for i in range(30):
        cells += (f'<div style="display:flex;flex-direction:column;align-items:center;justify-content:flex-end">'
                  f'<svg viewBox="2 -2 96 130" preserveAspectRatio="xMidYMid meet" style="width:100%;height:100%">{lantern(50,0,100,line=True,sw=2.0,detail=True)}'
                  f'<circle cx="50" cy="118" r="9" fill="{GOLD if not ink else "#fff"}" stroke="{INK}" stroke-width="1.6"/>'
                  f'<text x="50" y="122.5" text-anchor="middle" font-family="Nunito" font-weight="900" font-size="12" fill="{INK}">{i+1}</text></svg></div>')
    grid = f'<div style="flex:1;min-height:0;display:grid;grid-template-columns:repeat(6,1fr);grid-template-rows:repeat(5,minmax(0,1fr));gap:1.5mm 2mm">{cells}</div>'
    body = instr("Colour one lantern every evening. When all 30 lanterns glow, Eid is here!",
                 "لوّن فانوسًا واحدًا كل مساء، وعندما تضيء الفوانيس الثلاثون يأتي العيد!") + grid
    return page("30 lanterns to Eid", "ثلاثون فانوسًا حتى العيد", body, sub_en="Ramadan countdown · all ages", sub_ar="العدّ التنازلي · لكل الأعمار", ink=ink)


def moon_diary(ink):
    cells = ""
    for i in range(30):
        cells += (f'<div style="position:relative;display:flex;align-items:center;justify-content:center">'
                  f'<svg viewBox="0 0 100 100" style="width:100%;height:100%"><circle cx="50" cy="52" r="38" fill="none" stroke="{INK}" stroke-width="1.6" stroke-dasharray="4 4"/>'
                  f'<text x="12" y="16" font-family="Nunito" font-weight="900" font-size="13" fill="{NIGHT}">{i+1}</text></svg></div>')
    grid = f'<div style="flex:1;min-height:0;display:grid;grid-template-columns:repeat(6,1fr);grid-template-rows:repeat(5,minmax(0,1fr));gap:1mm 2mm">{cells}</div>'
    note = (f'<div style="display:flex;justify-content:space-between;gap:6mm;margin-top:3mm;padding:2.5mm 4mm;border-radius:3mm;background:{SKY if not ink else "#fff"};{"border:0.3mm solid #999;" if ink else ""}">'
            f'<div class="en" style="font-size:9.5pt;flex:1;line-height:1.35"><b>Did you know?</b> Ramadan begins when the new crescent moon, the <i>hilal</i>, is seen. Watch it grow into a full moon in the middle of the month.</div>'
            f'<div class="ar" style="font-size:11pt;flex:1;text-align:right;line-height:1.5"><b>هل تعلم؟</b> يبدأ رمضان عند رؤية الهلال، ثم يكبر القمر حتى يصير بدرًا في منتصف الشهر.</div></div>')
    body = instr("Look at the moon each night and draw its shape in the circle.",
                 "انظر إلى القمر كل ليلة، وارسم شكله داخل الدائرة.") + grid + note
    return page("Moon watch", "راقب القمر", body, sub_en="30-night moon diary · all ages", sub_ar="مذكّرة القمر · لكل الأعمار", ink=ink)


# ------------------------------------------------------------------ trackers
def little_tracker(ink, start):
    cols = [("sun", "صُمتُ ولو قليلًا", "I fasted, even a little"),
            ("mosque", "صلّيتُ", "I prayed"),
            ("book", "قرأتُ القرآن", "I read Quran"),
            ("heart", "عملتُ عملًا طيبًا", "I did a good deed")]
    head = '<div></div>' + "".join(
        f'<div style="display:flex;flex-direction:column;align-items:center;gap:1mm;padding:1.5mm 1mm;background:{[ROSE,SKY,MINT,SAND][i] if not ink else "#fff"};border-radius:3mm;{"border:0.3mm solid #999;" if ink else ""}">'
        f'<div style="width:9mm;height:9mm">{icon_svg(n, sw=1.8)}</div>{lab(ar, en, 10, 7.2)}</div>'
        for i, (n, ar, en) in enumerate(cols))
    rows = ""
    star = f'<svg viewBox="0 0 24 24" style="height:90%;max-height:10mm">{ICONS["star"].replace("<path", f"<path fill=\"none\" stroke=\"{INK}\" stroke-width=\"1.3\" stroke-linejoin=\"round\"")}</svg>'
    for d in range(start, start + 15):
        rows += (f'<div style="display:flex;align-items:center;justify-content:center;font-family:Nunito;font-weight:900;font-size:12pt;'
                 f'background:{NIGHT if not ink else "#fff"};color:{CREAM if not ink else INK};border-radius:2.5mm;{"border:0.3mm solid #999;" if ink else ""}">{d}</div>')
        rows += "".join(f'<div style="display:flex;align-items:center;justify-content:center;border-bottom:0.25mm solid #e2dccd">{star}</div>' for _ in cols)
    grid = (f'<div style="flex:1;min-height:0;display:grid;grid-template-columns:13mm repeat(4,1fr);grid-template-rows:auto repeat(15,minmax(0,1fr));gap:1mm 2.5mm">'
            f'{head}{rows}</div>')
    body = name_line() + instr("Colour a star for each thing you did today.", "لوّن نجمة لكل شيء فعلته اليوم.") + grid
    return page("My Ramadan stars", "نجومي في رمضان", body,
                sub_en=f"Days {start}–{start+14} · ages 3–6", sub_ar=f"الأيام {start}–{start+14} · من 3 إلى 6 سنوات", ink=ink)


def big_tracker(ink, start):
    prayers = [("الفجر", "Fajr"), ("الظهر", "Dhuhr"), ("العصر", "Asr"), ("المغرب", "Maghrib"), ("العشاء", "Isha")]
    hdr_bg = NIGHT if not ink else "#fff"
    hdr_c = CREAM if not ink else INK
    def h(ar, en):
        return (f'<div style="background:{hdr_bg};color:{hdr_c};border-radius:2mm;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:1mm .5mm;{"border:0.3mm solid #999;" if ink else ""}">'
                f'<div class="ar" style="font-size:9pt;font-weight:700;line-height:1.1;text-align:center">{ar}</div><div class="en" style="font-size:6.8pt;font-weight:800;line-height:1.1">{en}</div></div>')
    head = h("اليوم", "Day") + h("صيام", "Fast") + "".join(h(a, e) for a, e in prayers) + h("التراويح", "Taraweeh") + h("صفحات<br>القرآن", "Quran pages") + h("عمل طيب", "Good deed")
    box = f'<div style="width:5.5mm;height:5.5mm;border:0.35mm solid {INK};border-radius:1.2mm"></div>'
    rows = ""
    for d in range(start, start + 15):
        bg = SAND if (d % 2 == 0 and not ink) else "transparent"
        cell = lambda inner, extra="": f'<div style="background:{bg};display:flex;align-items:center;justify-content:center;border-radius:1.5mm;{extra}">{inner}</div>'
        rows += cell(f'<span style="font-family:Nunito;font-weight:900;font-size:11pt">{d}</span>')
        rows += "".join(cell(box) for _ in range(7))
        rows += cell("", "border-bottom:0.3mm solid #bdb8a8;border-radius:0")
        rows += cell("", "border-bottom:0.3mm solid #bdb8a8;border-radius:0")
    grid = (f'<div style="flex:1;min-height:0;display:grid;grid-template-columns:10mm repeat(7,1fr) 19mm 1.8fr;grid-template-rows:auto repeat(15,minmax(0,1fr));gap:.8mm 1mm">'
            f'{head}{rows}</div>')
    body = name_line() + instr("Tick each box when you complete it. Write how many pages of Quran you read and one good deed you did.",
                               "ضع علامة في كل مربع عند إنجازه، واكتب عدد صفحات القرآن التي قرأتها وعملًا طيبًا قمت به.") + grid
    return page("My Ramadan tracker", "متابعتي الرمضانية", body,
                sub_en=f"Days {start}–{start+14} · ages 7–12", sub_ar=f"الأيام {start}–{start+14} · من 7 إلى 12 سنة", ink=ink)


def full_pack(ink, sections):
    items = "".join(f'<li style="flex:1;min-height:0;display:flex;align-items:center;justify-content:space-between;gap:4mm;border-bottom:0.25mm dotted #c9c4b5"><span class="en" style="font-size:10pt;font-weight:700">{en}</span><span class="ar" style="font-size:11pt;font-weight:600">{ar}</span></li>' for en, ar, _ in sections)
    body = (f'<div style="text-align:center;margin-bottom:4mm"><div class="en" style="font-size:13pt;font-weight:900">You have just tried 7 pages. The full pack has 50.</div>'
            f'<div class="ar" style="font-size:14pt;font-weight:800">جرّبتم 7 صفحات، والباقة الكاملة فيها 50 صفحة.</div></div>'
            f'<ul style="list-style:none;flex:1;min-height:0;display:flex;flex-direction:column">{items}</ul>'
            f'<div style="margin-top:4mm;padding:4mm;border-radius:4mm;background:{GOLD if not ink else "#fff"};{"border:0.4mm solid #999;" if ink else ""}text-align:center">'
            f'<div class="en" style="font-size:12pt;font-weight:900">Get the full pack at the link in the email you received</div>'
            f'<div class="ar" style="font-size:13pt;font-weight:800">احصلوا على الباقة الكاملة من الرابط في رسالة البريد التي وصلتكم</div></div>')
    return page("The full pack", "الباقة الكاملة", body, sub_en="Everything inside", sub_ar="كل ما فيها", ink=ink)
