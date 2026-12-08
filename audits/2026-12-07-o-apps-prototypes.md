# Audit: O Apps prototypes (Durba, Khatma) and plan marketing truth

Date: 2026-12-07. Auditor, clean context. Branch `claude/project-thread-eylhaq`. Bars used: `ventures/o-apps/quality/qudurat-app.md`, `ventures/o-apps/quality/khatma-app.md`, `skills/quality-bar` section 2. I read only the bars, the outputs, the plan and the research scan. I did not read the generator code. No product files were edited.

## Verdicts

| # | Output | Verdict | Blocking reasons (short) |
| --- | --- | --- | --- |
| 1a | Durba verbal bank (20 items) | **REWORK** | 1 item has two defensible answers and a duplicated choice word (v-ce-02). Bar requires native Saudi review before release, and that has not happened. Items are easier than the real GAT: no difficulty 3, a very short passage, trivial odd-one-out sets. |
| 1b | Durba quant bank (121 items) | **REWORK** (small) | All 121 keys are correct (I re-solved every item). There are 11 Arabic counted-noun errors in generated items, 1 wrong trap explanation (q-ge-04), 4 near-duplicate items, and 1 pair of mirrored items. |
| 2 | Durba app UX | **REWORK** | The "why the wrong answer tempts" text ignores the choice the student actually made. The one reading passage repeats in every set. The 55/45 claim does not match the 6/4 sets actually served. A counted-noun error appears on the result screen. |
| 3 | Khatma app | **REWORK** | The core loop does not work across devices: a member who opens the link sees "لم نجد هذه الختمة". "Notify me" promises to notify but collects no contact, and its click is stored only on the organiser's own phone, so it cannot be measured. The share card has a counted-noun error ("١ مشاركًا"). Tone and religious terms are respectful and correct. |
| 4 | `ventures/o-apps/plan.md` marketing truth | **REWORK** | It sells "AI" that the product does not contain. It omits the competitor's 4.3★ rating. The RevenueCat medians have no source. "Incumbents are static" contradicts our own bar file. |

Nothing earns KILL. Nothing is SHIP: by the bar, being below it is never SHIP, tests included. Per "First of a kind", both products also go to Feras before any public release.

Would a paying customer accept Durba today? **No.** The bank is 141 items against a target of 300. Verbal is unreviewed and easier than the real exam. There is no mock exam and no score estimate (the bar requires both). It is not competitive with benchmark 5 (15,000+ questions, 120 mock exams). As a free demand-test hook, it becomes acceptable once the fixes below are made.

Would a user accept Khatma today? **No**, because the link cannot be shared between people yet. Once a shared backend is in place, the flow is faster and clearer than a WhatsApp list.

---

## 1a. Verbal items, one row per item

| id | Key | Verdict | Problem | Suggested fix |
| --- | --- | --- | --- | --- |
| v-an-01 | فرشاة : رسّام | OK | None. The relation (a tool the worker uses) is unique. | None. |
| v-an-02 | طائر : عُش | OK | None. | None. |
| v-an-03 | جوع : شبع | OK | None. | None. |
| v-an-04 | بيضة : طائر | OK (explanation fix) | The trap sentence "والشجرة ليست جزءًا من البذرة" has the logic backwards and reads oddly. | Replace with: «ورقة : غصن» علاقة جزء بكل، أما البذرة فأصلٌ تنشأ منه الشجرة لا جزءٌ منها. |
| v-an-05 | ساعة : وقت | OK | None. | None. |
| v-cm-01 | المرض | OK | None. | None. |
| v-cm-02 | مجتهدًا | OK | None. | None. |
| v-cm-03 | تجمع / تفرّق | OK (weak) | Two choices are exact mirrors of each other (تجمع/تفرّق and تفرّق/تجمع). A test-wise student can narrow to those two without reading. | Replace "تفرّق / تجمع" with a pair that is not a mirror, e.g. "تُبكي / تُسعد". |
| v-cm-04 | وعورة / سالمين | OK | "رغم" without "على" or "من" is accepted modern usage. | Optional: «على الرغم من ...». |
| v-cm-05 | زرع / حصد | OK (explanation fix) | The explanation calls the figure a "تشبيه". It is a metaphor (استعارة). | Write «تعبير مجازي مأخوذ من الزرع والحصاد». |
| v-ce-01 | الإسراف | OK | None. | None. |
| v-ce-02 | تكبّرًا | **MUST FIX** | (1) "ازداد" appears twice in the sentence, so choice "ازداد" does not say which one is meant. (2) A second fix is defensible: change «يجهل» to «يعلم» and the sentence reads coherently («ازداد تكبّرًا لإدراكه سعة ما يعلم»). The item then has two possible errors. | Use the choices «العالِم / علمًا / تكبّرًا / لإدراكه». This drops both "ازداد" and "يجهل" from the choices. |
| v-ce-03 | وفرة | OK | None. | None. |
| v-ce-04 | أرذل | OK | None. | None. |
| v-oo-01 | جزر | OK (explanation fix) | The trap says students may pick البرتقال "because of its colour", but a carrot is also orange, so the sentence works against itself. The set is also far easier than real GAT odd-one-out items. | Change the trap to something real (for example "الموز لاختلاف شكله"). Raise difficulty in the next batch. |
| v-oo-02 | حصان | OK | Weak trap: the lion living in groups is not a classification a student would use. | Optional: give a better trap. |
| v-oo-03 | يمين | OK (grammar) | The explanation says «الأربع جهات», which is colloquial. | Write «الجهات الأربع». |
| v-rc-01 | منافع النخلة وقدرتها على التحمل | OK | None. | None. |
| v-rc-02 | تسقيف البيوت | OK | None. | None. |
| v-rc-03 | تتحمل الجفاف لكن جودة ثمرها ترتبط بالري | OK | None. | None. |

Across the verbal set:
- **Style vs real GAT.** The formats are right: analogy as a pair with pair choices, one or two blanks for completion, contextual error with four in-sentence words, and the passage approach. But every item is difficulty 1 or 2. Real GAT analogies use rarer vocabulary and finer relations (degree, cause and effect, part to whole, with distractors that share the same relation family). The passage is about 60 words. Real passages are longer and carry 3 to 5 questions, including inference and vocabulary-in-context.
  - Fix: add difficulty-3 items in every type and at least 3 more passages of 150 to 250 words.
- **App label.** The app labels odd-one-out as «الارتباط والاختلاف». Check this against current ETEC naming; prep material commonly uses «المفردة الشاذة».
- **Review status.** All 20 items still say "pending native review". The bar requires that review before release, so the verbal bank cannot pass the content gate until it happens, even after the fixes above.

## 1b. Quant items checked

I re-solved all 121 items: the 30 hand-written ones and all 91 generated ones (every member of all 16 g-* families). **Every key is correct.** The answer position spread is balanced (A 32, B 26, C 30, D 33).

Errors found:

| id | Kind | Problem | Fix |
| --- | --- | --- | --- |
| q-ge-04 | Wrong explanation | The trap says "144 تربيع لنصف المحيط". Half the perimeter is 18, and 18² = 324. 144 is actually 36 × 4 (multiplying the perimeter by 4 instead of dividing). | «144 تنتج عن ضرب المحيط في 4 بدل القسمة عليه». |
| g-chg-1 | Grammar | «250 زائر» | «250 زائرًا» |
| g-chg-3 | Grammar | «150 زائر» | «150 زائرًا» |
| g-rate-1 | Grammar (explanation) | «105 ريالًا» | «105 ريالات» |
| g-rate-3 | Grammar (explanation) | «108 ريالًا» | «108 ريالات» |
| g-rate-2, g-rate-6 | Grammar (explanation) | «9 علبة» | «9 علب» |
| g-rate-5 | Grammar (explanation) | «7 علبة» | «7 علب» |
| g-work-2, g-work-3 | Grammar (explanation) | «4 ساعة» | «4 ساعات» |
| g-work-5 | Grammar (explanation) | «6 ساعة» | «6 ساعات» |
| g-work-4 | Grammar (explanation) | «2 ساعة» | «ساعتين» |
| g-ratio-5 | Grammar (stem) | «100 ريالًا» | «100 ريال» |
| g-ratio-1..6 | Wording | «نصيب الأكبر حظًا» is awkward. | «كم نصيب صاحب الحصة الأكبر؟» |
| g-disc-5 = q-ar-08 | Duplicate | Same numbers (20% then 10%). | Drop or reseed g-disc-5. |
| g-work-4 = q-ar-10 | Duplicate | Same numbers (6 h and 3 h). | Drop or reseed. |
| g-chg-2 ≈ q-ar-03 | Duplicate | 80 → 100 in both. | Reseed. |
| g-chg-3 ≈ q-da-02 | Duplicate | 120 → 150 in both. | Reseed. |
| g-work-2 / g-work-3 | Mirror | (12, 6) and (6, 12): the same item. | Reseed one. |
| g-pyth-1, g-pyth-4 | Explanation gap | Built on the 7-24-25 triple, which the trick list (3-4-5, 5-12-13, 8-15-17) leaves out. | Add 7،24،25 to the trick. |
| g-med-2 | Explanation | The list is already sorted (descending), so "the unsorted middle value is not the median" is false here: 80 is the answer. | Shuffle the list in the generator. |
| q-ar-06 | Weak trap | "6 assumes a speed of 66.7" is not a named student error. | Name a real error, e.g. 400 ÷ 80 confused with 400 ÷ 66. |

Coverage note: comparison has only 11 of 121 items. In the real quant section, comparison is a large share. Grow it to at least 20% when scaling to 300.

## 2. Durba app UX (Playwright, 390×844, file://, no console errors)

RTL layout, choice lettering (أ ب ج د), Eastern/Western digit switch, the Arabic decimal mark and the ٪ sign all render correctly. The honesty note ("not ETEC questions; verbal under review") is good.

Bugs, highest first:
1. **The trap text ignores the chosen answer.** The panel is headed «لماذا يغري الخطأ؟» but always shows the item's single trap. Seen: q-al-03, student chose 6, panel explains 16. The bar requires "why the chosen wrong answer tempts".
   - Fix: store one trap per distractor (`trap_by_choice`). Show the generic trap only when the student answered correctly.
2. **The reading passage repeats in every set.** While reading mastery is below 0.7, `pickSet` adds all 3 reading items to every set. In 10 simulated sets (both tracks), the one passage appeared 10 times. After a 2/3 score it comes back the next day with remembered answers.
   - Fix: only serve a passage group the student has not seen. If none is left, skip reading.
3. **The track split claim is not true per set.** The home screen says «55% لفظي و45% كمي، كما في الاختبار». The science track actually serves 6 verbal and 4 quant (60/40). The theory track serves 8/2 (80/20).
   - Fix: say «قريب من توزيع الاختبار», or balance the split across days.
4. **Counted-noun error on the result screen.** «في ١ دقيقة» is wrong.
   - Fix: «في دقيقة واحدة / دقيقتين / N دقائق / N دقيقة». Also make the stat labels («سؤالًا محلولًا», «أيام متتالية») agree with their number, or reword them as «الأسئلة المحلولة» and «أيام متتالية: N».
5. **Offline is not met.** The bar requires offline practice, but Google Fonts loads from the network and there is no service worker or manifest. The app falls back to a system font, so this is a gap, not a crash.
6. **No mock exam and no score estimate,** both required by the bar. The README lists them as next.
7. Minor:
   - Superscripts (², ⁵) stay in Western form when Eastern digits are on.
   - A set that is left halfway is lost, but its answers are already counted in the stats.
   - `aria-live` on the whole `main` makes screen readers re-read every screen.
   - Unlimited «تدريب إضافي» is free, which conflicts with the plan's paywall ("hard paywall on everything beyond the daily set").

## 3. Khatma app (Playwright, two browser contexts)

Tone and terms are good: الجزء، الختمة، موعد الختم، أتممتُ قراءته، تمّت الختمة بفضل الله. There are no leaderboards and no streaks. No Quran text is bundled, and the button opens quran.com/juz/N. The intention line is optional and gently worded. The completion card shows the Hijri (Umm al-Qura) date.

Bugs and gaps:
1. **Blocker: no shared state.** A second browser that opens the share link sees «لم نجد هذه الختمة». The home screen promises «أرسل الرابط في مجموعة الواتساب ... بلا تسجيل», so as built that promise is false.
   - Fix: wire the Supabase store with an atomic claim before any public link goes out.
2. **"Notify me" is not honest yet.**
   - It says «سنخبرك عند إطلاقها إن شاء الله» but collects no phone number or email, so we cannot notify anyone.
   - The click is saved only in the organiser's browser, so the gate metric (at least 3% of creators) cannot be counted.
   - No price is shown, so the click measures curiosity, not willingness to pay.
   - Fix: capture a WhatsApp number or email with consent. Show the intended price («9.99 ريال شهريًا عند الإطلاق»). Log the click server-side. Change the wording to «سجّل اهتمامك وسنراسلك عند الإطلاق».
3. **Counted-noun error on the share card.** «١ مشاركًا» was seen on the generated card. For 3 to 10 people it would read «N مشاركًا», which is also wrong. This card is the main growth loop.
   - Fix: «مشارك واحد / مشاركان / N مشاركين / N مشاركًا», or «عدد المشاركين: N».
4. Button «أحجز الجزء» reads as first person.
   - Fix: imperative «احجز الجزء».
5. Dates are inconsistent: the board shows a Gregorian day/month («الختم ٩/٣») while the card shows Hijri. For Ramadan, show Hijri on both or label each.
6. These bar items are not built yet:
   - reminders before the deadline;
   - choice of unit (hizb or pages);
   - the dua of khatm text, sourced and checked, on the card.
   - Do not advertise these until they exist.
7. Minor:
   - `?new=1` stays in the URL, so the "ready, share now" card keeps showing after reload and after completion.
   - The owner cannot release a part that is marked done. This is fine, but say so in the sheet.
   - When the clipboard API is unavailable, the copy button turns into the raw URL text.

## 4. Marketing truth in plan.md

| Claim in plan | Status | Note and fix |
| --- | --- | --- |
| "four Qudurat/Tahsili prep apps by individual **Saudi** developers in SA top-40 grossing Education (AppBrain, Nov 2026)" | **OVERSTATED** | The research says "individual" (not Saudi) and "prep **or tutoring**". The bar file says benchmarks 1 to 4 "still need hands-on review". Fix: "four Arabic prep or tutoring apps by individual developers (not yet reviewed hands-on)". |
| Jahez $9.99/mo or $39.99/yr; Qodorat $11.99 one-off | Consistent with the bar file | These are not in the cited research scan. Fine as linked. |
| "the biggest free one has 1M+ downloads but a 3.5 average on written reviews" | **MISLEADING BY OMISSION** | The research quotes 4.3★ from 6.2K ratings, with written reviews averaging 3.5. "Biggest free one" is unsupported (no ranking was done). Fix: quote both numbers and drop "biggest". |
| "Incumbents are static question banks" | **CONTRADICTED** | Our own bar lists Jahez with weakness stats and "AI" training. Fix: "most incumbents". |
| "Our wedge is AI: adaptive daily practice and an explanation of every mistake" | **CLAIMS MORE THAN THE PRODUCT DELIVERS** | The prototype has no AI. Explanations are pre-written and adaptivity is a scoring rule. Do not use "AI" in any public post or store copy until a model-generated feature ships. "Explanation of every mistake" is true, but the trap text is not per mistake (UX bug 1). |
| RevenueCat medians 2.1% freemium / 10.7% hard paywall | **UNSUPPORTED** | There is no link, and the figures are not in the research. Add the source or remove them. |
| Planning math 10,000 × 5% × 80 SAR ≈ 40,000 SAR (~$10.7K); bad case ~$4K | VERIFIED (arithmetic) | 40,000 / 3.75 = $10.67K. 200 × 80 = 16,000 SAR = $4.27K. Labelled as assumptions. OK. |
| Gumroad ~13% + $0.80, ~20% on 39 SAR | VERIFIED (arithmetic) | 13% + 0.80/10.40 = 20.7%. The source is a competitor's summary. "Gumroad pays out to Jordan" has no source in the research; confirm it before relying on it. |
| Store fee 15% small business | OK | The official pages are linked. |
| Khatma: "some unmaintained since 2020" | **OVERSTATED** | The research names one app (Khitmah, last update April 2020). Fix: "one unmaintained since 2020". |
| Khatma: "organise your family khatma in a minute" (planned content) | Not yet true | Members cannot join from another device yet (UX bug 3.1). Do not post until the backend is live. |
| Khatma gate: "clearly labelled notify me" | Not measurable as built | See Khatma bug 2. |
| Durba: "300 original questions checked by code and Auditor" | Not yet | 141 items so far. The README states this honestly. |

## Lesson candidates (for `playbooks/`)
1. **Arabic number agreement lint** (evidence: 11 quant errors plus 2 UI errors). Every template and every UI string that prints a number followed by a counted noun must go through one helper for العدد والمعدود (1, 2, 3 to 10, 11 to 99, hundreds). The build should fail on number + noun patterns that do not agree.
2. **Deduplicate generated items against hand-written ones by parameters** (evidence: g-disc-5, g-work-4, g-chg-2, g-chg-3, g-work-2/3).
3. **Contextual-error items need a uniqueness check** (evidence: v-ce-02). For every choice word, try its opposite and confirm the sentence fails. Never offer a word that appears twice in the sentence.
4. **Traps are per distractor, not per item** (evidence: UX bug 1). The bar's "why the chosen wrong answer tempts" needs data at the distractor level.
5. **Shared-link products need the shared backend before the Auditor gate** (evidence: Khatma 3.1). A local-only build cannot show the core loop.
6. **A WTP "notify me" must capture contact, log server-side, and show a price** (evidence: Khatma 3.2). Otherwise it is an unkeepable promise and an unmeasurable metric.
7. **Plans quote sources in full and never call a feature "AI" before it exists** (evidence: plan.md table above).

## GM response (2026-12-07)
Fixed: v-ce-02 choices; explanation fixes v-an-04, v-cm-03 (mirror replaced), v-cm-05, v-oo-01, v-oo-03; q-ge-04 trap; Arabic counted-noun helper `cnt()` used across templates; duplicates and mirrors removed (bank now 118 quant); Durba shows the student's chosen answer, honest 6/4 and 8/2 set wording, one-passage rotation, "دقيقة واحدة" grammar; khatma participant-count grammar and a notify form that captures contact and shows the 49 SAR/year price; plan.md claims corrected (no "AI" claim, 4.3★ included, RevenueCat source linked, "individual" developers, one app unmaintained).
Open: per-distractor traps (lesson 4), harder verbal items plus native Saudi review, khatma shared backend (blocker before any public test). These go back to the Auditor before release.
