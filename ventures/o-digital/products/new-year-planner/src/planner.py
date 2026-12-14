"""Fresh Start 2027: printable planner and habit-tracker pack.

python3 planner.py            -> ../dist/ (Letter US Sunday-start, A4 UK Monday-start; colour + ink-saver; free sample)
python3 planner.py Letter:0   -> one build

Every dated page is generated from Python's calendar module and re-checked by verify_dates().
"""
import calendar, datetime, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "fonts")
YEAR = 2027
SIZES = {"Letter": (215.9, 279.4), "A4": (210, 297)}

# palette
PAPER, INK, MUTED = "#FBF8F3", "#2E2B28", "#8A847C"
SAGE, SAGE_LT, CLAY, CLAY_LT, SAND, LINE = "#7E9C8C", "#DCE7E0", "#C9785A", "#F3DDD3", "#EFE7DC", "#D9D1C6"


class Ctx:
    def __init__(self, size, ink):
        self.size, self.ink = size, ink
        self.us = size == "Letter"
        self.first = 6 if self.us else 0  # Sunday or Monday start

    def s(self, us, uk):
        return us if self.us else uk

    # colours that collapse to outline-only in ink-saver
    def fill(self, c):
        return "#fff" if self.ink else c

    @property
    def paper(self):
        return "#fff" if self.ink else PAPER

    def weekdays(self, n=1):
        names = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        order = [6, 0, 1, 2, 3, 4, 5] if self.first == 6 else list(range(7))
        return [names[i][:n] if n < 3 else names[i] for i in order]


def css(c):
    w, h = SIZES[c.size]
    return f"""
@font-face {{ font-family: 'Fraunces'; src: url('file://{FONTS}/Fraunces.ttf'); font-weight: 100 900; }}
@font-face {{ font-family: 'Inter'; src: url('file://{FONTS}/Inter.ttf'); font-weight: 100 900; }}
@font-face {{ font-family: 'Caveat'; src: url('file://{FONTS}/Caveat.ttf'); font-weight: 400 700; }}
@page {{ size: {c.size}; margin: 0; }}
* {{ box-sizing: border-box; margin: 0; padding: 0; }}
html, body {{ background: #999; }}
body {{ font-family: 'Inter', sans-serif; color: {INK}; font-size: 9.5pt; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
.page {{ width: {w}mm; height: {h}mm; position: relative; overflow: hidden; background: {c.paper}; display: flex; flex-direction: column;
         padding: 14mm 14mm 10mm; break-after: page; page-break-after: always; }}
.page:last-child {{ break-after: auto; }}
.hd {{ flex: none; display: flex; align-items: flex-end; justify-content: space-between; border-bottom: 0.35mm solid {INK}; padding-bottom: 2.5mm; margin-bottom: 5mm; }}
.eyebrow {{ font-size: 7pt; letter-spacing: .22em; text-transform: uppercase; color: {SAGE if not c.ink else MUTED}; font-weight: 700; margin-bottom: 1mm; }}
.title {{ font-family: 'Fraunces'; font-weight: 600; font-size: 25pt; line-height: 1; letter-spacing: -.01em; }}
.hd .side {{ font-size: 8pt; color: {MUTED}; text-align: right; max-width: 70mm; line-height: 1.35; }}
.bd {{ flex: 1; min-height: 0; display: flex; flex-direction: column; }}
.ft {{ flex: none; display: flex; justify-content: space-between; font-size: 7pt; color: {MUTED}; margin-top: 4mm; letter-spacing: .04em; }}
.lbl {{ font-size: 7pt; letter-spacing: .16em; text-transform: uppercase; font-weight: 700; color: {MUTED}; }}
.serif {{ font-family: 'Fraunces'; }}
.hand {{ font-family: 'Caveat'; }}
.box {{ border: 0.3mm solid {LINE}; border-radius: 3mm; padding: 3mm 3.5mm; display: flex; flex-direction: column; min-height: 0; background: {c.fill('#fff')}; }}
.lines {{ flex: 1; min-height: 0; display: flex; flex-direction: column; }}
.lines > div {{ flex: 1; border-bottom: 0.25mm solid {LINE}; min-height: 0; }}
.dot {{ width: 3.2mm; height: 3.2mm; border: 0.3mm solid {MUTED}; border-radius: 50%; display: inline-block; flex: none; }}
.chk {{ width: 3.2mm; height: 3.2mm; border: 0.3mm solid {MUTED}; border-radius: .7mm; display: inline-block; flex: none; }}
.g {{ display: grid; min-height: 0; }}
.note {{ font-size: 8pt; color: {MUTED}; line-height: 1.4; }}
"""


def lines(n):
    return '<div class="lines">' + "<div></div>" * n + "</div>"


def box(label, inner, style=""):
    return f'<div class="box" style="{style}"><div class="lbl" style="margin-bottom:1.5mm">{label}</div>{inner}</div>'


def page(c, eyebrow, title, body, side=""):
    return (f'<section class="page"><div class="hd"><div><div class="eyebrow">{eyebrow}</div><div class="title">{title}</div></div>'
            f'<div class="side">{side}</div></div><div class="bd">{body}</div>'
            f'<div class="ft"><span>FRESH START · {YEAR} PLANNER</span><span>%%PN%%</span></div></section>')


# ------------------------------------------------------------------ pages
def cover(c, sample=False):
    pat = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{SAGE if not c.ink else LINE}" stroke-width="0.6" opacity="{o}"/>'
                  for x, y, r, o in [(160, 40, 60, .5), (160, 40, 80, .35), (160, 40, 100, .25), (160, 40, 120, .15), (160, 40, 140, .1)])
    sun = f'<circle cx="160" cy="40" r="34" fill="{c.fill(CLAY_LT)}" stroke="{CLAY if not c.ink else INK}" stroke-width="0.8"/>'
    sub = ("FREE SAMPLE · the 66-day habit builder and January from the full planner" if sample else
           c.s("Goals · Calendar · Habits · Budget · Savings · Weekly and daily pages", "Goals · Calendar · Habits · Budget · Savings · Weekly and daily pages"))
    return f"""<section class="page" style="padding:0">
<svg viewBox="0 0 200 260" preserveAspectRatio="xMaxYMin slice" style="position:absolute;inset:0;width:100%;height:100%">{pat}{sun}</svg>
<div style="position:relative;display:flex;flex-direction:column;height:100%;padding:26mm 20mm 18mm">
  <div class="eyebrow" style="font-size:9pt">Planner &amp; habit tracker</div>
  <div class="serif" style="font-size:64pt;font-weight:600;line-height:.95;letter-spacing:-.02em;margin-top:4mm">Fresh<br>Start</div>
  <div class="serif" style="font-size:96pt;font-weight:300;line-height:1;color:{CLAY if not c.ink else INK};margin-top:2mm">{YEAR}</div>
  <div style="margin-top:auto;border-top:0.35mm solid {INK};padding-top:4mm;display:flex;justify-content:space-between;align-items:flex-end;gap:10mm">
    <div style="font-size:10pt;line-height:1.5;max-width:125mm">{sub}</div>
    <div class="lbl" style="text-align:right">{c.s("US Letter · weeks start Sunday", "A4 · weeks start Monday")}</div>
  </div>
</div></section>"""


def how_to(c, toc):
    steps = [("Set the year", "Start with Year goals and your word of the year. Keep it to three goals."),
             ("Break goals down", "Use a Goal steps page for each goal. Write the very first step, small enough to do this week."),
             ("Pick one habit", "Start one habit at a time on the 66-day builder. Add a second only when the first feels easy."),
             ("Plan the money", "Fill in the monthly budget and bills on the 1st. Choose a savings challenge if you want one."),
             ("Plan the week", "Every weekend, fill in the weekly page. Use the daily page on busy days."),
             ("Look back", "Do the quarterly review in March, June, September and December, then the year review.")]
    st = "".join(f'<div style="display:flex;gap:4mm"><div class="serif" style="font-size:22pt;font-weight:600;color:{CLAY if not c.ink else INK};width:9mm;line-height:1">{i+1}</div>'
                 f'<div><div style="font-weight:700;font-size:11pt;margin-bottom:.8mm">{t}</div><div class="note" style="font-size:9.5pt;line-height:1.45">{d}</div></div></div>' for i, (t, d) in enumerate(steps))
    rows = "".join(f'<div style="display:flex;align-items:center;gap:2mm;flex:1;font-size:10pt;border-bottom:0.25mm dotted {LINE}"><span>{t}</span>'
                   f'<span style="flex:1"></span><span class="serif" style="font-weight:600">{n}</span></div>' for n, t in toc)
    tips = (f'<div class="note" style="margin-top:3mm;line-height:1.5"><b style="color:{INK}">Printing.</b> Print at actual size. '
            f'{c.s("This file is US Letter with Sunday-start weeks; the A4 file has Monday-start weeks.", "This file is A4 with Monday-start weeks; the US Letter file has Sunday-start weeks.")} '
            f'The ink-saver file has the same pages with no background {c.s('color', 'colour')}. Print the undated pages (goal steps, habit trackers, 66-day builder, budget, no-spend month, weekly and daily pages, notes) as many times as you need.</div>')
    body = f'<div style="display:flex;gap:9mm;flex:1;min-height:0"><div style="flex:1;display:flex;flex-direction:column;justify-content:space-between">{st}{tips}</div><div style="flex:1;display:flex;flex-direction:column"><div class="lbl" style="margin-bottom:1mm">Contents</div>{rows}</div></div>'
    return page(c, "Start here", "How to use this planner", body)


def why66(c):
    body = f"""<div style="display:flex;gap:9mm;flex:1;min-height:0">
<div style="flex:1.1;font-size:10pt;line-height:1.6">
<p class="serif" style="font-size:15pt;line-height:1.35;margin-bottom:4mm">You may have heard that a habit takes 21 days. One well-known study found it took longer: on average about <b>66 days</b> before a new daily habit felt automatic.</p>
<p style="margin-bottom:3mm">In the study, run at University College London and published in 2009, volunteers each chose one healthy habit, like drinking water with lunch or a short walk, and recorded every day how automatic it felt. It took different people very different lengths of time, and missing one day did not undo their progress.</p>
<p style="margin-bottom:3mm">So this planner gives a habit 66 days, and a missed day is just a blank circle. Keep going the next day.</p>
<p class="note">Source: Lally and colleagues, University College London, European Journal of Social Psychology, 2009. The 66 days is an average from one study, not a rule. Your habit may take less time or more.</p>
</div>
<div style="flex:.9;display:flex;flex-direction:column;gap:4mm">
{box("Make it easy to start", '<div class="note" style="font-size:9pt;line-height:1.5">Tie the new habit to something you already do every day: <i>after I pour my morning coffee, I will…</i></div>')}
{box("Make it small", '<div class="note" style="font-size:9pt;line-height:1.5">Two minutes of reading counts. You can grow it once it sticks.</div>')}
{box("Never miss twice", '<div class="note" style="font-size:9pt;line-height:1.5">One missed day is normal. Aim to get back to it the next day.</div>')}
{box("My first habit", lines(3), "flex:1")}
</div></div>"""
    return page(c, "Habits", "Why 66 days?", body)


def month_grid(c, m, cell_h=None, small=False):
    cal = calendar.Calendar(firstweekday=c.first)
    weeks = cal.monthdayscalendar(YEAR, m)
    wd = c.weekdays(1 if small else 3)
    head = "".join(f'<div style="text-align:center;font-size:{6 if small else 7.5}pt;font-weight:700;color:{MUTED};letter-spacing:.08em;padding-bottom:{.6 if small else 1.5}mm">{d.upper() if not small else d}</div>' for d in wd)
    cells = ""
    for wk in weeks:
        for i, d in enumerate(wk):
            if small:
                cells += f'<div style="text-align:center;font-size:6.5pt;line-height:1.55">{d or ""}</div>'
            else:
                bg = c.fill(SAND) if d == 0 else c.fill("#fff")
                cells += (f'<div style="border:0.25mm solid {LINE};margin:-0.125mm;background:{bg};padding:1.2mm 1.5mm" data-day="{d}">'
                          f'<span class="serif" style="font-weight:600;font-size:10pt">{d or ""}</span></div>')
    rows = f"auto repeat({len(weeks)},{'auto' if small else 'minmax(0,1fr)'})"
    return f'<div class="g" style="grid-template-columns:repeat(7,1fr);grid-template-rows:{rows};{"flex:1" if not small else ""}">{head}{cells}</div>'


def year_glance(c):
    months = "".join(f'<div><div class="serif" style="font-weight:600;font-size:10.5pt;margin-bottom:1mm;color:{CLAY if not c.ink else INK}">{calendar.month_name[m]}</div>{month_grid(c, m, small=True)}</div>'
                     for m in range(1, 13))
    body = (f'<div class="g" style="grid-template-columns:repeat(3,1fr);gap:6mm 9mm;margin-bottom:5mm">{months}</div>'
            f'{box("Dates to remember", lines(5), "flex:1")}')
    return page(c, f"{YEAR}", "The year at a glance", body, c.s("Weeks start on Sunday", "Weeks start on Monday"))


def year_goals(c):
    word = (f'<div class="box" style="align-items:center;justify-content:center;background:{c.fill(SAGE_LT)};border-color:{SAGE_LT if not c.ink else LINE};padding:5mm">'
            f'<div class="lbl">My word for {YEAR}</div><div style="width:70%;border-bottom:0.3mm solid {INK};height:13mm"></div></div>')
    goals = "".join(box(f"Goal {i}", f'<div style="display:flex;flex-direction:column;flex:1"><div style="height:9mm;border-bottom:0.3mm solid {INK}"></div>'
                                      f'<div class="note" style="margin:2mm 0 0">Why it matters to me</div>{lines(2)}<div class="note" style="margin-top:2mm">How I will know I have done it</div>{lines(2)}</div>', "flex:1")
                    for i in (1, 2, 3))
    side = f'<div style="display:flex;flex-direction:column;gap:4mm;flex:1">{box("I want more of", lines(4), "flex:1")}{box("I want less of", lines(4), "flex:1")}{box("Things I want to try", lines(4), "flex:1")}</div>'
    body = f'{word}<div style="display:flex;gap:5mm;flex:1;min-height:0;margin-top:5mm"><div style="flex:1.3;display:flex;flex-direction:column;gap:4mm">{goals}</div>{side}</div>'
    return page(c, "Goals", f"My {YEAR}", body, "Three goals are plenty. Write them as if they have already happened.")


def goal_steps(c):
    steps = "".join(f'<div style="display:grid;grid-template-columns:8mm 1fr 26mm 8mm;align-items:end;gap:3mm;flex:1;border-bottom:0.25mm solid {LINE};padding-bottom:1mm">'
                    f'<span class="serif" style="font-weight:600;color:{MUTED}">{i}</span><span></span><span class="note" style="border-left:0.25mm solid {LINE};padding-left:2mm">by</span><span class="chk"></span></div>' for i in range(1, 11))
    top = (f'<div style="display:flex;gap:5mm;margin-bottom:5mm">{box("The goal", "<div style=height:10mm></div>", "flex:2")}{box("Finish by", "<div style=height:10mm></div>", "flex:1")}</div>'
           f'<div style="display:flex;gap:5mm;margin-bottom:5mm">{box("What could get in the way", lines(3), "flex:1;height:30mm")}{box("What I will do then", lines(3), "flex:1;height:30mm")}</div>')
    body = top + box("Steps", f'<div style="display:flex;flex-direction:column;flex:1">{steps}</div>', "flex:1") + \
        f'<div style="display:flex;gap:5mm;margin-top:5mm">{box("My reward", "<div style=height:9mm></div>", "flex:1")}{box("Who can help", "<div style=height:9mm></div>", "flex:1")}</div>'
    return page(c, "Goals", "Goal steps", body, "Make step 1 small enough to do this week.")


def quarterly(c):
    q = "".join(f'<div class="lbl" style="padding:1mm 0">{x}</div>' for x in ["", "Jan–Mar", "Apr–Jun", "Jul–Sep", "Oct–Dec"])
    rows = ""
    for r in ["Goal 1", "Goal 2", "Goal 3", "Habits", "Money", "Health", "Relationships"]:
        rows += f'<div style="font-weight:700;font-size:8.5pt;padding:2mm 0;border-top:0.25mm solid {LINE}">{r}</div>' + "".join(
            f'<div style="border-top:0.25mm solid {LINE};border-left:0.25mm solid {LINE}"></div>' for _ in range(4))
    grid = f'<div class="g" style="grid-template-columns:26mm repeat(4,1fr);grid-template-rows:auto repeat(7,minmax(0,1fr));flex:1">{q}{rows}</div>'
    body = (box("Progress, one quarter per column (0–10 or a few words)", grid, "flex:1.3") +
            f'<div style="display:flex;gap:5mm;flex:1;margin-top:5mm">{box("What went well", lines(6), "flex:1")}{box("What I will change", lines(6), "flex:1")}</div>')
    return page(c, "Review", "Quarterly review", body, "In March, June, September and December.")


def month_page(c, m):
    side_boxes = (box("Focus this month", lines(3), "flex:none;height:30mm") + box("Important dates", lines(6), "flex:1") +
                  box("Habit for this month", lines(2), "flex:none;height:28mm") + box("Notes", lines(5), "flex:1"))
    body = (f'<div style="display:flex;gap:5mm;flex:1;min-height:0"><div style="flex:1;display:flex;flex-direction:column">{month_grid(c, m)}</div>'
            f'<div style="width:46mm;display:flex;flex-direction:column;gap:4mm">{side_boxes}</div></div>')
    return page(c, f"Month {m:02d}", f"{calendar.month_name[m]} {YEAR}", body)


def habit_month(c):
    days = "".join(f'<div style="text-align:center;font-size:6pt;color:{MUTED};font-weight:700">{d}</div>' for d in range(1, 32))
    rows = ""
    for i in range(10):
        rows += f'<div style="border-bottom:0.25mm solid {LINE}"></div>' + "".join(
            f'<div style="display:flex;align-items:center;justify-content:center;border-bottom:0.25mm solid {LINE}"><span style="width:3.2mm;height:3.2mm;border:0.25mm solid {MUTED};border-radius:50%"></span></div>' for _ in range(31)) + \
            f'<div style="border-bottom:0.25mm solid {LINE};border-left:0.25mm solid {LINE}"></div>'
    grid = (f'<div class="g" style="grid-template-columns:40mm repeat(31,1fr) 9mm;grid-template-rows:auto repeat(10,minmax(0,1fr));flex:1">'
            f'<div class="lbl" style="align-self:end">Habit</div>{days}<div class="lbl" style="text-align:center;font-size:6pt">Total</div>{rows}</div>')
    top = f'<div style="display:flex;gap:5mm;margin-bottom:4mm">{box("Month", "<div style=height:7mm></div>", "flex:1")}{box("This month I am proud of", "<div style=height:7mm></div>", "flex:2.5")}</div>'
    return page(c, "Habits", "Monthly habit tracker", top + grid + f'<div class="note" style="margin-top:3mm">{c.s("Color", "Colour")} or tick a circle each day you do the habit. A blank circle is fine; just do it the next day.</div>')


def habit66(c):
    circles = ""
    for i in range(1, 67):
        milestone = i in (7, 21, 33, 66)
        sty = (f"background:{c.fill(CLAY_LT)};border-color:{CLAY if not c.ink else INK};border-width:{'0.45mm' if not c.ink else '0.9mm'};color:{INK};font-weight:800") if milestone else ""
        circles += (f'<div style="display:flex;align-items:center;justify-content:center"><div style="width:11.5mm;height:11.5mm;border-radius:50%;border:0.3mm solid {MUTED};'
                    f'display:flex;align-items:center;justify-content:center;font-size:7pt;color:{MUTED};font-weight:600;{sty}">{i}</div></div>')
    grid = f'<div class="g" style="grid-template-columns:repeat(11,1fr);grid-template-rows:repeat(6,minmax(0,1fr));flex:1;gap:1mm">{circles}</div>'
    top = (f'<div style="display:flex;gap:5mm;margin-bottom:4mm">{box("My habit", "<div style=height:8mm></div>", "flex:2")}{box("Start date", "<div style=height:8mm></div>", "flex:1")}</div>'
           f'<div style="display:flex;gap:5mm;margin-bottom:4mm">{box("After I… (cue)", "<div style=height:8mm></div>", "flex:1")}{box("I will… (two-minute version)", "<div style=height:8mm></div>", "flex:1")}{box("Then I… (reward)", "<div style=height:8mm></div>", "flex:1")}</div>')
    foot = (f'<div style="display:flex;gap:5mm;margin-top:4mm">{box("Day 21: how does it feel?", lines(2), "flex:1;height:27mm")}'
            f'{box("Day 66: what changed?", lines(2), "flex:1;height:27mm")}</div>')
    return page(c, "Habits", "66-day habit builder", top + grid + foot, f"{c.s('Color', 'Colour')} one circle a day. The {'bold' if c.ink else 'shaded'} circles mark days 7, 21, 33 and 66.")


def pixels(c):
    mh = "".join(f'<div class="lbl" style="text-align:center;font-size:6.5pt">{calendar.month_abbr[m][0]}</div>' for m in range(1, 13))
    cells = ""
    for d in range(1, 32):
        cells += f'<div style="font-size:6.5pt;color:{MUTED};text-align:right;padding-right:1.5mm;display:flex;align-items:center;justify-content:flex-end">{d}</div>'
        for m in range(1, 13):
            valid = d <= calendar.monthrange(YEAR, m)[1]
            cells += f'<div style="border:0.25mm solid {LINE if valid else "transparent"};margin:0.35mm;border-radius:.6mm;background:{c.fill("#fff") if valid else "transparent"}"></div>'
    grid = f'<div class="g" style="grid-template-columns:6mm repeat(12,1fr);grid-template-rows:auto repeat(31,minmax(0,1fr));flex:1">{"<div></div>" + mh}{cells}</div>'
    key = "".join(f'<div style="display:flex;align-items:center;gap:2mm;margin-bottom:2.5mm"><span style="width:6mm;height:6mm;border:0.3mm solid {LINE};border-radius:1mm"></span>'
                  f'<span style="flex:1;border-bottom:0.25mm solid {LINE};height:5mm;font-size:8pt;color:{MUTED}">{t}</span></div>' for t in ["Great", "Good", "OK", "Tired", "Low", "Stressed", ""])
    side = f'<div style="width:44mm;display:flex;flex-direction:column;gap:4mm">{box(c.s("My colors", "My colours"), key)}{box("What I notice", lines(10), "flex:1")}</div>'
    body = f'<div style="display:flex;gap:6mm;flex:1;min-height:0"><div style="flex:1;display:flex;flex-direction:column">{grid}</div>{side}</div>'
    return page(c, "Habits", "Year in pixels", body, f"Choose a {c.s('color', 'colour')} for each mood and fill one square every evening.")


def table(cols, widths, n, head_style="", row_h="minmax(0,1fr)"):
    head = "".join(f'<div class="lbl" style="padding:1.5mm 1.5mm;{head_style}">{h}</div>' for h in cols)
    body = "".join(f'<div style="border-top:0.25mm solid {LINE};{"border-left:0.25mm solid " + LINE if j else ""}"></div>' for _ in range(n) for j in range(len(cols)))
    return f'<div class="g" style="grid-template-columns:{widths};grid-template-rows:auto repeat({n},{row_h});flex:1">{head}{body}</div>'


def budget(c):
    cur = c.s("$", "£")
    top = (f'<div style="display:flex;gap:5mm;margin-bottom:4mm">{box("Month", "<div style=height:7mm></div>", "flex:1")}'
           f'{box("Money in", "<div style=height:7mm></div>", "flex:1")}{box("Money out", "<div style=height:7mm></div>", "flex:1")}'
           f'{box("Left over", "<div style=height:7mm></div>", f"flex:1;background:{c.fill(SAGE_LT)}")}</div>')
    income = box(f"Income ({cur})", table(["Source", "Expected", "Actual"], "1fr 22mm 22mm", 4), "height:42mm")
    spend = box(f"Spending ({cur})", table(["Category", "Budget", "Spent", "Difference"], "1fr 22mm 22mm 24mm", 13), "flex:1")
    side = f'<div style="width:50mm;display:flex;flex-direction:column;gap:4mm">{box("Savings this month", lines(4), "height:40mm")}{box("Debt payments", lines(5), "flex:1")}{box("Notes", lines(5), "flex:1")}</div>'
    body = top + f'<div style="display:flex;gap:5mm;flex:1;min-height:0"><div style="flex:1;display:flex;flex-direction:column;gap:4mm">{income}{spend}</div>{side}</div>'
    return page(c, "Money", "Monthly budget", body, "Fill it in on the 1st, then check it once a week.")


def bills(c):
    mh = [calendar.month_abbr[m] for m in range(1, 13)]
    head = "".join(f'<div class="lbl" style="padding:1.5mm 1mm;font-size:6.5pt;text-align:center">{h}</div>' for h in ["Bill", "Due", "Amount"] + mh)
    cells = ""
    for _ in range(16):
        cells += f'<div style="border-top:0.25mm solid {LINE}"></div>' * 1 + f'<div style="border-top:0.25mm solid {LINE};border-left:0.25mm solid {LINE}"></div>' * 2
        cells += "".join(f'<div style="border-top:0.25mm solid {LINE};border-left:0.25mm solid {LINE};display:flex;align-items:center;justify-content:center"><span class="chk"></span></div>' for _ in range(12))
    grid = f'<div class="g" style="grid-template-columns:1fr 12mm 17mm repeat(12,8.5mm);grid-template-rows:auto repeat(16,minmax(0,1fr));flex:1">{head}{cells}</div>'
    return page(c, "Money", "Bills tracker", grid, "Tick each month once the bill is paid.")


def envelopes(c):
    cur = c.s("$", "£")
    unit = c.s("dollars", "pounds")
    cells = "".join(f'<div style="display:flex;align-items:center;justify-content:center"><div style="width:100%;height:100%;border:0.3mm solid {LINE};border-radius:1.2mm;'
                    f'display:flex;align-items:center;justify-content:center;font-family:Fraunces;font-weight:600;font-size:9.5pt;background:{c.fill("#fff")}">{i}</div></div>' for i in range(1, 101))
    grid = f'<div class="g" style="grid-template-columns:repeat(10,1fr);grid-template-rows:repeat(10,minmax(0,1fr));gap:1.6mm;flex:1">{cells}</div>'
    info = (f'<div style="display:flex;gap:5mm;margin-bottom:4mm">'
            f'{box("How it works", f"<div class=note style=font-size:8.5pt;line-height:1.45>Number 100 envelopes. Each day (or whenever you can), pick one at random, put that many {unit} in it, and cross the number off. All 100 add up to {cur}5,050. To save half, use 50 envelopes: 1 to 50 add up to {cur}1,275.</div>", "flex:2")}'
            f'{box("Started", "<div style=height:7mm></div>", "flex:1")}{box("Total so far", "<div style=height:7mm></div>", "flex:1")}</div>')
    return page(c, "Savings challenge", "100 envelopes", info + grid, f"Total when complete: {cur}5,050")


def weeks52(c):
    cur = c.s("$", "£")
    rows, total = [], 0
    for w in range(1, 53):
        total += w
        rows.append(f'<div style="display:grid;grid-template-columns:9mm 1fr 1fr 5mm;align-items:center;gap:1.5mm;border-bottom:0.25mm solid {LINE};font-size:8pt">'
                    f'<span style="color:{MUTED}">{w}</span><span class="serif" style="font-weight:600">{cur}{w}</span><span style="color:{MUTED}">{cur}{total:,}</span><span class="chk"></span></div>')
    assert total == 1378
    head = '<div style="display:grid;grid-template-columns:9mm 1fr 1fr 5mm;gap:1.5mm;padding-bottom:1mm" class="lbl"><span>Wk</span><span>Save</span><span>Total</span><span></span></div>'
    col = lambda a, b: f'<div style="display:flex;flex-direction:column;flex:1">{head}<div class="g" style="grid-template-rows:repeat(26,minmax(0,1fr));flex:1">{"".join(rows[a:b])}</div></div>'
    body = (f'<div class="note" style="margin-bottom:4mm;font-size:8.5pt">Save {cur}1 in week 1, {cur}2 in week 2, and so on. After 52 weeks you will have {cur}1,378. '
            f'Hard in December? Do it backwards: start with {cur}52 in January.</div>'
            f'<div style="display:flex;gap:9mm;flex:1;min-height:0">{col(0, 26)}{col(26, 52)}</div>')
    return page(c, "Savings challenge", "52-week savings", body, f"Total when complete: {cur}1,378")


def no_spend(c):
    cells = "".join(f'<div style="border:0.3mm solid {LINE};border-radius:1.5mm;padding:1.5mm 2mm;background:{c.fill("#fff")}"><span class="serif" style="font-weight:600">{d}</span></div>' for d in range(1, 32))
    grid = f'<div class="g" style="grid-template-columns:repeat(7,1fr);grid-template-rows:repeat(5,minmax(0,1fr));gap:2mm;flex:1">{cells}</div>'
    top = (f'<div style="display:flex;gap:5mm;margin-bottom:4mm">{box("Month", "<div style=height:7mm></div>", "flex:1")}'
           f'{box("I will still pay for (essentials)", lines(2), "flex:2")}{box("I am saving for", lines(2), "flex:1.4")}</div>')
    foot = f'<div style="display:flex;gap:5mm;margin-top:4mm">{box("No-spend days", "<div style=height:8mm></div>", "flex:1")}{box("Money saved", "<div style=height:8mm></div>", "flex:1")}{box("What I learned", "<div style=height:8mm></div>", "flex:2")}</div>'
    return page(c, "Money", "No-spend month", top + grid + foot, f"{c.s('Color', 'Colour')} each day you buy nothing beyond your essentials.")


def weekly(c):
    days = [d for d in c.weekdays(3)]
    full = {"Mon": "Monday", "Tue": "Tuesday", "Wed": "Wednesday", "Thu": "Thursday", "Fri": "Friday", "Sat": "Saturday", "Sun": "Sunday"}
    cells = "".join(box(f'<span style="display:flex;gap:2mm;align-items:flex-end">{full[d]}<span style="flex:none;width:16mm;border-bottom:0.3mm solid {LINE};height:3mm"></span></span>', lines(5), "") for d in days)
    grid = f'<div class="g" style="grid-template-columns:1fr 1fr;grid-template-rows:repeat(4,minmax(0,1fr));gap:3.5mm;flex:1">{cells}{box("Top 3 this week", lines(5))}</div>'
    top = f'<div style="display:flex;gap:5mm;margin-bottom:4mm">{box("Week of", "<div style=height:6mm></div>", "flex:1")}{box("Habit check", "<div style=height:6mm></div>", "flex:2")}</div>'
    return page(c, "Plan", "This week", top + grid)


def daily(c):
    hours = "".join(f'<div style="display:flex;gap:2mm;border-bottom:0.25mm solid {LINE};flex:1;align-items:flex-start;padding-top:.6mm"><span style="font-size:7pt;color:{MUTED};width:9mm">{h}</span></div>'
                    for h in [c.s(f"{(h - 1) % 12 + 1}{'am' if h < 12 else 'pm'}", f"{h:02d}:00") for h in range(6, 22)])
    pri = "".join(f'<div style="display:flex;gap:2mm;align-items:center;flex:1;border-bottom:0.25mm solid {LINE}"><span class="chk"></span></div>' for _ in range(3))
    todo = "".join(f'<div style="display:flex;gap:2mm;align-items:center;flex:1;border-bottom:0.25mm solid {LINE}"><span class="chk"></span></div>' for _ in range(9))
    water = "".join(f'<span style="width:5mm;height:7mm;border:0.3mm solid {MUTED};border-radius:0 0 1.5mm 1.5mm;display:inline-block"></span>' for _ in range(8))
    left = f'<div style="flex:1;display:flex;flex-direction:column">{box("Schedule", f"<div class=lines>{hours}</div>", "flex:1")}</div>'
    right = (f'<div style="flex:1;display:flex;flex-direction:column;gap:4mm">{box("Top 3", f"<div class=lines>{pri}</div>", "height:30mm")}'
             f'{box("To do", f"<div class=lines>{todo}</div>", "flex:1")}{box("Water", f"<div style=display:flex;gap:2mm>{water}</div>", "")}'
             f'{box("Grateful for", lines(3), "height:28mm")}</div>')
    top = f'<div style="display:flex;gap:5mm;margin-bottom:4mm">{box("Date", "<div style=height:6mm></div>", "flex:1")}{box("Today I want to feel", "<div style=height:6mm></div>", "flex:2")}</div>'
    return page(c, "Plan", "Today", top + f'<div style="display:flex;gap:5mm;flex:1;min-height:0">{left}{right}</div>')


def reading(c):
    t = table(["Title", "Author", "Started", "Finished", "Rating"], "1fr 40mm 18mm 18mm 20mm", 24)
    return page(c, "Track", "Reading log", t + f'<div style="display:flex;gap:5mm;margin-top:4mm">{box("Books I want to read", lines(4), "flex:1;height:36mm")}{box(c.s("Favorite quote", "Favourite quote"), lines(4), "flex:1;height:36mm")}</div>')


def water_sleep(c):
    head = "".join(f'<div class="lbl" style="padding:1mm;font-size:6.5pt">{h}</div>' for h in ["Day", "Water (glasses)", "Slept", "Woke", "Hours", "Move", "Feel"])
    rows = ""
    for d in range(1, 32):
        glasses = "".join(f'<span style="width:2.6mm;height:3.4mm;border:0.25mm solid {MUTED};border-radius:0 0 .8mm .8mm;display:inline-block"></span>' for _ in range(8))
        rows += (f'<div style="border-top:0.25mm solid {LINE};font-size:7pt;color:{MUTED};display:flex;align-items:center">{d}</div>'
                 f'<div style="border-top:0.25mm solid {LINE};display:flex;gap:1mm;align-items:center">{glasses}</div>' +
                 "".join(f'<div style="border-top:0.25mm solid {LINE};border-left:0.25mm solid {LINE}"></div>' for _ in range(3)) +
                 f'<div style="border-top:0.25mm solid {LINE};border-left:0.25mm solid {LINE};display:flex;align-items:center;justify-content:center"><span class="chk"></span></div>'
                 f'<div style="border-top:0.25mm solid {LINE};border-left:0.25mm solid {LINE}"></div>')
    grid = f'<div class="g" style="grid-template-columns:8mm 36mm 1fr 1fr 1fr 12mm 1.3fr;grid-template-rows:auto repeat(31,minmax(0,1fr));flex:1">{head}{rows}</div>'
    top = f'<div style="display:flex;gap:5mm;margin-bottom:3mm">{box("Month", "<div style=height:6mm></div>", "flex:1")}{box("My goal", "<div style=height:6mm></div>", "flex:2")}</div>'
    return page(c, "Track", "Water and sleep", top + grid)


def notes(c):
    return page(c, "Notes", "Notes", lines(30))


def dot_grid(c):
    dots = f'<div style="flex:1;background-image:radial-gradient(circle, {MUTED} 0.28mm, transparent 0.32mm);background-size:5mm 5mm;background-position:center;opacity:.8"></div>'
    return page(c, "Notes", "Dot grid", dots)


def year_review(c):
    qs = [("Best moments of the year", 5), ("Goals I reached", 4), ("What I learned", 4), ("Habits that stuck", 3), ("What I am letting go of", 3), (f"My word for {YEAR + 1}", 1)]
    boxes = "".join(box(q, lines(n), f"flex:{n}") for q, n in qs)
    left = f'<div style="flex:1;display:flex;flex-direction:column;gap:4mm">{"".join(box(q, lines(n), f"flex:{n}") for q, n in qs[:3])}</div>'
    right = f'<div style="flex:1;display:flex;flex-direction:column;gap:4mm">{"".join(box(q, lines(n), f"flex:{n}") for q, n in qs[3:])}{box("A letter to me, one year from now", lines(6), "flex:6")}</div>'
    return page(c, "Review", f"My {YEAR} in review", f'<div style="display:flex;gap:5mm;flex:1;min-height:0">{left}{right}</div>', "Do this in late December, with something warm to drink.")


def sample_end(c):
    items = ["Year at a glance and 12 dated monthly calendars", "Year goals, goal steps and quarterly review", "Monthly habit tracker, 66-day builder, year in pixels",
             "Monthly budget, bills, 100 envelopes, 52-week savings, no-spend month", "Weekly and daily pages, reading log, water and sleep, year review"]
    li = "".join(f'<li style="margin-bottom:2.5mm">{i}</li>' for i in items)
    body = (f'<div style="flex:1;display:flex;flex-direction:column;justify-content:center;max-width:140mm">'
            f'<div class="serif" style="font-size:20pt;font-weight:600;margin-bottom:5mm">You have the 66-day builder and January. The full planner has {N_FULL} pages.</div>'
            f'<ul style="padding-left:5mm;font-size:10.5pt;line-height:1.5">{li}</ul>'
            f'<div style="margin-top:6mm;font-size:10.5pt">Get it at <b>{STORE or "gumroad.com"}</b>{"" if STORE else ": search for Fresh Start 2027 planner"}.</div></div>')
    return page(c, "Free sample", "Want the whole year?", body)


N_FULL = 0
STORE = os.environ.get("STORE_URL", "")  # set at launch: STORE_URL=https://... python3 planner.py sample-Letter:0 sample-A4:0


def full(c):
    sections = [("How to use this planner", [how_to]), ("Why 66 days?", [why66]), ("The year at a glance", [year_glance]), ("My year goals", [year_goals]),
                ("Goal steps (one per goal)", [goal_steps, goal_steps, goal_steps]), ("Quarterly review", [quarterly]),
                ("Monthly calendars, January to December", [lambda c, m=m: month_page(c, m) for m in range(1, 13)]),
                ("Monthly habit tracker", [habit_month]), ("66-day habit builder", [habit66]), ("Year in pixels", [pixels]),
                ("Monthly budget", [budget]), ("Bills tracker", [bills]), ("100 envelopes", [envelopes]), ("52-week savings", [weeks52]),
                ("No-spend month", [no_spend]), ("Weekly planner", [weekly]), ("Daily page", [daily]), ("Reading log", [reading]),
                ("Water and sleep", [water_sleep]), ("Notes and dot grid", [notes, dot_grid]), ("Year in review", [year_review])]
    toc, n = [], 2
    for t, fns in sections:
        if t != "How to use this planner":
            toc.append((n, t))
        n += len(fns)
    out = [cover(c)]
    for t, fns in sections:
        out += [how_to(c, toc)] if t == "How to use this planner" else [f(c) for f in fns]
    return out


def verify_dates(html, c):
    """Every month grid must match the calendar module exactly (weekday placement and day count)."""
    import re
    for m in range(1, 13):
        start = html.index(f"{calendar.month_name[m]} {YEAR}</div>")
        seg = html[start:start + 60000]
        days = [int(x) for x in re.findall(r'data-day="(\d+)"', seg)[:42]]
        exp = [d for wk in calendar.Calendar(c.first).monthdayscalendar(YEAR, m) for d in wk]
        assert days[:len(exp)] == exp, f"month {m} grid mismatch"
    assert datetime.date(YEAR, 1, 1).weekday() == 4  # 1 Jan 2027 is a Friday


def document(c, pages):
    pages = [p.replace("%%PN%%", str(i + 1)) for i, p in enumerate(pages)]
    return f'<!DOCTYPE html><html lang="{c.s("en-US", "en-GB")}"><head><meta charset="utf-8"><title>Fresh Start {YEAR}</title><style>{css(c)}</style></head><body>{"".join(pages)}</body></html>'


def main():
    global N_FULL
    dist = os.path.join(HERE, "..", "dist")
    os.makedirs(dist, exist_ok=True)
    render = os.path.join(HERE, "render.js")
    specs = sys.argv[1:] or ["Letter:0", "A4:0", "Letter:1", "A4:1", "sample-Letter:0", "sample-A4:0"]
    for spec in specs:
        size, ink = spec.split(":")
        smp = size.startswith("sample-")
        c = Ctx(size.replace("sample-", ""), ink == "1")
        N_FULL = len(full(c))
        pages = [cover(c, sample=True), why66(c), habit66(c), month_page(c, 1), sample_end(c)] if smp else full(c)
        html = document(c, pages)
        if not smp:
            verify_dates(html, c)
        lang = "us-letter" if c.us else "a4"
        name = f"fresh-start-{YEAR}-{'free-sample-' if smp else ''}{lang}{'-ink-saver' if c.ink else ''}"
        hp = os.path.join(dist, name + ".html")
        open(hp, "w").write(html)
        subprocess.run(["node", render, hp, os.path.join(dist, name + ".pdf")], check=True)
        print("built", name, len(pages), "pages")


if __name__ == "__main__":
    main()
