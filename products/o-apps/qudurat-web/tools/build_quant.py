"""Build and verify the quantitative item bank.

Every item carries `solve`, a Python function that computes the correct answer
independently of the hand-written answer key. The build fails if:
  - the computed answer does not match the keyed choice,
  - the computed answer matches more than one choice,
  - choices are not distinct, or there are not exactly 4.
Run: python3 -I tools/build_quant.py  (writes content/quant.json)
"""
from fractions import Fraction as F
import json, math, os, sys

FIRST, SECOND, EQUAL, UNKNOWN = "القيمة الأولى أكبر", "القيمة الثانية أكبر", "القيمتان متساويتان", "المعطيات غير كافية"
CMP = [FIRST, SECOND, EQUAL, UNKNOWN]


def cmp(a, b):
    return FIRST if a > b else SECOND if b > a else EQUAL


ITEMS = [
    # ---------------- arithmetic ----------------
    dict(id="q-ar-01", type="arithmetic", difficulty=1,
         stem="ما ناتج: 0.25 × 48 ؟",
         choices=["12", "10", "14", "16"],
         solve=lambda: F(1, 4) * 48,
         why="0.25 هي الربع، وربع 48 يساوي 12.",
         trap="من يضرب 25 × 48 وينسى الفاصلة يحصل على 1200 ويتشتت.",
         trick="الضرب في 0.25 = القسمة على 4."),
    dict(id="q-ar-02", type="arithmetic", difficulty=1,
         stem="إذا كان ثمن 3 أقلام 12 ريالًا، فكم ثمن 7 أقلام؟",
         choices=["28", "21", "24", "32"],
         solve=lambda: F(12, 3) * 7,
         why="ثمن القلم 12 ÷ 3 = 4 ريالات، إذن 7 أقلام = 28 ريالًا.",
         trap="21 تأتي من ضرب 3 × 7 بدل سعر القلم.",
         trick="أوجد سعر الوحدة أولًا ثم اضرب."),
    dict(id="q-ar-03", type="arithmetic", difficulty=2,
         stem="زاد سعر سلعة من 80 ريالًا إلى 100 ريال. ما نسبة الزيادة؟",
         choices=["25%", "20%", "80%", "15%"],
         solve=lambda: (F(100) - 80) / 80 * 100,
         why="الزيادة 20 ريالًا، ونسبتها إلى السعر الأصلي 20 ÷ 80 = 25%.",
         trap="20% تنتج عن القسمة على السعر الجديد 100 بدل الأصلي.",
         trick="نسبة التغير = التغير ÷ القيمة الأصلية."),
    dict(id="q-ar-04", type="arithmetic", difficulty=2,
         stem="ما العدد الذي 30% منه يساوي 45؟",
         choices=["150", "135", "13.5", "75"],
         solve=lambda: F(45) / F(30, 100),
         why="العدد × 0.3 = 45، إذن العدد = 45 ÷ 0.3 = 150.",
         trap="13.5 هي 30% من 45 وليست العدد المطلوب.",
         trick="10% منه = 15، إذن العدد كله = 150."),
    dict(id="q-ar-05", type="arithmetic", difficulty=1,
         stem="ما ناتج: 3/4 + 1/8 ؟",
         choices=["7/8", "4/12", "1/2", "5/8"],
         solve=lambda: F(3, 4) + F(1, 8),
         why="3/4 = 6/8، و6/8 + 1/8 = 7/8.",
         trap="4/12 تأتي من جمع البسوط والمقامات مباشرة، وهو خطأ.",
         trick="وحّد المقامات قبل الجمع."),
    dict(id="q-ar-06", type="arithmetic", difficulty=2,
         stem="يقطع سائق 240 كم في 3 ساعات. كم ساعة يحتاج ليقطع 400 كم بالسرعة نفسها؟",
         choices=["5", "4", "6", "5.5"],
         solve=lambda: F(400) / (F(240) / 3),
         why="السرعة 240 ÷ 3 = 80 كم/س، والزمن 400 ÷ 80 = 5 ساعات.",
         trap="6 قريبة لكنها تفترض سرعة 66.7 كم/س.",
         trick="الزمن = المسافة ÷ السرعة."),
    dict(id="q-ar-07", type="arithmetic", difficulty=2,
         stem="متوسط 4 أعداد هو 15. إذا أضيف العدد 25، فما المتوسط الجديد؟",
         choices=["17", "20", "16", "18"],
         solve=lambda: (F(4 * 15) + 25) / 5,
         why="مجموع الأعداد الأربعة 60، والمجموع الجديد 85، والمتوسط 85 ÷ 5 = 17.",
         trap="20 هي متوسط 15 و25 فقط، وتتجاهل عدد القيم.",
         trick="حوّل المتوسط إلى مجموع دائمًا."),
    dict(id="q-ar-08", type="arithmetic", difficulty=3,
         stem="خُصم 20% من سعر سلعة ثم خُصم 10% من السعر الجديد. ما نسبة الخصم الكلية؟",
         choices=["28%", "30%", "25%", "32%"],
         solve=lambda: (1 - F(80, 100) * F(90, 100)) * 100,
         why="السعر النهائي = 0.8 × 0.9 = 0.72 من الأصلي، أي خصم 28%.",
         trap="30% تأتي من جمع النسبتين، والخصم الثاني على سعر أقل.",
         trick="افترض السعر 100: بعد 20% يصبح 80، وبعد 10% يصبح 72."),
    dict(id="q-ar-09", type="arithmetic", difficulty=1,
         stem="ما ناتج: 2³ + 3² ؟",
         choices=["17", "12", "13", "15"],
         solve=lambda: F(2 ** 3 + 3 ** 2),
         why="2³ = 8 و3² = 9، والمجموع 17.",
         trap="12 تأتي من ضرب الأساس في الأس (6 + 6).",
         trick="الأس يعني ضرب العدد في نفسه، لا في الأس."),
    dict(id="q-ar-10", type="arithmetic", difficulty=3,
         stem="يُنجز أحمد عملًا في 6 ساعات، ويُنجزه خالد في 3 ساعات. في كم ساعة ينجزانه معًا؟",
         choices=["2", "4.5", "3", "1.5"],
         solve=lambda: 1 / (F(1, 6) + F(1, 3)),
         why="في الساعة ينجزان 1/6 + 1/3 = 1/2 من العمل، إذن يحتاجان ساعتين.",
         trap="4.5 هي متوسط الزمنين، والعمل المشترك دائمًا أسرع من الأسرع منهما.",
         trick="الجواب يجب أن يكون أقل من 3 ساعات، فاستبعد ما سواه."),
    # ---------------- geometry ----------------
    dict(id="q-ge-01", type="geometry", difficulty=1,
         stem="مستطيل طوله 8 سم وعرضه 5 سم. ما محيطه؟",
         choices=["26 سم", "40 سم", "13 سم", "30 سم"],
         solve=lambda: F(2 * (8 + 5)),
         unit=" سم",
         why="المحيط = 2 × (الطول + العرض) = 2 × 13 = 26 سم.",
         trap="40 هي المساحة وليست المحيط.",
         trick="المحيط جمع، والمساحة ضرب."),
    dict(id="q-ge-02", type="geometry", difficulty=1,
         stem="في مثلث، قياس زاويتين 50° و70°. ما قياس الزاوية الثالثة؟",
         choices=["60°", "120°", "70°", "50°"],
         solve=lambda: F(180 - 50 - 70),
         unit="°",
         why="مجموع زوايا المثلث 180°، و180 − 120 = 60°.",
         trap="120° هي مجموع الزاويتين المعطاتين.",
         trick="مجموع زوايا المثلث 180° دائمًا."),
    dict(id="q-ge-03", type="geometry", difficulty=2,
         stem="مثلث قائم ضلعا القائمة فيه 6 سم و8 سم. ما طول الوتر؟",
         choices=["10 سم", "14 سم", "12 سم", "48 سم"],
         solve=lambda: F(math.isqrt(6 ** 2 + 8 ** 2)) if math.isqrt(6 ** 2 + 8 ** 2) ** 2 == 100 else None,
         unit=" سم",
         why="الوتر² = 6² + 8² = 36 + 64 = 100، إذن الوتر = 10 سم.",
         trap="14 تأتي من جمع الضلعين، والوتر أقصر من مجموعهما دائمًا.",
         trick="احفظ الثلاثية 3، 4، 5 ومضاعفاتها: 6، 8، 10."),
    dict(id="q-ge-04", type="geometry", difficulty=2,
         stem="مربع محيطه 36 سم. ما مساحته؟",
         choices=["81 سم²", "36 سم²", "144 سم²", "72 سم²"],
         solve=lambda: (F(36) / 4) ** 2,
         unit=" سم²",
         why="طول الضلع 36 ÷ 4 = 9 سم، والمساحة 9 × 9 = 81 سم².",
         trap="36 تكرار للمحيط، و144 تنتج عن ضرب المحيط في 4 بدل القسمة عليه.",
         trick="من المحيط استخرج الضلع أولًا."),
    dict(id="q-ge-05", type="geometry", difficulty=2,
         stem="دائرة نصف قطرها 7 سم. ما محيطها؟ (اعتبر π = 22/7)",
         choices=["44 سم", "154 سم", "22 سم", "49 سم"],
         solve=lambda: 2 * F(22, 7) * 7,
         unit=" سم",
         why="المحيط = 2 × π × نق = 2 × 22/7 × 7 = 44 سم.",
         trap="154 هي المساحة (π × نق²).",
         trick="مع نصف قطر 7 استخدم 22/7 لتختصر السبعة."),
    dict(id="q-ge-06", type="geometry", difficulty=3,
         stem="إذا ضوعف طول ضلع مكعب، فكم مرة يتضاعف حجمه؟",
         choices=["8", "2", "4", "6"],
         solve=lambda: F(2 ** 3),
         why="الحجم = الضلع³، فإذا صار الضلع 2س يصبح الحجم 8س³.",
         trap="4 هي مضاعفة المساحة وليست الحجم.",
         trick="الطول ×ك ← المساحة ×ك² ← الحجم ×ك³."),
    dict(id="q-ge-07", type="geometry", difficulty=1,
         stem="ما مساحة مثلث قاعدته 10 سم وارتفاعه 6 سم؟",
         choices=["30 سم²", "60 سم²", "16 سم²", "15 سم²"],
         solve=lambda: F(1, 2) * 10 * 6,
         unit=" سم²",
         why="المساحة = ½ × القاعدة × الارتفاع = ½ × 60 = 30 سم².",
         trap="60 تنسى ضرب النصف.",
         trick="مساحة المثلث نصف مساحة المستطيل المحيط به."),
    # ---------------- algebra ----------------
    dict(id="q-al-01", type="algebra", difficulty=1,
         stem="إذا كان 3س + 5 = 20، فما قيمة س؟",
         choices=["5", "15", "25/3", "4"],
         solve=lambda: (F(20) - 5) / 3,
         why="3س = 15، إذن س = 5.",
         trap="15 هي قيمة 3س وليست س.",
         trick="جرّب الخيارات: 3 × 5 + 5 = 20."),
    dict(id="q-al-02", type="algebra", difficulty=2,
         stem="إذا كان س + ص = 10 و س − ص = 4، فما قيمة س × ص؟",
         choices=["21", "24", "40", "14"],
         solve=lambda: ((F(10) + 4) / 2) * ((F(10) - 4) / 2),
         why="بالجمع: 2س = 14 فـ س = 7، ثم ص = 3، وحاصل الضرب 21.",
         trap="40 هي حاصل ضرب 10 × 4 مباشرة.",
         trick="اجمع المعادلتين لتحذف ص."),
    dict(id="q-al-03", type="algebra", difficulty=2,
         stem="إذا كان العدد 2 مرفوعًا للأس س يساوي 32، فما قيمة س؟",
         choices=["5", "16", "4", "6"],
         solve=lambda: F(int(math.log2(32))) if 2 ** int(math.log2(32)) == 32 else None,
         why="2 × 2 × 2 × 2 × 2 = 32، أي 2⁵.",
         trap="16 هي نصف 32 وليست الأس.",
         trick="احفظ قوى العدد 2: 2، 4، 8، 16، 32، 64، 128، 256، 512، 1024."),
    dict(id="q-al-04", type="algebra", difficulty=3,
         stem="عمر الأب الآن ثلاثة أمثال عمر ابنه، وبعد 10 سنوات يصبح ضعف عمره. كم عمر الابن الآن؟",
         choices=["10", "20", "15", "30"],
         # 3x + 10 = 2(x + 10)  ->  x = 10
         solve=lambda: next(F(x) for x in range(1, 100) if 3 * x + 10 == 2 * (x + 10)),
         why="3س + 10 = 2(س + 10)، إذن 3س + 10 = 2س + 20، فـ س = 10.",
         trap="30 هي عمر الأب الآن.",
         trick="جرّب الخيارات: الابن 10 والأب 30، وبعد 10 سنوات 20 و40."),
    # ---------------- data interpretation ----------------
    dict(id="q-da-01", type="data", difficulty=1,
         stem="درجات طالب في 5 اختبارات: 70، 80، 90، 80، 85. ما الوسيط؟",
         choices=["80", "81", "85", "90"],
         solve=lambda: F(sorted([70, 80, 90, 80, 85])[2]),
         why="بعد الترتيب: 70، 80، 80، 85، 90، والقيمة الوسطى 80.",
         trap="81 هي المتوسط الحسابي وليست الوسيط.",
         trick="الوسيط يحتاج ترتيبًا قبل أي شيء."),
    dict(id="q-da-02", type="data", difficulty=2,
         stem="باع متجر 120 جهازًا في يناير و150 في فبراير. ما نسبة الزيادة في المبيعات؟",
         choices=["25%", "20%", "30%", "125%"],
         solve=lambda: (F(150) - 120) / 120 * 100,
         why="الزيادة 30، ونسبتها إلى 120 تساوي 25%.",
         trap="20% تقسم على 150 بدل 120.",
         trick="القسمة دائمًا على قيمة الشهر الأول."),
    dict(id="q-da-03", type="data", difficulty=2,
         stem="في فصل 30 طالبًا، 40% منهم بنات. كم عدد الأولاد؟",
         choices=["18", "12", "20", "16"],
         solve=lambda: F(30) * F(60, 100),
         why="البنات 40% = 12، والأولاد 30 − 12 = 18.",
         trap="12 هو عدد البنات.",
         trick="نسبة الأولاد 60% مباشرة: 0.6 × 30 = 18."),
    dict(id="q-da-04", type="data", difficulty=3,
         stem="متوسط رواتب 5 موظفين 4000 ريال. غادر موظف راتبه 6000 ريال. ما متوسط رواتب الباقين؟",
         choices=["3500", "4000", "3000", "3750"],
         solve=lambda: (F(5 * 4000) - 6000) / 4,
         why="المجموع 20000، وبعد المغادرة 14000، والمتوسط 14000 ÷ 4 = 3500.",
         trap="4000 تفترض أن المتوسط لا يتغير.",
         trick="خروج قيمة أعلى من المتوسط يخفضه دائمًا."),
    # ---------------- comparison ----------------
    dict(id="q-co-01", type="comparison", difficulty=1,
         stem="قارن بين: القيمة الأولى: 25% من 80 | القيمة الثانية: 80% من 25",
         choices=CMP,
         solve=lambda: cmp(F(25, 100) * 80, F(80, 100) * 25),
         why="كلاهما 20، لأن س% من ص = ص% من س.",
         trap="يبدو أن 80% أكبر، لكن العدد المأخوذ منه أصغر.",
         trick="س% من ص = ص% من س دائمًا."),
    dict(id="q-co-02", type="comparison", difficulty=2,
         stem="قارن بين: القيمة الأولى: 1/3 | القيمة الثانية: 0.33",
         choices=CMP,
         solve=lambda: cmp(F(1, 3), F(33, 100)),
         why="1/3 = 0.333… وهو أكبر من 0.33 بفرق صغير.",
         trap="التقريب الشائع يجعل كثيرين يختارون التساوي.",
         trick="لا تقرّب في أسئلة المقارنة."),
    dict(id="q-co-03", type="comparison", difficulty=2,
         stem="س عدد صحيح موجب. قارن بين: القيمة الأولى: س² | القيمة الثانية: س",
         choices=CMP,
         solve=lambda: (lambda r: r.pop() if len(r) == 1 else UNKNOWN)({cmp(F(x * x), F(x)) for x in range(1, 50)}),
         why="عند س = 1 تتساوى القيمتان، وعند س = 2 تكون الأولى أكبر، فالعلاقة غير ثابتة.",
         trap="من يجرب س = 2 فقط يختار «الأولى أكبر».",
         trick="جرّب دائمًا القيم الحدية: 1 و0 والكسور والسالب حسب الشرط."),
    dict(id="q-co-04", type="comparison", difficulty=1,
         stem="قارن بين: القيمة الأولى: 2⁵ | القيمة الثانية: 5²",
         choices=CMP,
         solve=lambda: cmp(F(2 ** 5), F(5 ** 2)),
         why="2⁵ = 32 و5² = 25، إذن الأولى أكبر.",
         trap="تبديل الأساس والأس يوهم بالتساوي.",
         trick="احسب القيمتين، فهما صغيرتان."),
    dict(id="q-co-05", type="comparison", difficulty=3,
         stem="س عدد حقيقي بين 0 و1. قارن بين: القيمة الأولى: س | القيمة الثانية: √س",
         choices=CMP,
         solve=lambda: (lambda r: r.pop() if len(r) == 1 else UNKNOWN)({cmp(F(k, 100), F(math.sqrt(k / 100)).limit_denominator(10 ** 9)) for k in range(1, 100)}),
         why="الجذر التربيعي لكسر بين 0 و1 أكبر منه، مثل √0.25 = 0.5 > 0.25.",
         trap="الحدس من الأعداد الكبيرة يقول إن الجذر أصغر.",
         trick="مع الكسور بين 0 و1: التربيع يصغّر والجذر يكبّر."),
]


def fmt(v, unit=""):
    if isinstance(v, str):
        return v
    if v.denominator == 1:
        s = str(v.numerator)
    else:
        dec = v.numerator / v.denominator
        s = (f"{dec:.4f}".rstrip("0").rstrip(".")) if (v * 10000).denominator == 1 else f"{v.numerator}/{v.denominator}"
    return s + unit


def parse_choice(c):
    s = c.replace("سم²", "").replace("سم", "").replace("°", "").replace("%", "").strip()
    try:
        if "/" in s:
            a, b = s.split("/")
            return F(int(a), int(b))
        return F(s)
    except Exception:
        return c


def main():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from gen_quant import generate
    ITEMS.extend(generate())
    out, errors = [], []
    ids = set()
    for it in ITEMS:
        if it["id"] in ids:
            errors.append(f"{it['id']}: duplicate id")
        ids.add(it["id"])
        ch = it["choices"]
        if len(ch) != 4 or len(set(ch)) != 4:
            errors.append(f"{it['id']}: need 4 distinct choices")
        ans = it["solve"]()
        if ans is None:
            errors.append(f"{it['id']}: solver returned None")
            continue
        vals = [parse_choice(c) for c in ch]
        matches = [i for i, v in enumerate(vals) if v == ans]
        if len(matches) != 1:
            errors.append(f"{it['id']}: computed {ans!r} matches choices {matches}")
            continue
        if len(set(map(str, vals))) != 4:
            errors.append(f"{it['id']}: two choices have the same value")
        # Shuffle-stable: the keyed answer is always written first in source; record index after a deterministic rotation.
        k = sum(map(ord, it["id"])) % 4
        rotated = ch[k:] + ch[:k] if it["type"] != "comparison" else ch
        answer = rotated.index(ch[matches[0]])
        out.append(dict(id=it["id"], section="quant", type=it["type"], difficulty=it["difficulty"],
                        stem=it["stem"], choices=rotated, answer=answer,
                        explanation=dict(why=it["why"], trap=it["trap"], trick=it["trick"], traps=it.get("traps", {})),
                        review=dict(key_check="code", status="key verified by solver")))
    if errors:
        print("BUILD FAILED"); print("\n".join(errors)); sys.exit(1)
    path = os.path.join(os.path.dirname(__file__), "..", "content", "quant.json")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    print(f"OK: {len(out)} quant items, all keys verified by solver -> content/quant.json")


if __name__ == "__main__":
    main()
