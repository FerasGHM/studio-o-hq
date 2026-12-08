"""Good-deed cards, deeds jar, dua cards, last ten nights, journal, family planner, charity."""
from core import *
from content import GOOD_DEEDS, DUAS, JOURNAL
from pages1 import lab

TINTS = [ROSE, SKY, MINT, SAND]


def deed_cards(ink, page_no):
    """6 cards per page; page_no 0..4."""
    cards = ""
    for k in range(6):
        i = page_no * 6 + k
        ic, ar, en = GOOD_DEEDS[i]
        tint = "#fff" if ink else TINTS[i % 4]
        corner = pattern_svg("star8sq", 60, 60, 20, stroke=INK, sw=1, opacity=0.12)
        cards += f"""
<div class="cut" style="position:relative;border-radius:4mm;padding:4mm;display:flex;flex-direction:column;align-items:center;justify-content:space-between;background:#fff;overflow:hidden">
  <div style="position:absolute;inset:0;background:{tint};opacity:.55"></div>
  <div style="position:absolute;top:0;left:0;width:22mm;height:22mm;opacity:.9">{corner}</div>
  <div style="position:relative;align-self:stretch;display:flex;justify-content:space-between;align-items:center">
    <span style="font-family:Nunito;font-weight:900;font-size:10pt;background:{NIGHT if not ink else '#fff'};color:{CREAM if not ink else INK};border-radius:2mm;padding:.5mm 2.2mm;{'border:0.3mm solid #999;' if ink else ''}">{i+1}</span>
    <span class="ar" style="font-size:9pt;font-weight:700;color:{NIGHT}">عمل طيب · Good deed</span>
  </div>
  <div style="position:relative;width:19mm;height:19mm;background:#fff;border-radius:50%;padding:3.2mm;border:0.35mm solid {INK}">{icon_svg(ic, sw=1.6)}</div>
  <div style="position:relative;text-align:center">
    <div class="ar" style="font-size:14.5pt;font-weight:700;line-height:1.35;text-align:center">{ar}</div>
    <div class="en" style="font-size:10.5pt;font-weight:700;line-height:1.25;margin-top:1mm">{en}</div>
  </div>
</div>"""
    grid = f'<div style="flex:1;min-height:0;display:grid;grid-template-columns:1fr 1fr;grid-template-rows:repeat(3,minmax(0,1fr));gap:4mm">{cards}</div>'
    body = (instr("Cut out the cards along the dashed lines, fold them and put them in a jar.",
                  "قصّ البطاقات على الخطوط المتقطّعة، واطوها وضعها في مرطبان.") if page_no == 0 else "") + grid
    return page("30 good deeds", "ثلاثون عملًا طيبًا", body,
                sub_en=f"Cut-out cards {page_no*6+1}–{page_no*6+6} · all ages", sub_ar=f"بطاقات للقص {page_no*6+1}–{page_no*6+6} · لكل الأعمار", ink=ink)


def jar_svg(w, h, items=30, label_ar="", label_en=""):
    """Glass jar line art with `items` circles inside to colour."""
    u = w / 100
    g = []
    sw = 1.6
    # lid
    g.append(f'<rect x="{f(24*u)}" y="{f(4*u)}" width="{f(52*u)}" height="{f(10*u)}" rx="{f(2.5*u)}" fill="#fff" stroke="{INK}" stroke-width="{sw}"/>')
    g.append(f'<rect x="{f(28*u)}" y="{f(14*u)}" width="{f(44*u)}" height="{f(6*u)}" fill="#fff" stroke="{INK}" stroke-width="{sw}"/>')
    # body
    top, bot = 20 * u, h - 3 * u
    d = (f"M{f(28*u)} {f(top)}C{f(10*u)} {f(top+6*u)} {f(6*u)} {f(top+16*u)} {f(6*u)} {f(top+30*u)}"
         f"L{f(6*u)} {f(bot-10*u)}Q{f(6*u)} {f(bot)} {f(16*u)} {f(bot)}L{f(84*u)} {f(bot)}Q{f(94*u)} {f(bot)} {f(94*u)} {f(bot-10*u)}"
         f"L{f(94*u)} {f(top+30*u)}C{f(94*u)} {f(top+16*u)} {f(90*u)} {f(top+6*u)} {f(72*u)} {f(top)}Z")
    g.append(f'<path d="{d}" fill="#fff" stroke="{INK}" stroke-width="{sw*1.2}" stroke-linejoin="round"/>')
    # shine
    g.append(f'<path d="M{f(10*u)} {f(top+8*u)}L{f(10*u)} {f(top+16*u)}" stroke="{INK}" stroke-width="{sw}" stroke-linecap="round" opacity=".35"/>')
    # label band
    ly = top + 22 * u
    g.append(f'<rect x="{f(14*u)}" y="{f(ly)}" width="{f(72*u)}" height="{f(19*u)}" rx="{f(3*u)}" fill="#fff" stroke="{INK}" stroke-width="{sw}"/>')
    g.append(f'<text x="{f(50*u)}" y="{f(ly+8.6*u)}" text-anchor="middle" font-family="Baloo" font-weight="800" font-size="{f(6*u)}" direction="rtl" fill="{INK}">{label_ar}</text>')
    g.append(f'<text x="{f(50*u)}" y="{f(ly+15.2*u)}" text-anchor="middle" font-family="Nunito" font-weight="800" font-size="{f(4.4*u)}" fill="{INK}">{label_en}</text>')
    # items: 6 rows of 5, staggered, filling the space below the label
    nrows, ncols = 6, 5
    y0 = ly + 19 * u + 10 * u
    y1 = bot - 9 * u
    step = (y1 - y0) / (nrows - 1)
    dx = 15 * u
    r = min(6.3 * u, step * 0.46)
    n = 0
    for row in range(nrows):
        y = y0 + row * step
        off = dx / 2 if row % 2 else 0
        x0 = 50 * u - (ncols - 1) * dx / 2 - dx / 4 + off
        for k in range(ncols):
            if n >= items:
                break
            x = x0 + k * dx
            g.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="#fff" stroke="{INK}" stroke-width="{sw}"/>')
            g.append(f'<text x="{f(x)}" y="{f(y+1.6*u)}" text-anchor="middle" font-family="Nunito" font-weight="800" font-size="{f(4.4*u)}" fill="#9a98b0">{n+1}</text>')
            n += 1
    return f'<svg viewBox="0 0 {f(w)} {f(h)}" width="100%" height="100%" preserveAspectRatio="xMidYMid meet">{"".join(g)}</svg>'


def deeds_jar(ink):
    body = (instr("Every time you do a good deed, colour one circle in the jar. Can you fill it by Eid?",
                  "كلما عملت عملًا طيبًا لوّن دائرة في المرطبان. هل تستطيع أن تملأه قبل العيد؟") +
            name_line() + f'<div class="svgfill">{jar_svg(100, 150, 30, "مرطبان أعمالي الطيبة", "My good deeds jar")}</div>')
    return page("My good deeds jar", "مرطبان أعمالي الطيبة", body, sub_en="Colour-in tracker · all ages", sub_ar="لوّن وتابع · لكل الأعمار", ink=ink)


def dua_cards(ink, half):
    cards = ""
    for k in range(3):
        key, ar, en, ref_en, ref_ar, t_en, t_ar = DUAS[half * 3 + k]
        motif = (crescent(20, 20, 13, fill=(GOLD if not ink else "#fff"), stroke=(INK if ink else "none"), sw=1)
                 if k % 2 == 0 else star8(20, 20, 13, fill=(GOLD if not ink else "#fff"), stroke=(INK if ink else "none"), sw=1))
        bgc = "#fff" if ink else NIGHT
        txt = INK if ink else CREAM
        sub = INK if ink else GOLD
        pat = pattern_svg("star6", 300, 100, 16, stroke=(INK if ink else GOLD), sw=0.8, opacity=(0.08 if ink else 0.14))
        cards += f"""
<div class="cut" style="position:relative;border-radius:5mm;overflow:hidden;background:{bgc};color:{txt};display:flex;flex-direction:column;padding:5mm 7mm">
  <div style="position:absolute;inset:0">{pat}</div>
  <div style="position:relative;display:flex;justify-content:space-between;align-items:center">
    <span class="en" style="font-size:11pt;font-weight:900;color:{sub}">{t_en}</span>
    <svg viewBox="0 0 40 40" style="width:9mm;height:9mm">{motif}</svg>
    <span class="ar" style="font-size:13pt;font-weight:800;color:{sub}">{t_ar}</span>
  </div>
  <div style="position:relative;flex:1;display:flex;align-items:center;justify-content:center;padding:2mm 0">
    <div class="q" style="font-size:{20 if len(ar) < 60 else 17}pt;line-height:1.9;text-align:center;font-weight:700">{ar}</div>
  </div>
  <div style="position:relative;display:flex;justify-content:space-between;align-items:flex-end;gap:6mm">
    <div class="en" style="font-size:9.5pt;line-height:1.35;flex:1"><i>{en}</i></div>
    <div style="text-align:right;flex:none">
      <div class="ar" style="font-size:9pt;font-weight:600;color:{sub}">{ref_ar}</div>
      <div class="en" style="font-size:8pt;font-weight:700;color:{sub}">{ref_en}</div></div>
  </div>
</div>"""
    grid = f'<div style="flex:1;min-height:0;display:grid;grid-template-rows:repeat(3,minmax(0,1fr));gap:5mm">{cards}</div>'
    body = (instr("Cut out the cards and keep them near the iftar table or by your bed. Learn one each week.",
                  "قصّ البطاقات وضعها قرب مائدة الإفطار أو بجانب سريرك، واحفظ واحدة كل أسبوع.") if half == 0 else "") + grid
    return page("Verses and duas", "آيات وأدعية", body, sub_en="Cut-out cards with references", sub_ar="بطاقات للقص مع المصادر", ink=ink)


def last_ten(ink):
    acts = [("mosque", "صلّيت", "I prayed"), ("dua", "دعوت", "I made dua"), ("book", "قرأت القرآن", "I read Quran"), ("coin", "تصدّقت", "I gave charity")]
    rows = ""
    for n in range(21, 31):
        odd = n % 2 == 1
        badge_bg = (GOLD if odd else MINT) if not ink else ("#F2C76B" if odd else "#fff")
        star_svg = f'<svg viewBox="0 0 40 40" style="width:12mm;height:12mm">{star8(20,20,17,fill=badge_bg,stroke=INK,sw=1.2)}<text x="20" y="24.5" text-anchor="middle" font-family="Nunito" font-weight="900" font-size="12" fill="{INK}">{n}</text></svg>'
        boxes = "".join(f'<div style="display:flex;align-items:center;justify-content:center"><div style="width:6.5mm;height:6.5mm;border:0.35mm solid {INK};border-radius:50%"></div></div>' for _ in acts)
        rows += f'<div style="display:flex;align-items:center;justify-content:center">{star_svg}</div>{boxes}<div style="border-bottom:0.3mm solid #c9c4b5;margin:0 1mm 2.5mm"></div>'
    head = '<div class="ar" style="font-size:8.5pt;text-align:center;font-weight:700;align-self:end">الليلة<br><span class="en" style="font-size:7pt">Night</span></div>' + "".join(
        f'<div style="display:flex;flex-direction:column;align-items:center;gap:.5mm"><div style="width:8mm;height:8mm">{icon_svg(i, sw=1.7)}</div>{lab(a, e, 9, 7)}</div>' for i, a, e in acts) + lab("أجمل ما حدث", "Best moment", 9, 7)
    grid = f'<div style="flex:1;min-height:0;display:grid;grid-template-columns:16mm repeat(4,20mm) 1fr;grid-template-rows:auto repeat(10,minmax(0,1fr));gap:0 2mm;align-items:stretch">{head}{rows}</div>'
    tip = (f'<div style="display:flex;justify-content:space-between;gap:6mm;margin-top:2mm;padding:2.5mm 4mm;border-radius:3mm;background:{SAND if not ink else "#fff"};{"border:0.3mm solid #999;" if ink else ""}">'
           f'<div class="en" style="font-size:9.5pt;flex:1;line-height:1.35">The gold stars are the odd nights. The Prophet ﷺ told us to look for Laylat al-Qadr in the odd nights of the last ten <span style="opacity:.75">(Sahih al-Bukhari 2017)</span>.</div>'
           f'<div class="ar" style="font-size:10.5pt;flex:1;text-align:right;line-height:1.5">النجوم الذهبية هي الليالي الوتر، وقد أوصانا النبي ﷺ أن نتحرّى ليلة القدر في الوتر من العشر الأواخر <span style="opacity:.75">(صحيح البخاري 2017)</span>.</div></div>')
    body = instr("Each night, colour a circle for everything you did. Write the best moment of the night.",
                 "لوّن دائرة لكل ما فعلته في كل ليلة، واكتب أجمل ما حدث فيها.") + grid + tip
    return page("The last ten nights", "العشر الأواخر", body, sub_en="Nights 21–30 · ages 7–12", sub_ar="الليالي 21–30 · من 7 إلى 12 سنة", ink=ink)


def journal(ink, k):
    t_en, t_ar, prompts = JOURNAL[k]
    blocks = ""
    for en, ar, kind, n in prompts:
        hdr = (f'<div style="display:flex;justify-content:space-between;gap:6mm;align-items:baseline;margin-bottom:1.5mm">'
               f'<div class="en" style="font-size:10.5pt;font-weight:800;flex:1">{en}</div>'
               f'<div class="ar" style="font-size:12.5pt;font-weight:700;flex:1;text-align:right">{ar}</div></div>')
        if kind == "lines":
            lines = "".join(f'<div style="height:9.5mm;border-bottom:0.3mm solid #bdb8a8"></div>' for _ in range(n))
            blocks += f'<div style="margin-bottom:4mm">{hdr}{lines}</div>'
        else:
            blocks += (f'<div style="flex:1;min-height:0;display:flex;flex-direction:column">{hdr}'
                       f'<div style="flex:1;border:0.4mm dashed #9a98b0;border-radius:4mm;position:relative">'
                       f'<div style="position:absolute;right:3mm;bottom:3mm;width:14mm;height:14mm;opacity:.25">{icon_svg("pencil")}</div></div></div>')
    body = name_line() + f'<div style="flex:1;min-height:0;display:flex;flex-direction:column">{blocks}</div>'
    return page(f"My Ramadan journal", "دفتر خواطري الرمضانية", body, sub_en=f"{t_en} · ages 7–12", sub_ar=f"{t_ar} · من 7 إلى 12 سنة", ink=ink)


def iftar_planner(ink):
    cols = [("اليوم", "Day"), ("الطبق الرئيسي", "Main dish"), ("الحلوى", "Dessert"), ("من يساعد؟", "Who helps?"), ("الضيوف", "Guests")]
    hdr_bg = NIGHT if not ink else "#fff"
    head = "".join(
        f'<div style="background:{hdr_bg};color:{CREAM if not ink else INK};border-radius:2mm;padding:1.2mm;text-align:center;{"border:0.3mm solid #999;" if ink else ""}">'
        f'<div class="ar" style="font-size:10pt;font-weight:700;line-height:1.15">{a}</div><div class="en" style="font-size:7.5pt;font-weight:800">{e}</div></div>' for a, e in cols)
    cells = ""
    days = [("السبت", "Saturday"), ("الأحد", "Sunday"), ("الإثنين", "Monday"), ("الثلاثاء", "Tuesday"), ("الأربعاء", "Wednesday"), ("الخميس", "Thursday"), ("الجمعة", "Friday")]
    for r in range(7):
        for c in range(5):
            bg = SAND if (r % 2 == 0 and not ink) else "#fff"
            inner = (f'<div style="height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center"><div class="ar" style="font-size:10pt;font-weight:700;line-height:1.1">{days[r][0]}</div><div class="en" style="font-size:7pt;font-weight:700">{days[r][1]}</div></div>') if c == 0 else ""
            cells += f'<div style="background:{bg};border-radius:1.5mm;border:0.25mm solid #e2dccd">{inner}</div>'
    grid = f'<div style="flex:1.4;min-height:0;display:grid;grid-template-columns:22mm 1.5fr 1fr 1fr 1fr;grid-template-rows:auto repeat(7,minmax(0,1fr));gap:1.2mm">{head}{cells}</div>'
    shop = "".join(f'<div style="display:flex;align-items:center;gap:2mm;height:7.5mm;border-bottom:0.3mm solid #cfc9b8"><div style="width:4mm;height:4mm;border:0.3mm solid {INK};border-radius:1mm"></div></div>' for _ in range(7))
    bottom = (f'<div style="flex:1;min-height:0;display:flex;gap:6mm;margin-top:5mm">'
              f'<div style="flex:1"><div class="bi" style="margin-bottom:1.5mm"><span class="en" style="font-weight:900;font-size:11pt">Shopping list</span><span class="ar" style="font-weight:800;font-size:12.5pt">قائمة المشتريات</span></div>{shop}</div>'
              f'<div style="flex:1"><div class="bi" style="margin-bottom:1.5mm"><span class="en" style="font-weight:900;font-size:11pt">Sharing iftar with…</span><span class="ar" style="font-weight:800;font-size:12.5pt">نشارك الإفطار مع…</span></div>{shop}</div></div>')
    body = instr("Plan a week of iftars together. Let the children choose one dish and help cook it.",
                 "خطّطوا معًا لإفطارات الأسبوع، واتركوا للأطفال اختيار طبق والمساعدة في تحضيره.") + grid + bottom
    return page("Family iftar planner", "مخطّط الإفطار العائلي", body, sub_en="For the whole family · print one per week", sub_ar="لكل العائلة · اطبعوا نسخة لكل أسبوع", ink=ink)


def family_charity(ink):
    goals = "".join(f'<div style="display:flex;align-items:flex-end;gap:3mm;height:10mm;border-bottom:0.3mm solid #bdb8a8"><span style="font-family:Nunito;font-weight:900;color:{GOLD_DK}">{i}</span></div>' for i in (1, 2, 3, 4, 5))
    left = (f'<div style="flex:1;display:flex;flex-direction:column">'
            f'<div class="bi" style="margin-bottom:1mm"><span class="en" style="font-weight:900;font-size:12pt">Our family goals</span><span class="ar" style="font-weight:800;font-size:13.5pt">أهداف عائلتنا</span></div>{goals}'
            f'<div class="bi" style="margin:6mm 0 1mm"><span class="en" style="font-weight:900;font-size:12pt">We will help…</span><span class="ar" style="font-weight:800;font-size:13.5pt">سنساعد…</span></div>'
            + "".join('<div style="height:10mm;border-bottom:0.3mm solid #bdb8a8"></div>' for _ in range(5)) +
            f'<div class="bi" style="margin:6mm 0 1mm"><span class="en" style="font-weight:900;font-size:12pt">Our charity total</span><span class="ar" style="font-weight:800;font-size:13.5pt">مجموع صدقاتنا</span></div>'
            f'<div style="height:24mm;border:0.4mm solid {INK};border-radius:3mm"></div>'
            f'<div style="flex:1;min-height:0;display:flex;align-items:flex-end;justify-content:center;padding-top:4mm"><svg viewBox="0 0 200 110" style="width:100%;max-height:100%">{dates_bowl(100,55,110,line=ink,sw=1.4) if ink else dates_bowl(100,55,110,line=False,sw=1.4)}{crescent(30,25,14,fill=(GOLD if not ink else "#fff"),stroke=INK if ink else "none",sw=1,tilt=-30)}{star8(175,25,9,fill=(GOLD if not ink else "#fff"),stroke=INK if ink else "none",sw=1)}</svg></div></div>')
    coins = []
    u = 1
    for r in range(11):
        for c in range(5):
            coins.append(f'<circle cx="{14+c*18+(9 if r%2 else 0)}" cy="{20+r*16}" r="7" fill="#fff" stroke="{INK}" stroke-width="1.4"/><circle cx="{14+c*18+(9 if r%2 else 0)}" cy="{20+r*16}" r="4.2" fill="none" stroke="{INK}" stroke-width=".8"/>')
    coin_svg = f'<svg viewBox="0 0 110 194" width="100%" height="100%" preserveAspectRatio="xMidYMin meet"><rect x="2" y="4" width="106" height="186" rx="10" fill="none" stroke="{INK}" stroke-width="1.6" stroke-dasharray="4 3"/>{"".join(coins)}</svg>'
    right = (f'<div style="flex:1;display:flex;flex-direction:column">'
             f'<div class="bi" style="margin-bottom:1mm"><span class="en" style="font-weight:900;font-size:12pt">Charity coins</span><span class="ar" style="font-weight:800;font-size:13.5pt">عملات الصدقة</span></div>'
             f'<div class="en" style="font-size:9pt;margin-bottom:1mm">Colour a coin each time your family gives.</div>'
             f'<div class="ar" style="font-size:10.5pt;text-align:right;margin-bottom:2mm">لوّنوا عملة كلما تصدّقت العائلة.</div>'
             f'<div style="flex:1;min-height:0;display:flex;align-items:flex-start;justify-content:center">{coin_svg}</div></div>')
    body = f'<div style="flex:1;display:flex;gap:8mm;min-height:0">{left}{right}</div>'
    return page("Family goals and charity", "أهداف العائلة والصدقة", body, sub_en="For the whole family", sub_ar="لكل العائلة", ink=ink)
