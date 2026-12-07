# Audit: business studies Durba and Khatma (2026-12-07)

Auditor, clean context. Scope: `research/2026-12-07-business-study-durba.md` and `research/2026-12-07-business-study-khatma.md`. Method: `skills/auditor-review` step 2 (open every cited source) and step 4 (investment case). Every link was opened on 2026-12-07; calculations were recomputed. Studies not edited.

Totals: 21 claims checked. 13 VERIFIED, 5 UNSUPPORTED or partly supported, 3 WRONG.

---

## 1. Durba (Qudurat/Tahsili practice coach)

### Claims

| # | Claim | Source | Verdict | Note |
|---|---|---|---|---|
| D1 | GAT carries 30-50% of admission weight | [Keystone](https://www.keystonetutors.com/news/general-aptitude-test-guide) | VERIFIED | Page says "typically 30-50%". It is a tutoring company, not ETEC. |
| D2 | Computer test can be retaken "up to 4-5 attempts" | Keystone (same sentence) | PARTLY SUPPORTED | Keystone says 4 computer attempts, paper only once. [open-exam-prep](https://open-exam-prep.com/blog/qiyas-gat-registration-results-retake-guide-2026) cites the ETEC guide at 5 in total. Cite ETEC directly, or say "4-5 (sources differ)" and add both links. |
| D3 | "Most also sit the Achievement Test (Tahsili)" | none | UNSUPPORTED | No source. |
| D4 | Noon Qudurat programmes cost $99.99-$229.99 | [App Store id1214874641](https://apps.apple.com/us/app/id1214874641) | VERIFIED | IAPs: $99.99, $99.99, $179.99, $229.99. The same store also sells a Noon Plus package at $67.99, which the study omits. |
| D5 | ETEC tested 219,737 students in one paper GAT period, Oct 2021 | [SPA](https://www.spa.gov.sa/2295969) | VERIFIED | First paper period, 25 Safar to 5 Rabi I 1443 (Oct 2021). |
| D6 | 250,000-400,000 unique candidates a year | none (labelled estimate) | ESTIMATE, labelled | Acceptable as labelled. It is the base of the whole market size, so it needs an ETEC or MoE figure before any spend beyond the $165. |
| D7 | Almakhfi was founded 2018, served 250,000+ students, and was acquired by Noon in July 2026 for AI learning paths | [Wamda](https://www.wamda.com/index.php/en/2026/07/noon-academy-acquires-almakhfi-strengthen-saudi-edtech-offering) | VERIFIED | Dated 7 Jul 2026. Wording is "personalised learning journeys powered by AI". |
| D8 | Four individual-developer prep apps are in the SA top-40 grossing Education chart | no link in the study (AppBrain is linked in the idea scan) | PARTLY VERIFIED | Live [AppBrain](https://www.appbrain.com/stats/appstore-rankings/top_grossing/education/sa) shows four individual-developer Arabic apps in the top 40: الموجه #9, مجتهد #17, المعلم الذكي #26 and دال للقدرات #32. Only دال is clearly Qudurat by name, and it is unconfirmed that #26 is exam prep. Add the link and say which four apps. |
| D9 | Saudi in-app revenue grew 43% from Q1 2024 to Q1 2026 | [Sensor Tower](https://sensortower.com/blog/sensor-tower-bidease-2026-middle-east-app-growth-report) | VERIFIED | All categories, not Education. Weak relevance to this product. |
| D10 | Jahez Academy has 15,000+ questions and costs $9.99/month or $39.99/year | [App Store id1609697872](https://apps.apple.com/us/app/id1609697872) | VERIFIED but incomplete | It also sells 3 months at $27.99 and 6 months at $22.99. "Few ratings" refers to the US storefront (2 ratings), which says nothing about Saudi usage. |
| D11 | قياس القدرات: "Reviews average 3.5" | [MWM](https://mwm.ai/apps/qys-lqdrt/953441582) | **WRONG** | Source shows **4.3 from 6.2K ratings**, free with ads. This is a strong, well-liked free competitor, not a weak one. |
| D12 | Gumroad fees are about 13% + $0.80 per charge | [Checkout Page](https://checkoutpage.com/blog/gumroad-fees) | VERIFIED for a US card only | Source: 10% + $0.50 plus Stripe 2.9% + $0.30 = 12.9% + $0.80. It adds **+1.5% for international cards and +1% for currency conversion**, and these apply to Saudi cards. Gumroad keeps all fees on refunds. The source is a competitor's blog and is not Gumroad's own page. |
| D13 | Freemium median download-to-paid is 2.1%; hard paywall median is 10.7% | [RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps-2026/) | VERIFIED | D35 figures, for mobile apps. The freemium top quartile is above 4.5%. |
| D14 | Hosting and database are $0 (Cloudflare Pages, Supabase free) | none | NOT CHECKED / plausible | The Supabase free tier pauses inactive projects and has limits. This is fine at launch scale. |

### Calculation checks (recomputed)

| Item | Study | Recomputed | Verdict |
|---|---|---|---|
| 39 SAR in USD | $10.40 | 39 / 3.75 = $10.40 | OK |
| 99 SAR in USD | $26.40 | 99 / 3.75 = $26.40 | OK |
| Net per monthly charge | $8.25 | US card: 10.40 x 0.871 - 0.80 = $8.26. **Saudi card (+1.5% intl): $8.10. With +1% FX as well: $8.00** | Arithmetic OK; the fee assumption is optimistic for the actual customer |
| Net per 3-month charge | $22.20 | US: $22.19. Saudi intl: $21.80. With FX: $21.54 | Same issue |
| Revenue per payer per cycle (70% on 3 months; monthly payers stay 2 months) | $20.50 | 0.7 x 22.19 + 0.3 x 16.52 = $20.49 (US); **about $19.60-19.90 with Saudi card fees** | OK at US fees; overstated by 3-4% |
| VAT | not mentioned | Saudi VAT is 15%. Gumroad acts as merchant of record and collects tax in many jurisdictions, and whether it collects VAT on top of or inside the 39 SAR is unchecked. If the price is VAT-inclusive, net per payer falls by about 13% to roughly $17. | **Missing** |
| Serviceable market | $750K | 300,000 x 10% x $25 = $750,000 | Arithmetic OK. "10% pay for a digital tool" and "$25" are unsourced estimates. |
| Year-one share, 2-5% | $15K-37K | $15,000-37,500 | OK |
| CAC check | $17-25 | 20K views → 200 visits (1%) → 60 users (30%) → 1.8-3 payers at 3-5% → CAC $16.7-27.8 | Roughly OK. **At the 2.1% median conversion: 1.3 payers, CAC about $40, double the revenue per payer.** The study's own conclusion (paid only above 5%) holds. |
| Scenarios | $820 / $8,200 / $25,600 | 40 x 20.5 = 820; 400 x 20.5 = 8,200; 1,250 x 20.5 = 25,625 | Arithmetic OK. **The labels are wrong:** the "bad" case (2%) is the benchmark median, "base" (4%) is about 2x the median, and "good" (5%) is above the top-quartile threshold of 4.5%. Base 10,000 users is 3.3% of all candidates in 3 months, and "good" is 8.3%. Neither is justified. Base 3-month revenue ($8.2K) is already 22-55% of the stated year-one share. |
| Launch cost | ~$165 | domain $15 + content review $150 = $165 | OK |

### Investment-case problems a sceptical investor would raise
1. **"We compete on price" is false against the closest competitor.** At 39 SAR (~$10.40) a month, Durba costs more than Jahez ($9.99/month, $27.99 for 3 months, $39.99 a year) with 15,000+ questions. Durba has 166 questions (300 target). The "fraction of course prices" point holds only against Noon's live courses.
2. **The content is too thin for a paid "unlimited" tier.** The free tier alone (10 a day) uses up a 300-item bank in 30 days. A premium user can exhaust it in a few sessions. This risk is missing from section 9. The investor will ask how many items the bank needs and what they cost to produce and review.
3. **The best free competitor is misstated** (D11: 4.3 from 6.2K ratings, not 3.5).
4. **The conversion assumptions sit above the benchmark** that the study itself cites (scenario labels).
5. **Fees, VAT and payment friction** (mada, international card fees, VAT, no fee refunds) are only partly reflected. "mada share of card payments" is correctly listed as an open question.
6. Missing risks: most customers are minors (17-19), so parental payment and consent come into play; refunds and chargebacks; changes to ETEC test format; the bank depth noted above.
7. Kill gates are clear and measurable. This is good.

### Global-market check
Durba is Saudi-only by nature: the exam is Saudi. This is a legitimate exception and the study says so. The global part (section 8, "exam markets outside Saudi … to be researched") is a single sentence with no named market or size, yet the study itself calls replication "the upside". Either support it with one or two named exams and their sizes, or state it as an unproven hypothesis.

### Verdict: **FIX**
Exact fixes:
1. Correct the قياس القدرات row: 4.3 from 6.2K ratings, free with ads. Restate the weakness we target, or drop the row.
2. Rewrite the price positioning. Either price at or under Jahez, or argue explicitly why Durba is worth more with fewer questions. Remove "compete on price" unless it is true.
3. Add content depth as a risk, with a target bank size for paid launch and its cost.
4. Relabel the scenarios: 2% = median (base), 4-5% = top quartile (good), and add a below-median bad case. Justify the user counts or cut them.
5. Recompute net per charge with international card fees (about 14.4-15.4% + $0.80) and state the VAT treatment. Use about $19.70 per payer or less.
6. Fix the retake count (4 per Keystone vs 5 per the ETEC guide via open-exam-prep) and add a source for "most also sit Tahsili", or soften it.
7. Add the AppBrain link for the "four apps" claim and name the apps.
8. Add the minors/parental-payment and refund risks.

---

## 2. Khatma Together (group Quran completion)

### Claims

| # | Claim | Source | Verdict | Note |
|---|---|---|---|---|
| K1 | ~2.0 billion Muslims (2020), ~414M in MENA, MENA about a fifth | [Pew](https://www.pewresearch.org/short-reads/2025/06/10/islam-was-the-worlds-fastest-growing-religion-from-2010-to-2020/) | VERIFIED | Exact match. |
| K2 | Muslim Pro has 190M+ downloads | [Muslim Pro](https://www.muslimpro.com/about-us/) | VERIFIED | Company's own claim. |
| K3 | Tarteel has 15M+ downloads and paid features | [TechCabal](https://techcabal.com/2026/02/19/ramadan-apps-muslims-stay-focused-deen/) | VERIFIED | Subscription features are named. |
| K4 | Ramadan 2027 starts about 8 Feb | [The National](https://www.thenationalnews.com/news/uae/2026/10/06/ramadan-2027-uae-dates-eid-al-fitr-holiday/) | VERIFIED | Eid is 9 or 10 Mar, which matches the "~10 Mar" read date. |
| K5 | Khitmitna has under 1K downloads; Hateam has 4 ratings; Khitmah was last updated 2020 | idea-scan addendum (App Store / MWM links) | VERIFIED via addendum | Links are in the addendum and were not re-opened individually. Consistent with search results. |
| K6 | Muslim Pro and Tarteel do not offer group khatma ("TechCabal list") | TechCabal | **UNSUPPORTED** | TechCabal does not mention group khatma at all. An article staying silent is not evidence that the feature is absent. Check the apps themselves. |
| K7 | Group-khatma apps are "tiny" and the niche is possibly "unserved" | addendum | **INCOMPLETE / misleading** | The study misses several direct competitors: **[khatma.eu](https://khatma.eu/?lang=en)**, a free, no-ads web app where members "join and reserve sections without creating an account" (EN/AR/FR); **[Quran Club](https://apps.apple.com/us/app/quran-club/id1105888001)**, with group, shared and live khatams, 4.8 from 44 ratings, free, LaunchGood-linked; **[Telawa](https://apps.apple.com/us/app/id1521928077)**, "create and share Khatma", 4.8 from 49 ratings; **[KhatmApp](https://www.producthunt.com/products/khatmapp)**; **[Hatim Dagit](https://www.github.com/Yusuf-YENICERI/Hatim-Dagit)**, a web app with share links (Turkish); and [Khatmah Connect / eQuran.me](https://chromewebstore.google.com/detail/khatmah-connect-equranme/gfbbbhpaonmjfophfdghfihahicgcoea). All are free and all are small. That supports the "people are content with WhatsApp" reading, not "unserved". |
| K8 | "Our edge: no install and no account for members" | none | **WRONG as a differentiator** | khatma.eu already offers exactly this, free and without ads. |
| K9 | Regional conversion: NA ~2.6-2.8%, W. Europe 2.0% vs India/SEA 0.7-1.4% | [RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps-2026/) | VERIFIED numbers, **misapplied** | The report has two cuts. 2.6% and 1.4% are by *developer HQ*. 2.8% and 0.7% are by *user geography*. W. Europe 2.0% exists only in the developer-HQ cut, so it says nothing about European users' willingness to pay. The figures are also for mobile app subscriptions, not a web tool billed through Gumroad. Cite the user-geography cut only. |
| K10 | 10-30 members per khatma | none (labelled estimate) | ESTIMATE, labelled | Note: a full 30-juz' khatma needs up to 30 people, so this is plausible. |

### Calculation checks

| Item | Study | Recomputed | Verdict |
|---|---|---|---|
| 1,000 organisers x 3% x $13 | $390/yr | $390 gross | OK gross. **Net after Gumroad (13% + $0.80; more on international cards) = $10.51 per payer, or $315/yr.** |
| Organisers needed for $1K/month | ~30,000 | Gross: 12,000 / 0.39 = 30,769. **Net: 12,000 / (0.03 x 10.51) ≈ 38,000** | Understated by about 25% |
| 3% organiser conversion | assumed | The benchmark freemium median is 2.1% (top quartile above 4.5%), and that is for apps whose core value sits behind the paywall. A donation-like premium for a free religious tool is likely lower. | Unsupported; use 1-2% |
| Gates | ≥ 50 khatmas by 25 Jan; ≥ 500 by Eid | Launch 15 Jan, early read 25 Jan, Ramadan starts about 8 Feb | **Timing flaw:** the early kill read falls 2 weeks *before* Ramadan, when organisers are least active. A dormant period could kill the product. Move the early read to about 15 Feb (first week of Ramadan), or make the 25 Jan read about sign-ups and intent only. |

### Investment-case problems
1. **The study admits there is no revenue case** ("small business at best"). This honesty is welcome. The fallback, an "audience asset for a future paid Muslim-lifestyle app", is undefined: it names no product and no consent or retention mechanism, and "no accounts for members" means there is no contact list to market to. As written the audience is not capturable. An investor would reject the asset claim.
2. The differentiation claim fails (K8), and a free competitor with the same proposition exists.
3. Missing risks: privacy of member names and **memorial pages naming deceased people** (GDPR/UK GDPR for the US, UK and EU organisers being targeted); moderation of user-created khatma titles; religious-scholar sign-off on terms; and dependence on a single Ramadan window (one shot a year).
4. Effort cap is good: "cheap to stop", priority behind Durba.

### Global-market check
Respected in intent. The study uses the Pew figure to argue MENA is only a fifth of the market, and launches in Arabic and English aimed at US, UK and EU organisers. Gap: the largest Muslim populations (Indonesia, Pakistan, India, Bangladesh, Nigeria, Turkey) are not served at launch, and the plan adds their languages "only if usage shows demand". Demand cannot show up in a language that isn't offered. At minimum, justify the choice of AR and EN, or add one large-population language (Indonesian or Urdu are cheap to add for a UI with little text). Also note that India/SEA users convert at the lowest rate (0.7%), which supports starting with EN for the Western diaspora if revenue is the goal.

### Verdict: **FIX** (as an audience test; **UNSOUND** if presented as a revenue bet)
Exact fixes:
1. Rewrite Competition: add khatma.eu, Quran Club, Telawa, KhatmApp and Hatim Dagit. Drop "no install, no account" as the edge, or find a real one (for example, the completion card, recurring or monthly khatmas, or memorial pages, after checking whether khatma.eu offers them).
2. Remove the K6 claim, or verify it in the Muslim Pro and Tarteel apps themselves.
3. Fix the RevenueCat citation (user-geography cut only: NA 2.8%, IN/SEA 0.7%; W. Europe is not reported by user geography).
4. Recompute the unit economics net of fees, with a 1-2% conversion. State the organisers needed (≈38,000+ at 3%, more at lower rates).
5. Either define the "audience asset" (what is captured, with what consent, and for which product) or drop it from the justification.
6. Move the early kill read into Ramadan.
7. Add privacy (memorial pages, EU/UK), moderation and one-window seasonality to Risks.

---

## Hallucination and error count
- WRONG: 3 (D11 competitor rating; K8 differentiation; K9 misapplied regional cut, counted as wrong use of a correct source).
- UNSUPPORTED or partly supported: 5 (D2, D3, D8, K6, K7).
- Estimates presented as fact: Durba "~10% paying, ~$25 per cycle" (labelled estimate, OK); content review "$150 per 300 items" (unlabelled); Khatma "Premium ~$12-13/year" (labelled hypothesis, OK).
- Arithmetic errors: none. Assumption errors: Gumroad fees (US card used for Saudi customers), VAT omitted, organiser count computed gross.

## Anything Feras must know
- Durba's closest competitor, Jahez, is cheaper and has about 90x more questions. Durba needs either a lower price or a much deeper bank before paid launch.
- The khatma "no install, no account" idea already exists for free (khatma.eu). It is worth launching only as a cheap Ramadan audience test, and only once its kill read is moved into Ramadan.
