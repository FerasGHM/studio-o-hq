"""Parameterised quant templates. Each template makes variants with a seeded RNG.
The answer is computed in code; distractors come from the typical student errors
named in the explanation. build_quant.py verifies every variant like a hand item
and drops any variant whose distractors collide with the answer or each other.
"""
from fractions import Fraction as F
import random

VARIANTS = 6


def fnum(v):
    v = F(v)
    if v.denominator == 1:
        return str(v.numerator)
    if (v * 100).denominator == 1:
        return f"{float(v):.2f}".rstrip("0").rstrip(".")
    return f"{v.numerator}/{v.denominator}"


def counted(n, one, two, few, many):
    """Arabic counted noun: 1 / 2 / 3-10 plural / 11+ singular accusative."""
    if n == 1: return one
    if n == 2: return two
    if 3 <= n <= 10: return f"{n} {few}"
    return f"{n} {many}"


NOUNS = {  # singular genitive, dual (accusative/genitive), plural, singular accusative (tamyiz 11-99)
    "hour": ("ساعة", "ساعتين", "ساعات", "ساعة"),
    "box": ("علبة", "علبتين", "علب", "علبة"),
    "riyal": ("ريال", "ريالين", "ريالات", "ريالًا"),
    "visitor": ("زائر", "زائرين", "زوار", "زائرًا"),
}


def cnt(n, noun):
    """Number + counted noun with Arabic agreement (tamyiz al-adad).
    1 and 2 are written as words; 3-10 take the genitive plural; 11-99 the accusative
    singular; round hundreds/thousands the genitive singular. For n > 100 the last two
    digits decide (x03-x10 plural, x11-x99 accusative singular)."""
    sg, du, pl, acc = NOUNS[noun]
    if n == 1: return sg + " واحد" + ("ة" if sg.endswith("ة") else "")
    if n == 2: return du
    r = n % 100
    if n > 100 and r in (1, 2): return f"{n} {sg}"
    if 3 <= r <= 10: return f"{n} {pl}"
    if 11 <= r <= 99: return f"{n} {acc}"
    return f"{n} {sg}"  # r == 0: 100, 200, 1000 ...


def hrs(n): return cnt(n, "hour")
def boxes(n): return cnt(n, "box")


def T(id_, type_, diff, stem, ans, wrong, why, trap, trick, unit=""):
    """wrong: list of (value, reason) - reason explains the student error that leads to it."""
    return dict(id=id_, type=type_, difficulty=diff, stem=stem,
                choices=[fnum(ans) + unit] + [fnum(w) + unit for w, _ in wrong],
                traps={fnum(w) + unit: why_w for w, why_w in wrong},
                solve=(lambda a=F(ans): a), unit=unit, why=why, trap=trap, trick=trick)


def percent_of(r, i):
    p = r.choice([10, 15, 20, 25, 30, 40, 60, 75]); n = r.choice([40, 60, 80, 120, 160, 200, 240, 360])
    a = F(p, 100) * n
    return T(f"g-pct-{i}", "arithmetic", 1, f"ما قيمة {p}% من {n}؟", a, [(a * 10, "ضربت في النسبة كعدد صحيح ونسيت القسمة على 100 كاملة."), (n - a, "هذا الباقي بعد طرح النسبة، لا النسبة نفسها."), (a + 10, "قريب من الجواب لكنه ناتج خطأ حسابي؛ احسب 10% ثم اضرب.")],
             f"{p}% من {n} = {p}/100 × {n} = {fnum(a)}.",
             f"{fnum(n - a)} هي الباقي بعد طرح النسبة وليست النسبة نفسها.",
             "احسب 10% أولًا ثم اضرب.")


def percent_change(r, i):
    a = r.choice([40, 50, 80, 120, 150, 200, 250]); p = r.choice([10, 20, 25, 40, 50]); b = a + a * p // 100
    if (b - a) * 100 % a or (b - a) * 100 % b: return None
    if (a, p) in ((80, 25), (120, 25)): return None  # same numbers as hand items q-ar-03, q-da-02
    ans = F(b - a, a) * 100
    return dict(id=f"g-chg-{i}", type="data", difficulty=2,
                stem=f"ارتفع عدد زوار موقع من {a} إلى {cnt(b, 'visitor')}. ما نسبة الزيادة؟",
                choices=[fnum(ans) + "%", fnum(F(b - a, b) * 100) + "%", fnum(F(b, a) * 100) + "%", fnum(ans * 2) + "%"],
                traps={fnum(F(b - a, b) * 100) + "%": f"قسمت على القيمة الجديدة {b} بدل الأصلية {a}.",
                       fnum(F(b, a) * 100) + "%": "هذه نسبة القيمة الجديدة إلى القديمة، لا نسبة الزيادة.",
                       fnum(ans * 2) + "%": "ضاعفت النسبة؛ راجع القسمة."},
                solve=lambda v=ans: v, unit="%",
                why=f"الزيادة {b - a}، ونسبتها إلى القيمة الأصلية {a} تساوي {fnum(ans)}%.",
                trap=f"{fnum(F(b - a, b) * 100)}% تنتج عن القسمة على القيمة الجديدة {b}.",
                trick="نسبة التغير = التغير ÷ القيمة الأصلية.")


def unit_rate(r, i):
    k = r.choice([3, 4, 5, 6]); u = r.choice([3, 4, 6, 7, 8, 9]); m = r.choice([7, 9, 11, 12, 15])
    if m == k: return None
    c = k * u; ans = u * m
    return T(f"g-rate-{i}", "arithmetic", 1, f"ثمن {boxes(k)} {cnt(c, 'riyal')}. كم ثمن {boxes(m)}؟", ans, [(c * m // k + u, "أضفت ثمن علبة زائدة؛ راجع الضرب في عدد العلب."), (k * m, "ضربت عدد العلب في بعضها بدل سعر العلبة."), (c + m, "جمعت الثمن وعدد العلب، ولا معنى لجمعهما.")],
             f"ثمن العلبة {c} ÷ {k} = {u}، إذن ثمن {boxes(m)} = {cnt(ans, 'riyal')}.",
             f"{k * m} تأتي من ضرب عدد العلب في بعضها بدل سعر الوحدة.",
             "أوجد سعر الوحدة ثم اضرب.")


def avg_add(r, i):
    n = r.choice([3, 4, 5, 6]); a = r.choice([10, 12, 15, 20, 24]); x = r.choice([a + n + 1, a + 2 * (n + 1), a - (n + 1)])
    ans = F(n * a + x, n + 1)
    if ans.denominator != 1: return None
    return T(f"g-avg-{i}", "arithmetic", 2, f"متوسط {n} أعداد هو {a}. أضيف إليها العدد {x}. ما المتوسط الجديد؟",
             ans, [(F(a + x, 2), "حسبت متوسط القيمتين فقط وتجاهلت عدد الأعداد."), (F(n * a + x, n), "قسمت على العدد القديم ونسيت أن عدد القيم زاد واحدًا."), (a, "افترضت أن المتوسط لا يتغير بإضافة عدد.")],
             f"المجموع القديم {n * a}، والجديد {n * a + x}، والمتوسط {n * a + x} ÷ {n + 1} = {fnum(ans)}.",
             f"{fnum(F(a + x, 2))} هي متوسط {a} و{x} فقط، وتتجاهل عدد القيم.",
             "حوّل المتوسط إلى مجموع.")


def discounts(r, i):
    p = r.choice([10, 20, 25, 30, 40, 50]); q = r.choice([10, 20, 50])
    if (p, q) == (20, 10): return None  # same as hand item q-ar-08
    ans = (1 - F(100 - p, 100) * F(100 - q, 100)) * 100
    return dict(id=f"g-disc-{i}", type="arithmetic", difficulty=3,
                stem=f"خُصم {p}% من سعر سلعة، ثم خُصم {q}% من السعر بعد الخصم. ما نسبة الخصم الكلية؟",
                choices=[fnum(ans) + "%", fnum(p + q) + "%", fnum(ans + 5) + "%", fnum(abs(p - q) or 5) + "%"],
                traps={fnum(p + q) + "%": "جمعت النسبتين، لكن الخصم الثاني على سعر أقل.",
                       fnum(ans + 5) + "%": "خطأ حسابي؛ افترض السعر 100 واحسب خطوة بخطوة.",
                       fnum(abs(p - q) or 5) + "%": "طرحت النسبتين، ولا معنى لذلك في الخصم المتتالي."},
                solve=lambda v=ans: v, unit="%",
                why=f"افترض السعر 100: بعد {p}% يصبح {100 - p}، وبعد {q}% منه يصبح {fnum(F(100 - p) * F(100 - q, 100))}، فالخصم الكلي {fnum(ans)}%.",
                trap=f"{p + q}% تجمع النسبتين، لكن الخصم الثاني محسوب على سعر أقل.",
                trick="افترض أن السعر 100.")


def work_rate(r, i):
    a, b = r.choice([(4, 12), (10, 15), (6, 12), (20, 30), (8, 24), (12, 24)])  # unordered, none equal to hand item q-ar-10 (6, 3)
    ans = 1 / (F(1, a) + F(1, b))
    return T(f"g-work-{i}", "arithmetic", 3, f"تملأ حنفية حوضًا في {hrs(a)}، وتملؤه أخرى في {hrs(b)}. في كم ساعة تملآنه معًا؟",
             ans, [(F(a + b, 2), "أخذت متوسط الزمنين، والعمل المشترك أسرع من الأسرع منهما."), (a + b, "جمعت الزمنين، وهذا يعني أن العمل معًا أبطأ، وهو غير منطقي."), (abs(a - b), "طرحت الزمنين؛ الصحيح جمع معدلي العمل في الساعة.")],
             f"في الساعة تملآن 1/{a} + 1/{b} = {fnum(1 / ans)} من الحوض، إذن الزمن " + (hrs(int(ans)) if F(ans).denominator == 1 else f"{fnum(ans)} ساعة") + ".",
             "متوسط الزمنين خطأ شائع، والعمل المشترك أسرع من الأسرع منهما.",
             f"الجواب يجب أن يكون أقل من {min(a, b)}، فاستبعد ما سواه.")


def speed(r, i):
    v = r.choice([40, 60, 75, 80, 90, 100, 120]); t1 = r.choice([2, 3, 4]); t2 = r.choice([5, 6, 7])
    return T(f"g-spd-{i}", "arithmetic", 2, f"قطعت سيارة {v * t1} كم في {hrs(t1)}. كم كيلومترًا تقطع في {hrs(t2)} بالسرعة نفسها؟",
             v * t2, [(v * t1 + t2, "جمعت المسافة والزمن، والصحيح الضرب في السرعة."), (v * t2 + v, "أضفت ساعة زائدة؛ راجع عدد الساعات."), (v * t1 * t2, "ضربت المسافة كلها في الزمن الجديد بدل السرعة.")],
             f"السرعة {v * t1} ÷ {t1} = {v} كم/س، والمسافة {v} × {t2} = {v * t2} كم.",
             f"{v * t1 * t2} تضرب المسافة كلها في الزمن الجديد.",
             "المسافة = السرعة × الزمن.")


def rect(r, i):
    l = r.choice([6, 7, 9, 11, 12, 15]); w = r.choice([3, 4, 5, 8])
    if l == w: return None
    return T(f"g-rect-{i}", "geometry", 1, f"مستطيل طوله {l} سم وعرضه {w} سم. ما محيطه؟", 2 * (l + w),
             [(l * w, "هذه المساحة لا المحيط."), (l + w, "هذا نصف المحيط؛ اضرب في 2."), (2 * l + w, "ضاعفت الطول ونسيت مضاعفة العرض.")], f"المحيط = 2 × ({l} + {w}) = {2 * (l + w)} سم.",
             f"{l * w} هي المساحة لا المحيط.", "المحيط جمع، والمساحة ضرب.", unit=" سم")


def pyth(r, i):
    a, b, c = r.choice([(3, 4, 5), (5, 12, 13), (8, 15, 17), (7, 24, 25)]); k = r.choice([1, 2, 3])
    a, b, c = a * k, b * k, c * k
    return T(f"g-pyth-{i}", "geometry", 2, f"مثلث قائم ضلعا القائمة فيه {a} سم و{b} سم. ما طول الوتر؟", c,
             [(a + b, "جمعت الضلعين، والوتر أقصر من مجموعهما دائمًا."), (c + k, "خطأ في الجذر؛ راجع مربعات الأضلاع."), (b + 1, "تخمين قريب من الضلع الأطول؛ احسب بفيثاغورس.")], f"الوتر² = {a}² + {b}² = {c * c}، إذن الوتر = {c} سم.",
             f"{a + b} تجمع الضلعين، والوتر أقصر من مجموعهما دائمًا.",
             "احفظ الثلاثيات: 3،4،5 و5،12،13 و8،15،17 ومضاعفاتها.", unit=" سم")


def circle(r, i):
    rr = r.choice([7, 14, 21, 28, 35])
    area = F(22, 7) * rr * rr; circ = 2 * F(22, 7) * rr
    return T(f"g-circ-{i}", "geometry", 2, f"دائرة نصف قطرها {rr} سم. ما مساحتها؟ (اعتبر π = 22/7)", area,
             [(circ, "هذا المحيط (2πنق) لا المساحة."), (area * 2, "ضاعفت المساحة؛ القانون π × نق² دون ضرب في 2."), (F(22, 7) * rr, "ضربت π في نصف القطر دون تربيعه.")], f"المساحة = π × نق² = 22/7 × {rr * rr} = {fnum(area)} سم².",
             f"{fnum(circ)} هي المحيط لا المساحة.", "مع نصف قطر من مضاعفات 7 اختصر السبعة أولًا.", unit=" سم²")


def triangle_angle(r, i):
    a = r.choice([35, 40, 45, 55, 65, 70]); b = r.choice([30, 50, 60, 75, 80])
    return T(f"g-ang-{i}", "geometry", 1, f"في مثلث، قياس زاويتين {a}° و{b}°. ما قياس الزاوية الثالثة؟", 180 - a - b,
             [(a + b, "هذا مجموع الزاويتين المعطاتين لا الثالثة."), (360 - a - b, "استخدمت 360° وهي مجموع زوايا الشكل الرباعي."), (90 - a if a < 90 else 10, "افترضت أن المثلث قائم الزاوية دون معطى.")],
             f"مجموع زوايا المثلث 180°، و180 − {a + b} = {180 - a - b}°.",
             f"{a + b}° هي مجموع الزاويتين المعطاتين.", "مجموع زوايا المثلث 180°.", unit="°")


def linear(r, i):
    a = r.choice([2, 3, 4, 5, 6]); x = r.choice([3, 4, 6, 7, 9]); b = r.choice([5, 7, 8, 11])
    c = a * x + b
    return T(f"g-lin-{i}", "algebra", 1, f"إذا كان {a}س + {b} = {c}، فما قيمة س؟", x,
             [(c - b, "هذه قيمة المعامل × س لا س؛ اقسم على المعامل."), (F(c + b, a), "جمعت العدد الثابت بدل طرحه عند نقله."), (x + 1, "خطأ حسابي؛ عوّض الجواب في المعادلة لتتأكد.")],
             f"{a}س = {c} − {b} = {c - b}، إذن س = {x}.",
             f"{c - b} هي قيمة {a}س وليست س.", "جرّب الخيارات في المعادلة.")


def system(r, i):
    x = r.choice([5, 6, 7, 8, 9]); y = r.choice([1, 2, 3, 4])
    s, d = x + y, x - y
    return T(f"g-sys-{i}", "algebra", 2, f"إذا كان س + ص = {s} و س − ص = {d}، فما قيمة س × ص؟", x * y,
             [(s * d, "ضربت المجموع في الفرق مباشرة."), (s + d, "هذه قيمة 2س لا حاصل الضرب."), (x * x, "ربّعت س بدل ضربها في ص.")],
             f"بالجمع: 2س = {s + d} فـ س = {x}، ثم ص = {y}، وحاصل الضرب {x * y}.",
             f"{s * d} هي حاصل ضرب {s} × {d} مباشرة.", "اجمع المعادلتين لتحذف ص.")


def median(r, i):
    vals = r.sample([55, 60, 65, 70, 72, 75, 80, 85, 88, 90, 95], 5)
    srt = sorted(vals); med = srt[2]; mean = F(sum(vals), 5)
    return T(f"g-med-{i}", "data", 1, "درجات طالب في 5 اختبارات: " + "، ".join(map(str, vals)) + ". ما الوسيط؟", med,
             [(mean, "هذا المتوسط الحسابي لا الوسيط."), (vals[2] if vals[2] != med else srt[3], "أخذت القيمة الوسطى قبل الترتيب."), (srt[4], "هذه أكبر قيمة لا الوسطى.")],
             "بعد الترتيب: " + "، ".join(map(str, srt)) + f"، والقيمة الوسطى {med}.",
             f"{fnum(mean)} هي المتوسط، والقيمة الوسطى قبل الترتيب ليست الوسيط.",
             "رتّب القيم أولًا.")


def ratio(r, i):
    a, b = r.choice([(2, 3), (3, 5), (1, 4), (4, 5), (2, 5), (3, 7)]); k = r.choice([4, 6, 8, 10, 12])
    n = (a + b) * k
    return T(f"g-ratio-{i}", "arithmetic", 2, f"قُسّم مبلغ {cnt(n, 'riyal')} بين أخوين بنسبة {a} : {b}. كم نصيب الأكبر حظًا؟",
             b * k, [(a * k, "هذا نصيب الأصغر."), (F(n, b), "قسمت المبلغ على جزء واحد من النسبة بدل مجموع الأجزاء."), (F(n, 2), "قسمت المبلغ بالتساوي وتجاهلت النسبة.")],
             f"عدد الأجزاء {a + b}، والجزء {n} ÷ {a + b} = {k}، ونصيب الأكبر {b} × {k} = {b * k}.",
             f"{a * k} هو نصيب الأصغر.", "اجمع أجزاء النسبة ثم أوجد قيمة الجزء الواحد.")


CMP = ["القيمة الأولى أكبر", "القيمة الثانية أكبر", "القيمتان متساويتان", "المعطيات غير كافية"]


def frac_cmp(r, i):
    a, b, c, d = r.choice([(3, 4, 5, 7), (2, 3, 5, 8), (4, 9, 3, 7), (5, 6, 7, 9), (3, 8, 2, 5), (7, 10, 2, 3), (5, 8, 10, 16)])
    x, y = F(a, b), F(c, d)
    res = CMP[0] if x > y else CMP[1] if y > x else CMP[2]
    return dict(id=f"g-fcmp-{i}", type="comparison", difficulty=2,
                stem=f"قارن بين: القيمة الأولى: {a}/{b} | القيمة الثانية: {c}/{d}", choices=CMP,
                solve=lambda v=res: v,
                why=f"بالضرب التبادلي: {a} × {d} = {a * d} و{c} × {b} = {c * b}، إذن {res}.",
                trap="المقارنة بالبسط أو المقام وحده تضلل.",
                trick="اضرب تبادليًا: بسط الأول × مقام الثاني مقابل بسط الثاني × مقام الأول.")


TEMPLATES = [percent_of, percent_change, unit_rate, avg_add, discounts, work_rate, speed, rect, pyth, circle,
             triangle_angle, linear, system, median, ratio, frac_cmp]


def generate(seed=2026):
    r = random.Random(seed)
    out, stems = [], set()
    for t in TEMPLATES:
        made, tries = 0, 0
        while made < VARIANTS and tries < 60:
            tries += 1
            it = t(r, made + 1)
            if it is None or it["stem"] in stems:
                continue
            ch = it["choices"]
            if len(set(ch)) != 4:
                continue
            stems.add(it["stem"]); out.append(it); made += 1
    return out
