# Audit: Clearline business case + preview (8 Dec 2026)

Auditor, clean context. Inputs: `ideas/2026-12-08/clearline-business-case.md`, `playbooks/business-plan-template.md`, `ideas/2026-12-08/previews/clearline.html`.

**Verdict: FIX** (small fixes; no aviation errors in the answers, no maths errors).

## 1. Claims checked (sources opened)
| Claim | Status | Note |
|---|---|---|
| UAG tests 63,935 / 67,576 / 73,914 (2023-25) | VERIFIED | thedroneu.com table, cites FAA test statistics; page says tests not people |
| Pass rate 87.07% / 84.20% / 82.96% | VERIFIED | same source |
| ~$175 per test | VERIFIED | FAA FAQ: "approximately $175" for the initial test |
| DPGS $299 | VERIFIED | own site; also offers a free practice test (matches Risks) |
| Pilot Institute $249, DLA $199 | VERIFIED | Drone Girl, 12 Nov 2025 (updated May 2026); DLA $149 with coupon |
| Part 107 Exam Center 4.6 from 636 ratings | VERIFIED | App Store |
| "$9.99 all-exams pack" | WRONG (wording) | Store lists "All Exams Subscription $9.99"; it is a subscription, not a one-off pack. $4.99 exam / $2.99 topic packs VERIFIED |
| Test: 60 questions, 2 h, 70% | VERIFIED, UNCITED | Drone Launch Academy page: 60 scored (plus unscored items), 120 min, 42/60. No citation in case |
| ~65K candidates/yr "74K less retakes" | UNSUPPORTED (assumption) | Basis not shown. Fails in 2025 were ~12.6K, so ~61-65K is plausible; label as assumption and show the sum |
| Recurrent training free, every 24 months | Correct, uncited | OK as is |
| Part 108 BVLOS "in progress" | VERIFIED | NPRM Aug 2025; still no final rule (uavcoach.com, 2026) |

## 2. Revenue maths
- Net per sale: 39 - (3.90 + 0.50) - (1.13 + 0.30) = $33.17. OK.
- 12-month: 195 x 33 = $6.4K; 650 x 33 = $21.5K; 1,300 x 33 = $42.9K. All OK, labelled as assumptions.
- 3-month ($0.5K / $2K / $5K): no basis given (template item 4 requires one). Implied ~15 / ~60 / ~150 sales; state that and why (SEO ramp).

## 3. Preview Q array (14 CFR 107.41, 107.51; sectional conventions)
- Q1 Riverton elevation 1,047 ft MSL: correct; data block order (elev, L, runway in hundreds, UNICOM) and the distractors are right.
- Q2 Class D ceiling [32] = 3,200 MSL: correct. **Fix wording** of the AGL trap: "Only obstacle heights in brackets ( ) are AGL" confuses because the ceiling itself is drawn with square brackets. Use "in parentheses ( )". Also "chart altitudes are MSL" should say "airspace and obstacle-top figures are MSL" (the vignette's 700 ft is AGL).
- Q3 ATC authorization in Class D (107.41), LAANC/DroneZone, not radio: correct.
- Q4 tower 1452 (405), within 400 ft radius -> 805 ft AGL (107.51(b)): correct; distractors correct.
- Q5 Class C shelf 40/15 -> floor 1,500 MSL: correct notation. Optional realism: shelf floor is only ~690 ft above Halstead's 812 ft field; real shelves are usually ~1,200 AGL (e.g. 20) and ceilings ~4,000 AGL (e.g. 48). Not wrong for a drill.
- Q6 magenta vignette, 300 AGL -> Class G, no authorization: correct.
- Chart note "every drill matches what you see on exam day": overclaim. Say "uses the same FAA test-supplement figures you get at the test".

## 4. Fixes required before Feras
1. Case s.2: "$9.99 all-exams pack" -> "$9.99 all-exams subscription"; s.4 "$10 store apps" -> "$10 store subscriptions/packs".
2. Case s.5: cite the test-format source (60 scored questions, 120 min, 70%).
3. Case s.3: show the 65K basis as a labelled assumption (73.9K tests less ~12.6K failed attempts ~ 61K; round and say so).
4. Case s.4: give the basis for the 3-month figures (sales counts x $33, SEO ramp).
5. Preview Q2: "brackets ( )" -> "parentheses ( )"; tighten the "chart altitudes are MSL" line.
6. Preview note: replace "matches what you see on exam day" as above.
Optional: Halstead shelf/ceiling numbers for realism; mention DLA's $149 coupon price.
