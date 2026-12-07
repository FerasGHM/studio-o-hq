# O Apps: plan (loop 1)

Written: 2026-12-07 by the GM. Evidence: `research/2026-12-07-o-apps-idea-scan.md`, `research/2026-12-07-jordan-rails-and-mobile-apps.md`.

## Approach
Test demand with real product and content before any store build. For each candidate: a working web prototype of the core loop (not a mockup) plus an Arabic content account posting native, useful content that points to it. Store build only for ideas that pass their gate. Two candidates run in parallel; #3 waits.

## Candidate 1: Qudurat/Tahsili practice coach (Saudi students), working name دُربة

### Why it's a good product (evidence)
- Paying demand is proven: four Qudurat/Tahsili prep apps by individual developers sit in the SA top-40 grossing Education chart (AppBrain, Nov 2026), and competitors charge $9.99/month or $39.99/year ([Jahez](https://apps.apple.com/us/app/id1609697872)) or $11.99 one-off ([Qodorat](https://apps.apple.com/app/id1663636321)).
- Recurring, high-stakes need: the GAT decides university admission; five attempts in three years, so students prep repeatedly.
- Most incumbents are question banks (one, Jahez, now claims AI-powered courses); the biggest free one has 1M+ downloads, 4.3★ from 6.2K ratings, but written reviews average 3.5 ([MWM](https://mwm.ai/apps/qys-lqdrt/953441582)). Our wedge: adaptive daily practice and a three-part explanation of every mistake (why, the trap, the faster method). Explanations are written with AI and checked; the app itself does not run live AI yet, and marketing must not say it does.
- We can build it to the bar: quant keys verified by code, verbal reviewed by a native Saudi reviewer.

### How it makes money
- Free: 10-question daily set with full explanations (the hook).
- Paid (hard paywall on everything beyond the daily set): unlimited adaptive practice, full mock exams in the digital format, weakness reports. Prices to test: 39 SAR/month, 99 SAR "until your exam" (3 months). Benchmarked to competitors above.
- Store fee 15% under the small business programs ([Apple](https://developer.apple.com/app-store/small-business-program/), [Google](https://support.google.com/googleplay/android-developer/answer/112622?hl=en)).
- Planning math (assumptions, not forecasts): 10,000 installs in the first 3 months from organic content x 5% paying (between the 2.1% freemium and 10.7% hard-paywall medians in [RevenueCat State of Subscription Apps 2026](https://www.revenuecat.com/state-of-subscription-apps-2026/)) = 500 payers x ~80 SAR net ≈ 40,000 SAR (~$10.7K). Bad case: 2% = ~$4K. AI cost per active user is tracked and must stay under 10% of revenue.

- **Web version charges from day one (GM decision, 2026-12-07).** Checkout via a Gumroad membership (Gumroad pays out to Jordan; it is merchant of record and handles VAT). Gumroad supports monthly and quarterly memberships and 1-week or 1-month free trials ([docs](https://www.mintlify.com/antiwork/gumroad/features/subscriptions)). Access is unlocked with the membership's license key, checked against `/v2/licenses/verify`, which needs no token and returns `subscription_cancelled_at`, `subscription_failed_at` and `subscription_ended_at` ([docs](https://www.mintlify.com/antiwork/gumroad/api/licenses/verify)); the check runs server-side (Supabase edge function) so the key isn't trusted from the browser alone.
- Fees on Gumroad: about 10% + $0.50 plus card processing, roughly 13% + $0.80 per charge ([Checkout Page, a competitor's summary](https://checkoutpage.com/blog/gumroad-fees)). On 39 SAR (~$10.40) that is ~20%, so the 99 SAR quarterly plan is the one we push. Store apps later pay 15%.
- Risk: Gumroad checkout is card/PayPal; many Saudi students use mada. If checkout drop-off is high, add PayTabs (has mada; Jordan merchant) before blaming the product.

### How we market it
- TikTok and Snapchat (Snapchat is big in KSA): daily "سؤال قدرات في 10 ثوانٍ" videos recorded from the real app, speed tricks, common traps; Arabic, Saudi-friendly. Jordan location helps reach MENA feeds.
- Exam-calendar pushes around ETEC registration and test windows.
- Arabic App Store/Play keywords (قدرات، تحصيلي، اختبار القدرات).
- Referral: a free week of Premium for each friend who joins.
- Once a format proves itself organically: Saudi student UGC creators ($15-150 a video) through an investment case.
| When (Doha/Amman time) | Step | Done when |
| --- | --- | --- |
| 8-9 Dec | Research: top 5 prep apps (pricing, paywall, complaints), exam sections and format, test calendar | Quality bar in `quality/qudurat-app.md` |
| 9-12 Dec | Web prototype: 10-question daily set, adaptive, Arabic explanations; 300 original questions checked by code (quant) and by Auditor (verbal) | Auditor SHIP on content accuracy |
| 12-26 Dec | Content test: 2 posts a day (question-of-the-day, speed tricks) on TikTok and Snapchat-style vertical | 14 days of numbers |

Gate at 26 Dec (written now, revised same day to include money): pass if ≥ 20 paying subscribers or ≥ 3% of weekly active users paying, AND ≥ 300 users with D7 retention ≥ 15%. Kill if under 100 users and no post over 5K views, or zero paying users with ≥ 300 users (people use it but won't pay). In between: one more two-week round with the weakest link fixed (pricing, checkout or content).

## Candidate 2: Ramadan group khatma (hard date), working name ختمتنا معًا

### Why it might be a good product (evidence and doubts)
- The job is real and seasonal: families and friends organise group khatmas every Ramadan, usually as a numbered list in a WhatsApp group.
- Existing apps are weak: small and free, and one has not been updated since 2020 (see research addendum).
- Doubt: none of them shows that people pay. This is the riskiest assumption, so the gate tests it directly.

### How it makes money (hypothesis)
- Free for every member, forever (religious practice; no ads).
- Organiser Premium, 9.99 SAR/month or 49 SAR/year: several khatmas at once, recurring monthly khatma, memorial khatma pages, family-branded completion cards.
- Honest read: low revenue per user; the bigger value may be a cheap WhatsApp-viral audience in Saudi/MENA that O Apps can reach again for other apps.

### How we market it
- Built-in loop: every khatma is shared into a WhatsApp group of 10-30 people, and the completion card is shared again.
- TikTok/Reels in the 4 weeks before Ramadan: "organise your family khatma in a minute" from the real product, Ramadan-prep content.
- Mosque and Quran-circle organisers as early users.
| When | Step | Done when |
| --- | --- | --- |
| 8-9 Dec | Research: existing khatma/Quran tracker apps, ratings, gaps; Quran text licence (Tanzil/King Fahd Complex terms) | Bar in `quality/khatma-app.md` |
| 9-14 Dec | Web prototype: create a khatma, invite by link, claim juz', progress card to share | Auditor SHIP |
| 14-28 Dec | Content test (Arabic): khatma invites, progress cards, Ramadan prep | Numbers |
| by 2 Jan | Store build starts if gate passes; Google closed test (12 testers x 14 days) must start by 8 Jan; target live by 25 Jan | Live before 8 Feb |

Gate at 28 Dec: pass if ≥ 150 khatma groups created with ≥ 3 members on average AND a willingness-to-pay signal (≥ 3% of group creators choose a clearly labelled "notify me when Premium launches" option, or ≥ 20 pre-orders/supporters). Kill otherwise (the date does not move). Competitors are free and small (see research addendum), so usage alone does not prove a business. No Quran text bundled in the prototype; it links out to the user's mushaf app.

## Feras's actions
1. Google Play developer account (personal, $25 once). Start now: identity checks take days, and every new app needs 12 testers for 14 days. Line up 12 people with Android phones and Gmail who will install test builds.
2. Apple developer account (individual, $99/year). Enrolment takes days; confirm Jordan in App Store Connect banking.
3. One TikTok account (and Snapchat if easy) for the O Apps Arabic content brand, credentials into the cloud environment secrets, never in chat.
4. Hosting for web prototypes: shared with O Games if that thread sets one up.

## Costs
$124 for store accounts (only spend so far). Claude API cost for AI explanations tracked per active user in the prototype; investment case before any paid content.
