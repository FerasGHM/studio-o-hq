"""Colouring, puzzles, answer keys, Eid pages."""
import math, random
from core import *
from pages1 import lab
from puzzles import maze_svg, word_search, EN_ALPHA, AR_ALPHA
from content import WS_EN, WS_AR

SW = 1.9  # colouring line weight in svg units (viewBox ~200 wide -> about 1.8 mm on A4)


def colour_page(ink, t_en, t_ar, svg_inner, vb="0 0 200 250", cap_en="", cap_ar="", age_en="All ages", age_ar="لكل الأعمار"):
    art = f'<svg viewBox="{vb}" width="100%" height="100%" preserveAspectRatio="xMidYMid meet">{svg_inner}</svg>'
    body = (f'<div style="flex:1;min-height:0;border:0.5mm solid {INK};border-radius:6mm;padding:4mm;background:#fff;display:flex">{art}</div>')
    if cap_en:
        body += f'<div class="bi" style="margin-top:2.5mm"><span class="en" style="font-size:9.5pt;font-weight:700">{cap_en}</span><span class="ar" style="font-size:11pt;font-weight:600">{cap_ar}</span></div>'
    return page(t_en, t_ar, body, sub_en=f"Colouring · {age_en}", sub_ar=f"تلوين · {age_ar}", ink=ink)


def outlined_text(x, y, txt, size, family, rtl=False, sw=1.6, weight=800, spacing=0):
    d = ' direction="rtl"' if rtl else ""
    return (f'<text x="{x}" y="{y}" text-anchor="middle" font-family="{family}" font-weight="{weight}" font-size="{size}"{d} '
            f'letter-spacing="{spacing}" fill="#fff" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round" paint-order="stroke">{txt}</text>')


def line_star(cx, cy, r):
    return star8(cx, cy, r, fill="#fff", stroke=INK, sw=SW * 0.8)


def line_sparkle(cx, cy, r):
    k = r * 0.25
    d = (f"M{f(cx)} {f(cy-r)}Q{f(cx+k)} {f(cy-k)} {f(cx+r)} {f(cy)}Q{f(cx+k)} {f(cy+k)} {f(cx)} {f(cy+r)}"
         f"Q{f(cx-k)} {f(cy+k)} {f(cx-r)} {f(cy)}Q{f(cx-k)} {f(cy-k)} {f(cx)} {f(cy-r)}Z")
    return f'<path d="{d}" fill="#fff" stroke="{INK}" stroke-width="{SW*0.8}" stroke-linejoin="round"/>'


# ------------------------------------------------------------------ colouring
def col_lantern(ink):
    g = lantern(100, 8, 215, line=True, sw=2.2)
    g += crescent(160, 40, 22, fill="#fff", stroke=INK, sw=SW, tilt=-30)
    g += line_star(38, 50, 12) + line_sparkle(170, 150, 9) + line_sparkle(30, 170, 7) + line_star(165, 210, 9) + line_sparkle(40, 225, 6)
    return colour_page(ink, "Colour the lantern", "لوّن الفانوس", g,
                       cap_en="The fanoos has lit up Ramadan nights for hundreds of years.", cap_ar="يضيء الفانوس ليالي رمضان منذ مئات السنين.")


def col_pattern(ink):
    clip = '<clipPath id="arch"><path d="M10 245V95Q10 20 100 6Q190 20 190 95V245Z"/></clipPath>'
    pat = pattern_path("star8", 220, 260, 15)
    g = (f'<defs>{clip}</defs><g clip-path="url(#arch)"><path d="{pat}" fill="none" stroke="{INK}" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/></g>'
         f'<path d="M10 245V95Q10 20 100 6Q190 20 190 95V245Z" fill="none" stroke="{INK}" stroke-width="{SW*1.4}"/>')
    return colour_page(ink, "Colour the pattern", "لوّن الزخرفة", g,
                       cap_en="Islamic star patterns are drawn with only a ruler and compass.", cap_ar="تُرسم الزخارف الإسلامية النجمية بالمسطرة والفرجار فقط.",
                       age_en="ages 7–12", age_ar="من 7 إلى 12 سنة")


def col_rosette(ink):
    g = rosette(100, 118, 78, sw=1.7)
    for (x, y) in ((18, 18), (182, 18), (18, 232), (182, 232)):
        g += line_star(x, y, 11)
    return colour_page(ink, "Colour the rosette", "لوّن الوردة الهندسية", g,
                       cap_en="Use as many colours as you like. No two rosettes look the same!", cap_ar="استخدم ما تشاء من الألوان، فلن تتشابه وردتان أبدًا!",
                       age_en="ages 7–12", age_ar="من 7 إلى 12 سنة")


def col_mosque(ink):
    g = mosque(10, 235, 180, 150, line=True, sw=SW, win="#fff")
    g += crescent(150, 45, 20, fill="#fff", stroke=INK, sw=SW, tilt=-30)
    g += line_star(40, 40, 10) + line_sparkle(95, 25, 7) + line_sparkle(185, 95, 6) + line_star(100, 60, 7)
    # hanging lanterns
    for x, l in ((55, 55), (100, 40), (145, 60)):
        pass
    g += f'<line x1="0" y1="238" x2="200" y2="238" stroke="{INK}" stroke-width="{SW}"/>'
    return colour_page(ink, "The mosque at night", "المسجد في الليل", g,
                       cap_en="Draw yourself walking to taraweeh prayer.", cap_ar="ارسم نفسك وأنت ذاهب إلى صلاة التراويح.")


def col_iftar(ink):
    g = dates_bowl(78, 150, 120, line=True, sw=SW)
    # cup of water / laban
    g += (f'<path d="M140 120h40l-5 70q-1 8-9 8h-12q-8 0-9-8z" fill="#fff" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>'
          f'<path d="M142 140h36" stroke="{INK}" stroke-width="{SW*0.7}"/>')
    g += f'<line x1="10" y1="200" x2="190" y2="200" stroke="{INK}" stroke-width="{SW}"/>'
    g += f'<path d="M15 200q5 30 30 30h110q25 0 30-30" fill="#fff" stroke="{INK}" stroke-width="{SW}"/>'
    g += crescent(40, 40, 16, fill="#fff", stroke=INK, sw=SW, tilt=-30) + line_star(160, 40, 10) + line_sparkle(100, 30, 7)
    g += outlined_text(100, 85, "وقت الإفطار", 26, "Baloo", rtl=True, sw=1.3)
    return colour_page(ink, "Iftar time!", "حان وقت الإفطار!", g,
                       cap_en="We break the fast with dates and water, like the Prophet ﷺ.", cap_ar="نفطر على التمر والماء كما كان يفعل النبي ﷺ.")


def col_lettering_ramadan(ink):
    g = outlined_text(100, 100, "رمضان كريم", 38, "Baloo", rtl=True, sw=1.4)
    g += outlined_text(100, 145, "Ramadan Kareem", 21, "Nunito", sw=1.1, weight=900)
    g += crescent(100, 205, 26, fill="#fff", stroke=INK, sw=SW, tilt=-30)
    for x, y, r in ((25, 30, 9), (175, 30, 9), (30, 200, 8), (170, 200, 8), (100, 20, 6)):
        g += line_star(x, y, r)
    for x, y, r in ((60, 175, 6), (140, 175, 6), (15, 120, 5), (185, 120, 5)):
        g += line_sparkle(x, y, r)
    return colour_page(ink, "Ramadan Kareem", "رمضان كريم", g,
                       cap_en="Colour the letters, then hang it on your door.", cap_ar="لوّن الحروف ثم علّقها على باب غرفتك.")


def col_lettering_eid(ink):
    g = outlined_text(100, 82, "عيد مبارك", 40, "Baloo", rtl=True, sw=1.4)
    g += outlined_text(100, 126, "Eid Mubarak", 24, "Nunito", sw=1.1, weight=900)
    # gifts
    def gift(x, y, w, h):
        return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="2" fill="#fff" stroke="{INK}" stroke-width="{SW}"/>'
                f'<rect x="{x-3}" y="{y-8}" width="{w+6}" height="9" rx="2" fill="#fff" stroke="{INK}" stroke-width="{SW}"/>'
                f'<path d="M{x+w/2} {y-8}v{h+8}" stroke="{INK}" stroke-width="{SW}"/>'
                f'<path d="M{x+w/2} {y-8}c-4 -10 -16 -10 -12 -2 2 3 8 2 12 2zM{x+w/2} {y-8}c4 -10 16 -10 12 -2 -2 3 -8 2 -12 2z" fill="#fff" stroke="{INK}" stroke-width="{SW*0.8}"/>')
    g += gift(25, 190, 40, 40) + gift(80, 175, 44, 55) + gift(140, 200, 36, 30)
    # balloons
    for x, y in ((30, 150), (170, 150)):
        g += f'<ellipse cx="{x}" cy="{y}" rx="13" ry="16" fill="#fff" stroke="{INK}" stroke-width="{SW}"/><path d="M{x} {y+16}q-4 10 2 20" fill="none" stroke="{INK}" stroke-width="{SW*0.6}"/>'
    g += line_star(20, 25, 8) + line_star(180, 25, 8) + line_sparkle(100, 160, 6)
    return colour_page(ink, "Eid Mubarak", "عيد مبارك", g,
                       cap_en="Colour it on the last night of Ramadan and give it to someone you love.", cap_ar="لوّنها في آخر ليلة من رمضان وأهدها لمن تحب.")


def col_hex_window(ink):
    clip = '<clipPath id="win"><circle cx="100" cy="115" r="88"/></clipPath>'
    pat = pattern_path("star6", 220, 240, 17)
    g = (f'<defs>{clip}</defs><g clip-path="url(#win)"><path d="{pat}" fill="none" stroke="{INK}" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/></g>'
         f'<circle cx="100" cy="115" r="88" fill="none" stroke="{INK}" stroke-width="{SW*1.4}"/>'
         f'<circle cx="100" cy="115" r="94" fill="none" stroke="{INK}" stroke-width="{SW*0.7}"/>')
    g += line_star(20, 228, 9) + line_star(180, 228, 9) + line_sparkle(100, 232, 7)
    return colour_page(ink, "Star window", "نافذة النجوم", g,
                       cap_en="Six-pointed patterns like this decorate windows in old mosques.", cap_ar="تزيّن زخارف سداسية كهذه نوافذ المساجد القديمة.",
                       age_en="ages 7–12", age_ar="من 7 إلى 12 سنة")


# ------------------------------------------------------------------ puzzles
def puz_page(ink, t_en, t_ar, body, age_en, age_ar):
    return page(t_en, t_ar, body, sub_en=f"Puzzle · {age_en}", sub_ar=f"لغز · {age_ar}", ink=ink)


MAZES = {"easy": (7, 9, 11, 26), "hard": (16, 21, 7, 11)}


def maze_art(kind, cols, rows, cell):
    m = cell * 1.2
    W, H = cols * cell, rows * cell
    s = cell * 1.1
    start = lantern(0.5 * cell, -m - s * 0.95, s * 0.95, line=True, sw=max(cell * 0.06, 0.8), detail=False)
    goal = crescent(W + m * 0.55, (rows - 0.5) * cell, cell * 0.42, fill="#fff", stroke=INK, sw=max(cell * 0.06, 0.8))
    return start, goal


def puz_maze(ink, kind, solution=False):
    cols, rows, seed, cell = MAZES[kind]
    sw = cell * (0.16 if kind == "easy" else 0.13)
    # simple start/goal markers that sit inside the margin
    m = cell * 1.2
    W, H = cols * cell, rows * cell
    st = (f'<circle cx="{0.5*cell}" cy="{-m*0.55}" r="{cell*0.32}" fill="{GOLD}" stroke="{INK}" stroke-width="{sw*0.6}"/>')
    gl = star8(W + m * 0.55, (rows - .5) * cell, cell * 0.42, fill=GOLD, stroke=INK, sw=sw * 0.6)
    svg, path = maze_svg(cols, rows, seed, cell, sw, solution=solution, start_art=st, goal_art=gl)
    if solution:
        return svg
    if kind == "easy":
        t_en, t_ar = "Find the way to the star", "اعثر على الطريق إلى النجمة"
        i_en, i_ar = "Start at the gold circle and find your way to the star.", "ابدأ من الدائرة الذهبية وابحث عن طريقك إلى النجمة."
        age = ("ages 3–6", "من 3 إلى 6 سنوات")
    else:
        t_en, t_ar = "The night maze", "متاهة الليل"
        i_en, i_ar = "Find the one path from the gold circle (top) to the star (bottom right).", "اعثر على الطريق الوحيد من الدائرة الذهبية (في الأعلى) إلى النجمة (أسفل اليمين)."
        age = ("ages 7–12", "من 7 إلى 12 سنة")
    body = instr(i_en, i_ar) + f'<div class="svgfill" style="background:#fff;border-radius:5mm;padding:3mm">{svg}</div>'
    return puz_page(ink, t_en, t_ar, body, *age)


WS_EN_DIRS = [(1, 0), (0, 1), (1, 1)]
WS_AR_DIRS = [(-1, 0), (0, 1)]


def ws_grid_svg(grid, placed, rtl, solution, cell=10):
    n = len(grid)
    g = []
    if solution:
        for w, x, y, dx, dy in placed:
            ex, ey = x + dx * (len(w) - 1), y + dy * (len(w) - 1)
            g.append(f'<line x1="{(x+.5)*cell}" y1="{(y+.5)*cell}" x2="{(ex+.5)*cell}" y2="{(ey+.5)*cell}" stroke="{GOLD}" stroke-width="{cell*0.72}" stroke-linecap="round" opacity=".7"/>')
    for y in range(n):
        for x in range(n):
            fam = "Baloo" if rtl else "Nunito"
            g.append(f'<text x="{(x+.5)*cell}" y="{(y+.5)*cell + cell*0.26}" text-anchor="middle" font-family="{fam}" font-weight="700" font-size="{cell*0.62}" fill="{INK}">{grid[y][x]}</text>')
    g.append(f'<rect x="-2" y="-2" width="{n*cell+4}" height="{n*cell+4}" rx="4" fill="none" stroke="{INK}" stroke-width="1"/>')
    return f'<svg viewBox="-4 -4 {n*cell+8} {n*cell+8}" width="100%" height="100%" preserveAspectRatio="xMidYMid meet">{"".join(g)}</svg>'


def ws_en():
    return word_search(WS_EN, 13, 7, WS_EN_DIRS, EN_ALPHA)


def ws_ar():
    return word_search([w for w, _ in WS_AR], 10, 5, WS_AR_DIRS, AR_ALPHA)


def puz_ws_en(ink):
    grid, placed = ws_en()
    bank = "".join(f'<span class="en" style="font-weight:800;font-size:10.5pt;padding:1mm 2.5mm;border:0.3mm solid {INK};border-radius:2mm;background:#fff">{w}</span>' for w in WS_EN)
    body = (instr("Find the 14 words. They go across, down or diagonally.", "ابحث عن الكلمات الإنجليزية الأربع عشرة: أفقيًّا أو عموديًّا أو قطريًّا.") +
            f'<div class="svgfill">{ws_grid_svg(grid, placed, False, False)}</div>'
            f'<div style="display:flex;flex-wrap:wrap;gap:2mm;justify-content:center;margin-top:3mm">{bank}</div>')
    return puz_page(ink, "Ramadan word search", "ابحث عن الكلمات (بالإنجليزية)", body, "ages 7–12", "من 7 إلى 12 سنة")


def puz_ws_ar(ink):
    grid, placed = ws_ar()
    bank = "".join(f'<span style="display:inline-flex;flex-direction:column;align-items:center;padding:.8mm 3mm;border:0.3mm solid {INK};border-radius:2mm;background:#fff">'
                   f'<span class="ar" style="font-weight:800;font-size:13pt;line-height:1.2">{w}</span><span class="en" style="font-size:7.5pt;font-weight:700;opacity:.75">{e}</span></span>' for w, e in WS_AR)
    body = (instr("Find the 12 Arabic words. They read from right to left, or from top to bottom.",
                  "ابحث عن الكلمات الاثنتي عشرة. تُقرأ من اليمين إلى اليسار أو من الأعلى إلى الأسفل.") +
            f'<div class="svgfill">{ws_grid_svg(grid, placed, True, False)}</div>'
            f'<div style="display:flex;flex-wrap:wrap;gap:2mm;justify-content:center;margin-top:3mm;direction:rtl">{bank}</div>')
    return puz_page(ink, "Arabic word search", "ابحث عن الكلمات", body, "ages 7–12", "من 7 إلى 12 سنة")


COUNT_ITEMS = [("lantern", "فوانيس", "lanterns", 7), ("moon", "أقمار", "moons", 5), ("star", "نجوم", "stars", 9), ("gift", "هدايا", "gifts", 6)]


def count_scene():
    rnd = random.Random(42)
    placed = []
    items = []
    for name, _, _, n in COUNT_ITEMS:
        for _ in range(n):
            for _t in range(500):
                x, y = rnd.uniform(8, 172), rnd.uniform(8, 132)
                if all(math.hypot(x - a, y - b) > 22 for a, b in placed):
                    placed.append((x, y))
                    items.append((name, x, y, rnd.uniform(-15, 15)))
                    break
            else:
                raise RuntimeError("scene too crowded")
    return items


def puz_count(ink, solution=False):
    items = count_scene()
    g = "".join(f'<g transform="rotate({r:.0f} {x+10:.1f} {y+10:.1f})">{icon(n, x, y, 20, sw=1.5)}</g>' for n, x, y, r in items)
    svg = f'<svg viewBox="0 0 200 160" width="100%" height="100%" preserveAspectRatio="xMidYMid meet"><rect x="1" y="1" width="198" height="158" rx="8" fill="#fff" stroke="{INK}" stroke-width="1"/>{g}</svg>'
    if solution:
        return COUNT_ITEMS
    boxes = "".join(
        f'<div style="display:flex;flex-direction:column;align-items:center;gap:1.5mm"><div style="width:13mm;height:13mm">{icon_svg(n, sw=1.6)}</div>'
        f'{lab(a, e, 11, 8.5)}<div style="width:18mm;height:14mm;border:0.45mm solid {INK};border-radius:3mm;background:#fff"></div></div>' for n, a, e, _ in COUNT_ITEMS)
    body = (instr("How many can you find? Count each picture and write the number in its box.",
                  "كم واحدًا تجد؟ عُدّ كل صورة واكتب العدد في المربع.") +
            f'<div class="svgfill">{svg}</div><div style="display:flex;justify-content:space-around;margin-top:4mm">{boxes}</div>')
    return puz_page(ink, "Count and write", "عُدّ واكتب", body, "ages 3–6", "من 3 إلى 6 سنوات")


NEXT_ROWS = [["moon", "star", "moon", "star", "moon"], ["lantern", "lantern", "gift", "lantern", "lantern"],
             ["star", "moon", "moon", "star", "moon"], ["mosque", "heart", "book", "mosque", "heart"], ["sun", "moon", "star", "sun", "moon"]]
NEXT_ANS = ["star", "gift", "moon", "book", "star"]


def puz_next(ink):
    rows = ""
    for seq in NEXT_ROWS:
        cells = "".join(f'<div style="width:20mm;height:20mm;padding:2.5mm;border-radius:3mm;background:#fff;border:0.3mm solid #d9d3c2">{icon_svg(n, sw=1.6)}</div>' for n in seq)
        cells += f'<div style="width:20mm;height:20mm;border:0.6mm dashed {INK};border-radius:3mm;display:flex;align-items:center;justify-content:center;font-family:Nunito;font-weight:900;font-size:18pt;color:#b0adc4">?</div>'
        rows += f'<div style="display:flex;gap:3mm;justify-content:center;align-items:center;width:100%">{cells}</div>'
    body = (instr("Look at each row. What comes next? Draw it in the empty box.", "انظر إلى كل صف. ما الذي يأتي بعد ذلك؟ ارسمه في المربع الفارغ.") +
            f'<div style="flex:1;display:flex;flex-direction:column;justify-content:space-around;align-items:center">{rows}</div>')
    return puz_page(ink, "What comes next?", "ماذا يأتي بعد ذلك؟", body, "ages 3–6", "من 3 إلى 6 سنوات")


MATCH = [("lantern", "فانوس", "lantern"), ("moon", "هلال", "crescent"), ("cup", "كوب", "cup"), ("mosque", "مسجد", "mosque"), ("book", "كتاب", "book"), ("gift", "هدية", "gift")]
MATCH_EN_ORDER = [3, 0, 5, 1, 4, 2]   # english column shuffled (row -> item index)
MATCH_AR_ORDER = [2, 4, 0, 5, 3, 1]   # arabic column shuffled


def puz_match(ink):
    rows = ""
    for r in range(6):
        e = MATCH[MATCH_EN_ORDER[r]]
        a = MATCH[MATCH_AR_ORDER[r]]
        p = MATCH[r]
        rows += (f'<div class="en" style="display:flex;align-items:center;gap:2mm;font-size:15pt;font-weight:900">{e[2]}<span style="width:3mm;height:3mm;border-radius:50%;background:{INK};margin-left:auto"></span></div>'
                 f'<div style="display:flex;align-items:center;justify-content:center;gap:3mm"><span style="width:3mm;height:3mm;border-radius:50%;background:{INK}"></span>'
                 f'<div style="width:22mm;height:22mm;padding:3mm;border-radius:50%;background:#fff;border:0.4mm solid {INK}">{icon_svg(p[0], sw=1.6)}</div>'
                 f'<span style="width:3mm;height:3mm;border-radius:50%;background:{INK}"></span></div>'
                 f'<div class="ar" style="display:flex;align-items:center;gap:2mm;font-size:20pt;font-weight:800">{a[1]}<span style="width:3mm;height:3mm;border-radius:50%;background:{INK};margin-right:auto"></span></div>')
    grid = f'<div style="flex:1;display:grid;grid-template-columns:1fr 1.2fr 1fr;grid-template-rows:repeat(6,minmax(0,1fr));align-items:center;gap:0 14mm;padding:0 4mm">{rows}</div>'
    body = instr("Draw a line from each picture to its English word and to its Arabic word.",
                 "صِل كل صورة بكلمتها الإنجليزية وبكلمتها العربية.") + grid
    return puz_page(ink, "Match the words", "صِل الكلمات", body, "ages 5–8", "من 5 إلى 8 سنوات")


QUIZ = [
    ("Which month comes just before Ramadan?", "ما الشهر الذي يأتي قبل رمضان مباشرة؟", [("Sha'ban", "شعبان"), ("Rajab", "رجب"), ("Shawwal", "شوال")], 0),
    ("What do we call the meal before dawn?", "ماذا نسمّي الوجبة التي قبل الفجر؟", [("Iftar", "الإفطار"), ("Suhoor", "السحور"), ("Lunch", "الغداء")], 1),
    ("In which month was the Quran first sent down?", "في أي شهر بدأ نزول القرآن؟", [("Muharram", "محرّم"), ("Ramadan", "رمضان"), ("Dhul Hijjah", "ذو الحجة")], 1),
    ("How many days can Ramadan have?", "كم يومًا يكون شهر رمضان؟", [("28 or 29", "28 أو 29"), ("29 or 30", "29 أو 30"), ("31", "31")], 1),
    ("Which night is better than a thousand months?", "ما الليلة التي هي خير من ألف شهر؟", [("Laylat al-Qadr", "ليلة القدر"), ("The first night", "أول ليلة"), ("Eid night", "ليلة العيد")], 0),
    ("Ramadan is which month of the Islamic year?", "رمضان هو الشهر الهجري رقم…", [("7th", "السابع"), ("9th", "التاسع"), ("12th", "الثاني عشر")], 1),
    ("What is the extra night prayer in Ramadan called?", "ما اسم صلاة الليل في رمضان؟", [("Taraweeh", "التراويح"), ("Duha", "الضحى"), ("Jumu'ah", "الجمعة")], 0),
    ("What charity is given before the Eid prayer?", "ما الصدقة التي تُخرج قبل صلاة العيد؟", [("Zakat al-Fitr", "زكاة الفطر"), ("A gift card", "بطاقة هدية"), ("Eidiya", "العيدية")], 0),
    ("What do we celebrate when Ramadan ends?", "بماذا نحتفل عندما ينتهي رمضان؟", [("Eid al-Adha", "عيد الأضحى"), ("Eid al-Fitr", "عيد الفطر"), ("New Year", "رأس السنة")], 1),
    ("What do we often break our fast with?", "على ماذا نفطر غالبًا؟", [("Dates and water", "التمر والماء"), ("Cake", "الكعكة"), ("Ice cream", "المثلّجات")], 0),
]


def puz_quiz(ink):
    qs = ""
    for i, (en, ar, opts, _) in enumerate(QUIZ):
        o = "".join(f'<div style="display:flex;align-items:center;gap:1.5mm;flex:1"><span style="flex:none;width:4.5mm;height:4.5mm;border:0.35mm solid {INK};border-radius:50%"></span>'
                    f'<span class="en" style="font-size:9pt;font-weight:700">{oe}</span><span class="ar" style="font-size:10.5pt;font-weight:600;margin-right:auto">{oa}</span></div>' for oe, oa in opts)
        qs += (f'<div style="padding:1.6mm 0;border-bottom:0.25mm dotted #bdb8a8">'
               f'<div style="display:flex;justify-content:space-between;gap:4mm;align-items:baseline"><span class="en" style="font-size:10pt;font-weight:900"><span style="color:{GOLD_DK}">{i+1}.</span> {en}</span>'
               f'<span class="ar" style="font-size:11.5pt;font-weight:700">{ar}</span></div>'
               f'<div style="display:flex;gap:4mm;margin-top:1mm">{o}</div></div>')
    body = instr("Colour the circle next to the right answer. Answers are on the answer pages.", "لوّن الدائرة بجانب الإجابة الصحيحة. الإجابات في صفحات الحلول.") + f'<div style="flex:1;display:flex;flex-direction:column;justify-content:space-between">{qs}</div>'
    return puz_page(ink, "Ramadan quiz", "مسابقة رمضان", body, "ages 7–12", "من 7 إلى 12 سنة")


def answers1(ink):
    ez = puz_maze(ink, "easy", solution=True)
    hd = puz_maze(ink, "hard", solution=True)
    g_en, p_en = ws_en()
    g_ar, p_ar = ws_ar()
    def box(t_en, t_ar, svg):
        return (f'<div style="display:flex;flex-direction:column;min-height:0;background:#fff;border-radius:4mm;padding:2.5mm;border:0.3mm solid #ddd">'
                f'<div class="bi" style="margin-bottom:1mm"><span class="en" style="font-weight:900;font-size:9.5pt">{t_en}</span><span class="ar" style="font-weight:800;font-size:10.5pt">{t_ar}</span></div>'
                f'<div class="svgfill">{svg}</div></div>')
    grid = (f'<div style="flex:1;min-height:0;display:grid;grid-template-columns:1fr 1fr;grid-template-rows:1fr 1fr;gap:4mm">'
            f'{box("Find the way to the star", "الطريق إلى النجمة", ez)}{box("The night maze", "متاهة الليل", hd)}'
            f'{box("Ramadan word search", "الكلمات الإنجليزية", ws_grid_svg(g_en, p_en, False, True))}{box("Arabic word search", "الكلمات العربية", ws_grid_svg(g_ar, p_ar, True, True))}</div>')
    return page("Answers", "الحلول", grid, sub_en="Mazes and word searches", sub_ar="المتاهات والبحث عن الكلمات", ink=ink)


def answers2(ink):
    cnt = "".join(f'<div style="display:flex;align-items:center;gap:2mm"><div style="width:8mm;height:8mm">{icon_svg(n)}</div><b class="en" style="font-size:13pt">{k}</b><span class="en" style="font-size:9pt">{e}</span><span class="ar" style="font-size:10.5pt">{a}</span></div>' for n, a, e, k in COUNT_ITEMS)
    nxt = "".join(f'<div style="display:flex;align-items:center;gap:2mm"><span class="en" style="font-weight:900">{i+1}.</span><div style="width:8mm;height:8mm">{icon_svg(n)}</div></div>' for i, n in enumerate(NEXT_ANS))
    match = "".join(f'<div style="display:flex;align-items:center;gap:2mm"><div style="width:8mm;height:8mm">{icon_svg(n)}</div><span class="en" style="font-weight:800">{e}</span><span class="ar" style="font-weight:800;font-size:12pt">{a}</span></div>' for n, a, e in MATCH)
    quiz = "".join(f'<div style="display:flex;gap:2mm;align-items:baseline"><b class="en" style="color:{GOLD_DK}">{i+1}.</b><span class="en" style="font-weight:800">{o[c][0]}</span><span class="ar" style="font-weight:700;font-size:11pt">{o[c][1]}</span></div>' for i, (_, _, o, c) in enumerate(QUIZ))
    def sec(t_en, t_ar, inner, cols=2):
        return (f'<div style="background:#fff;border-radius:4mm;padding:3mm 4mm;border:0.3mm solid #ddd;margin-bottom:4mm">'
                f'<div class="bi" style="margin-bottom:2mm"><span class="en" style="font-weight:900;font-size:11pt">{t_en}</span><span class="ar" style="font-weight:800;font-size:12pt">{t_ar}</span></div>'
                f'<div style="display:grid;grid-template-columns:repeat({cols},1fr);gap:2mm 6mm">{inner}</div></div>')
    body = (sec("Count and write", "عُدّ واكتب", cnt, 4) + sec("What comes next?", "ماذا يأتي بعد ذلك؟", nxt, 5) +
            sec("Match the words", "صِل الكلمات", match, 3) + sec("Ramadan quiz", "مسابقة رمضان", quiz, 2))
    return page("Answers", "الحلول", body, sub_en="Counting, patterns, matching, quiz", sub_ar="العدّ والأنماط والتوصيل والمسابقة", ink=ink)


# ------------------------------------------------------------------ Eid
def certificate(ink):
    acc = GOLD if not ink else INK
    border = pattern_svg("star8sq", 400, 560, 34, stroke=acc, sw=1.3, opacity=(0.55 if not ink else 0.25), bg=(NIGHT if not ink else "#fff"))
    inner = f"""
<div style="position:absolute;inset:0">{border}</div>
<div style="position:absolute;inset:14mm;background:#fff;border-radius:6mm;border:0.8mm solid {acc};display:flex;flex-direction:column;align-items:center;justify-content:space-between;padding:12mm 14mm;text-align:center">
  <svg viewBox="0 0 120 60" style="width:60mm;height:30mm">{crescent(42,30,22,fill=(GOLD if not ink else "#fff"),stroke=INK,sw=1.2,tilt=-30)}{star8(84,30,20,fill=(GOLD if not ink else "#fff"),stroke=INK,sw=1.2)}</svg>
  <div>
    <div class="ar" style="font-size:34pt;font-weight:800;color:{NIGHT};line-height:1.2">شهادة نجم رمضان</div>
    <div class="en" style="font-size:22pt;font-weight:900;color:{NIGHT}">Ramadan Star Certificate</div>
  </div>
  <div style="width:100%">
    <div class="bi"><span class="en" style="font-size:11pt;font-weight:700">This certificate is proudly given to</span><span class="ar" style="font-size:13pt;font-weight:600">تُمنح هذه الشهادة بكل فخر إلى</span></div>
    <div style="height:18mm;border-bottom:0.5mm solid {INK};margin:0 10mm"></div>
  </div>
  <div style="width:100%;display:flex;justify-content:space-between;gap:10mm">
    <div class="en" style="flex:1;text-align:left;font-size:11pt;line-height:1.45">for fasting, praying, being kind and doing good deeds all through Ramadan.</div>
    <div class="ar" style="flex:1;text-align:right;font-size:13pt;line-height:1.6">تقديرًا لصيامٍ وصلاةٍ ولطفٍ وأعمالٍ طيبةٍ طوال شهر رمضان.</div>
  </div>
  <div style="width:100%;display:flex;justify-content:space-between;gap:16mm">
    <div style="flex:1"><div style="border-bottom:0.4mm solid {INK};height:12mm"></div><div class="bi" style="margin-top:1mm"><span class="en" style="font-size:11pt;font-weight:700">Signed</span><span class="ar" style="font-size:12pt;font-weight:700">التوقيع</span></div></div>
    <div style="flex:1"><div style="border-bottom:0.4mm solid {INK};height:12mm"></div><div class="bi" style="margin-top:1mm"><span class="en" style="font-size:11pt;font-weight:700">Date</span><span class="ar" style="font-size:12pt;font-weight:700">التاريخ</span></div></div>
  </div>
</div>"""
    return page("", "", inner, ink=ink, bare=True, style="padding:0")


def eid_cards(ink):
    def card(variant):
        bg = (NIGHT if variant == 0 else TEAL) if not ink else "#fff"
        acc = GOLD if not ink else INK
        txt = CREAM if not ink else INK
        pat = pattern_svg("star8sq" if variant == 0 else "star6", 300, 200, 26 if variant == 0 else 18, stroke=acc, sw=1, opacity=(0.35 if not ink else 0.1))
        art = (f'{lantern(60, 6, 90, line=ink, sw=(1.3 if ink else None), glow=not ink)}' if variant == 0 else
               f'{crescent(60, 48, 30, fill=("#fff" if ink else GOLD), stroke=(INK if ink else "none"), sw=1.2, tilt=-30)}{sparkle(96,22,7,fill=("#fff" if ink else CREAM))}{star8(25,80,7,fill=("#fff" if ink else CREAM))}')
        front = (f'<div style="flex:1;position:relative;background:{bg};border-radius:4mm 0 0 4mm;overflow:hidden;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:4mm">'
                 f'<div style="position:absolute;inset:0">{pat}</div>'
                 f'<svg viewBox="0 0 120 100" style="position:relative;width:46mm;height:38mm">{art}</svg>'
                 f'<div class="ar" style="position:relative;font-size:24pt;font-weight:800;color:{acc};line-height:1.25">عيد مبارك</div>'
                 f'<div class="en" style="position:relative;font-size:14pt;font-weight:900;color:{txt}">Eid Mubarak</div></div>')
        inside = (f'<div style="flex:1;background:#fff;border-radius:0 4mm 4mm 0;padding:6mm;display:flex;flex-direction:column;justify-content:space-between">'
                  f'<div class="bi"><span class="en" style="font-size:10pt;font-weight:800">To</span><span class="ar" style="font-size:11.5pt;font-weight:700">إلى</span></div>'
                  f'<div style="flex:1;display:flex;flex-direction:column;justify-content:space-evenly">' + "".join('<div style="border-bottom:0.3mm solid #c9c4b5;height:7mm"></div>' for _ in range(4)) + '</div>'
                  f'<div class="ar" style="text-align:center;font-size:11pt;color:{TEAL}">تقبّل الله منا ومنكم</div>'
                  f'<div class="en" style="text-align:center;font-size:8.5pt;color:{TEAL};margin-bottom:2mm">May Allah accept from us and from you</div>'
                  f'<div class="bi"><span class="en" style="font-size:10pt;font-weight:800">From</span><span class="ar" style="font-size:11.5pt;font-weight:700">من</span></div></div>')
        return (f'<div class="cut" style="flex:1;display:flex;border-radius:4mm;position:relative;min-height:0">{front}'
                f'<div style="width:0;border-left:0.7mm solid {CORAL}"></div>{inside}</div>')
    body = (instr("Cut out each card and fold it in half along the red line, printed side out. The picture becomes the front and your message goes on the back.",
                  "قصّ كل بطاقة واطوها نصفين على الخط الأحمر بحيث يكون الوجه المطبوع للخارج، فتصبح الصورة في الأمام ورسالتك في الخلف.") +
            f'<div style="flex:1;display:flex;flex-direction:column;gap:6mm;min-height:0">{card(0)}{card(1)}</div>')
    return page("Eid cards", "بطاقات العيد", body, sub_en="Cut, fold and give", sub_ar="قصّ واطوِ وأهدِ", ink=ink)


def envelopes(ink):
    """One Eidiya envelope net sized for a banknote folded in half (front 120 x 80 mm)."""
    x, y, w, h = 33, 55, 120, 80      # mm, inside a 186 x 200 mm drawing
    fl, top, bot = 26, 50, 56
    g = []
    flaps = [
        f"M{x} {y}L{x+w*0.1} {y-top}Q{x+w/2} {y-top-5} {x+w*0.9} {y-top}L{x+w} {y}",
        f"M{x} {y+h}L{x+w*0.06} {y+h+bot}H{x+w*0.94}L{x+w} {y+h}",
        f"M{x} {y}L{x-fl} {y+h*0.12}V{y+h*0.88}L{x} {y+h}",
        f"M{x+w} {y}L{x+w+fl} {y+h*0.12}V{y+h*0.88}L{x+w} {y+h}",
    ]
    pat = pattern_path("star8sq", w, h, 16)
    g.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{SAND if not ink else "#fff"}"/>')
    g.append(f'<g transform="translate({x} {y})"><clipPath id="envc"><rect width="{w}" height="{h}"/></clipPath><path clip-path="url(#envc)" d="{pat}" fill="none" stroke="{GOLD_DK if not ink else INK}" stroke-width=".35" opacity="{'.35' if not ink else '.12'}"/></g>')
    for fp in flaps:
        g.append(f'<path d="{fp}" fill="#fff" stroke="#8f8ca6" stroke-width=".5" stroke-dasharray="2.2 1.6"/>')
    g.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="none" stroke="{CORAL}" stroke-width=".6"/>')
    cx, cy = x + w / 2, y + h / 2
    g.append(f'<rect x="{cx-38}" y="{cy-27}" width="76" height="54" rx="5" fill="#fff" stroke="{INK}" stroke-width=".5"/>')
    g.append(crescent(cx - 9, cy - 12, 8, fill=(GOLD if not ink else "#fff"), stroke=INK, sw=.5, tilt=-30))
    g.append(star8(cx + 10, cy - 13, 5.5, fill=(GOLD if not ink else "#fff"), stroke=INK, sw=.5))
    g.append(f'<text x="{cx}" y="{cy+8}" text-anchor="middle" font-family="Baloo" font-weight="800" font-size="11" direction="rtl" fill="{INK}">عيديّتك</text>')
    g.append(f'<text x="{cx}" y="{cy+16}" text-anchor="middle" font-family="Nunito" font-weight="900" font-size="6" fill="{INK}">Your Eidiya</text>')
    g.append(f'<line x1="{cx-24}" y1="{cy+23}" x2="{cx+24}" y2="{cy+23}" stroke="{INK}" stroke-width=".3"/>')
    g.append(f'<text x="{cx-30}" y="{cy+23}" text-anchor="end" font-family="Nunito" font-weight="800" font-size="3.6" fill="{INK}">To</text>')
    g.append(f'<text x="{cx+27}" y="{cy+23}" text-anchor="end" font-family="Baloo" font-weight="800" font-size="4.2" direction="rtl" fill="{INK}">إلى</text>')
    # flap labels
    g.append(f'<text x="{cx}" y="{y-top/2}" text-anchor="middle" font-family="Nunito" font-weight="700" font-size="3.6" fill="#8f8ca6">fold down last</text>')
    g.append(f'<text x="{cx}" y="{y-top/2+6}" text-anchor="middle" font-family="Baloo" font-weight="700" font-size="4.2" direction="rtl" fill="#8f8ca6">يُطوى أخيرًا</text>')
    g.append(f'<text x="{cx}" y="{y+h+bot/2}" text-anchor="middle" font-family="Nunito" font-weight="700" font-size="3.6" fill="#8f8ca6">glue here</text>')
    g.append(f'<text x="{cx}" y="{y+h+bot/2+6}" text-anchor="middle" font-family="Baloo" font-weight="700" font-size="4.2" direction="rtl" fill="#8f8ca6">ضع الصمغ هنا</text>')
    svg = f'<svg viewBox="0 0 186 200" width="100%" height="100%" preserveAspectRatio="xMidYMid meet">{"".join(g)}</svg>'
    legend = (f'<div style="display:flex;justify-content:center;gap:10mm;margin-top:2mm">'
              f'<span style="display:flex;align-items:center;gap:2mm"><span style="width:10mm;border-top:0.4mm dashed #8f8ca6"></span><span class="en" style="font-size:9pt">Cut</span><span class="ar" style="font-size:10pt">قصّ</span></span>'
              f'<span style="display:flex;align-items:center;gap:2mm"><span style="width:10mm;border-top:0.5mm solid {CORAL}"></span><span class="en" style="font-size:9pt">Fold</span><span class="ar" style="font-size:10pt">اطوِ</span></span></div>')
    body = (instr("Cut along the grey dashed lines and fold the flaps along the red lines. Fold in the sides, glue the bottom flap over them, then fold a banknote in half and slip it inside. Print as many as you need.",
                  "قصّ على الخطوط الرمادية المتقطّعة، واطوِ الأطراف على الخطوط الحمراء. اطوِ الجانبين أولًا ثم ألصق الطرف السفلي فوقهما، واطوِ الورقة النقدية نصفين وضعها في الداخل. اطبع ما تحتاجه من نسخ.") +
            f'<div class="svgfill">{svg}</div>{legend}')
    return page("Eidiya envelope", "ظرف العيدية", body, sub_en="Cut, fold and glue · use thick paper", sub_ar="قصّ واطوِ وألصق · ورق سميك", ink=ink)


def bunting(ink, items, t_sub_en, t_sub_ar, rtl=False):
    """6 pennants per page. items: list of (text, kind) kind in {'en','ar','star'}"""
    fills = [NIGHT, TEAL, CORAL, GOLD, NIGHT2, TEAL] if not ink else ["#fff"] * 6
    pens = ""
    for i, (t, kind) in enumerate(items):
        fc = fills[i % len(fills)]
        tc = (CREAM if fc not in (GOLD,) else INK) if not ink else "#fff"
        stroke = "none" if not ink else INK
        pat = pattern_path("star8sq", 100, 130, 22)
        if kind == "star":
            content = star8(50, 52, 22, fill=(GOLD if fc != GOLD else CREAM) if not ink else "#fff", stroke=(INK if ink else "none"), sw=1.2)
        else:
            fam = "Baloo" if kind == "ar" else "Nunito"
            sz = 54 if kind == "ar" else 50
            yy = 72 if kind == "ar" else 66
            content = (f'<text x="50" y="{yy}" text-anchor="middle" font-family="{fam}" font-weight="900" font-size="{sz}" fill="{tc}" '
                       f'stroke="{INK if ink else "none"}" stroke-width="{1.5 if ink else 0}">{t}</text>')
        pens += (f'<div class="cutp" style="display:flex;align-items:center;justify-content:center">'
                 f'<svg viewBox="-2 -14 104 148" style="width:100%;height:100%">'
                 f'<defs><clipPath id="pc{i}{kind}{t}"><path d="M0 0H100L50 130Z"/></clipPath></defs>'
                 f'<path d="M0 0H100L50 130Z" fill="{fc}" stroke="{stroke}" stroke-width="1"/>'
                 f'<g clip-path="url(#pc{i}{kind}{t})"><path d="{pat}" fill="none" stroke="{"#fff" if not ink else INK}" stroke-width=".8" opacity=".14"/></g>'
                 f'<path d="M-2 -10H102" stroke="{CORAL}" stroke-width="1.2"/><path d="M0 -10V0M100 -10V0" stroke="#8f8ca6" stroke-width="1" stroke-dasharray="3 2"/>'
                 f'<path d="M0 -10H100L100 0L50 130L0 0Z" fill="none" stroke="#8f8ca6" stroke-width="1" stroke-dasharray="3 2"/>'
                 f'<circle cx="12" cy="-5" r="0" />{content}</svg></div>')
    grid = f'<div style="flex:1;min-height:0;display:grid;grid-template-columns:repeat(3,1fr);grid-template-rows:repeat(2,minmax(0,1fr));gap:4mm 6mm">{pens}</div>'
    if rtl:
        body = instr("Cut out the flags and fold the top strip over a string. Arabic reads from right to left, so hang the first flag (the letter ayn) on the far right.",
                     "قصّ الرايات واطوِ الشريط العلوي على خيط، ثم علّقها من اليمين إلى اليسار بدءًا بحرف العين، ونجمة بين الكلمتين.") + grid
    else:
        body = instr("Cut out the flags, fold the top strip over a string along the red line, and tape it closed. Hang them left to right: EID ★ MUBARAK",
                     "قصّ الرايات، واطوِ الشريط العلوي على خيط عند الخط الأحمر، ثم ثبّته بشريط لاصق.") + grid
    return page("Eid bunting", "زينة العيد", body, sub_en=t_sub_en, sub_ar=t_sub_ar, ink=ink)


def bunting_pages(ink):
    en = [(c, "en") for c in "EID"] + [("", "star")] + [(c, "en") for c in "MUBARAK"] + [("", "star")]
    ar = [(c, "ar") for c in ["ع", "ي", "د"]] + [("", "star")] + [(c, "ar") for c in ["م", "ب", "ا", "ر", "ك"]] + [("", "star"), ("", "star"), ("", "star")]  # 3 spare stars for the ends
    return [bunting(ink, en[0:6], "EID MUBARAK · flags 1–6", "بالإنجليزية · الرايات 1–6"),
            bunting(ink, en[6:12], "EID MUBARAK · flags 7–12", "بالإنجليزية · الرايات 7–12"),
            bunting(ink, ar[0:6], "Arabic letters · flags 1–6", "عيد مبارك · الرايات 1–6", rtl=True),
            bunting(ink, ar[6:12], "Arabic letters · flags 7–12", "عيد مبارك · الرايات 7–12", rtl=True)]
