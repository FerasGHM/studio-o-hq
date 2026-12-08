"""Build the pack.  python3 build.py [A4:0 Letter:0 A4:1 Letter:1]  (size:inksaver)  -> ../dist/*.pdf"""
import os, sys, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from core import *
import pages1, pages2, pages3 as p3

SECTIONS = [
    ("Welcome and how to use", "أهلًا بالعائلة وطريقة الاستخدام", lambda ink: [pages1.welcome(ink)]),
    ("30 lanterns to Eid (countdown)", "ثلاثون فانوسًا حتى العيد", lambda ink: [pages1.countdown(ink)]),
    ("Moon watch diary", "راقب القمر", lambda ink: [pages1.moon_diary(ink)]),
    ("My Ramadan stars (ages 3–6)", "نجومي في رمضان (3–6 سنوات)", lambda ink: [pages1.little_tracker(ink, 1), pages1.little_tracker(ink, 16)]),
    ("My Ramadan tracker (ages 7–12)", "متابعتي الرمضانية (7–12 سنة)", lambda ink: [pages1.big_tracker(ink, 1), pages1.big_tracker(ink, 16)]),
    ("30 good-deed cards", "ثلاثون بطاقة للأعمال الطيبة", lambda ink: [pages2.deed_cards(ink, k) for k in range(5)]),
    ("My good deeds jar", "مرطبان أعمالي الطيبة", lambda ink: [pages2.deeds_jar(ink)]),
    ("Verses and duas cards", "بطاقات الآيات والأدعية", lambda ink: [pages2.dua_cards(ink, 0), pages2.dua_cards(ink, 1)]),
    ("The last ten nights", "العشر الأواخر", lambda ink: [pages2.last_ten(ink)]),
    ("My Ramadan journal (ages 7–12)", "دفتر خواطري الرمضانية (7–12 سنة)", lambda ink: [pages2.journal(ink, k) for k in range(5)]),
    ("Family iftar planner", "مخطّط الإفطار العائلي", lambda ink: [pages2.iftar_planner(ink)]),
    ("Family goals and charity", "أهداف العائلة والصدقة", lambda ink: [pages2.family_charity(ink)]),
    ("Colouring pages", "صفحات التلوين", lambda ink: [p3.col_lantern(ink), p3.col_lettering_ramadan(ink), p3.col_mosque(ink), p3.col_iftar(ink),
                                                       p3.col_pattern(ink), p3.col_rosette(ink), p3.col_hex_window(ink), p3.col_lettering_eid(ink)]),
    ("Puzzles for ages 3–8", "ألغاز لعمر 3–8 سنوات", lambda ink: [p3.puz_maze(ink, "easy"), p3.puz_count(ink), p3.puz_next(ink), p3.puz_match(ink)]),
    ("Puzzles for ages 7–12", "ألغاز لعمر 7–12 سنة", lambda ink: [p3.puz_maze(ink, "hard"), p3.puz_ws_en(ink), p3.puz_ws_ar(ink), p3.puz_quiz(ink)]),
    ("Answers", "الحلول", lambda ink: [p3.answers1(ink), p3.answers2(ink)]),
    ("Ramadan Star certificate", "شهادة نجم رمضان", lambda ink: [p3.certificate(ink)]),
    ("Eid cards", "بطاقات العيد", lambda ink: [p3.eid_cards(ink)]),
    ("Eidiya envelope", "ظرف العيدية", lambda ink: [p3.envelopes(ink)]),
    ("Eid bunting (English and Arabic)", "زينة العيد (بالإنجليزية والعربية)", lambda ink: p3.bunting_pages(ink)),
]


def assemble(ink):
    body = []
    toc = []
    n = 3  # cover = 1, contents = 2
    for en, ar, fn in SECTIONS:
        pages = fn(ink)
        toc.append((n, en, ar))
        body += pages
        n += len(pages)
    total = n - 1
    pages = [pages1.cover(ink, total), pages1.contents(ink, toc)] + body
    out = []
    for i, p in enumerate(pages):
        out.append(p.replace("%%PN%%", str(i + 1)))
    return out, total


def sample(ink):
    """Free 8-page sample for email capture."""
    pages = [pages1.cover(ink, 50, sample=True), pages1.countdown(ink), pages1.little_tracker(ink, 1), pages2.deed_cards(ink, 0),
             pages2.dua_cards(ink, 0), p3.col_lantern(ink), p3.puz_ws_ar(ink), pages1.full_pack(ink, SECTIONS)]
    return [p.replace("%%PN%%", str(i + 1)) for i, p in enumerate(pages)], len(pages)


def main():
    out = os.path.join(HERE, "..", "dist")
    os.makedirs(out, exist_ok=True)
    specs = sys.argv[1:] or ["A4:0", "Letter:0", "A4:1", "Letter:1", "sample-A4:0", "sample-Letter:0"]
    for spec in specs:
        size, ink = spec.split(":")
        ink = ink == "1"
        smp = size.startswith("sample-")
        size = size.replace("sample-", "")
        pages, total = sample(ink) if smp else assemble(ink)
        html = document(pages, size, ink)
        name = f"our-ramadan-{'free-sample-' if smp else ''}{size.lower()}{'-ink-saver' if ink else ''}"
        hp = os.path.join(out, name + ".html")
        open(hp, "w").write(html)
        subprocess.run(["node", os.path.join(HERE, "render.js"), hp, os.path.join(out, name + ".pdf")], check=True)
        print("built", name, total, "pages")


if __name__ == "__main__":
    main()
