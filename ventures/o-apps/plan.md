> **2026-12-08: Durba PARKED by Feras.** Launch ask dropped; code and study kept. O Apps focus moves to daily idea generation (separate thread).

# O Apps: plan (loop 1)

Written: 2026-12-07 by the GM. Evidence: `research/2026-12-07-o-apps-idea-scan.md`, `research/2026-12-07-jordan-rails-and-mobile-apps.md`.

## Approach (revised 2026-12-07 on Feras's direction)
No test versions. Each product launches complete and polished on its own domain, charging from day one, and the market is the test: are people coming, engaging and paying? Kill or keep on those numbers. The web product is the product; a native app is built only if evidence shows the web leaves money on the table (e.g. app-store discovery or retention needing push notifications), not as a default next step. #3 waits.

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
### Plan and gates
| When (Amman time) | Step | Done when |
| --- | --- | --- |
| Done 7 Dec | Product built: adaptive daily set, per-answer explanations, mini mock exam, Auditor review and fixes | In repo |
| 8-11 Dec | Launch setup after the one yes (domain, Cloudflare hosting, Gumroad membership, Supabase products project, TikTok); native Saudi review of verbal items; grow verbal bank; Auditor SHIP | Live on its domain, charging |
| From launch | 2 posts a day on TikTok/Snapchat from the real product | Daily numbers in the database |
| Launch + 14 days | Read the numbers | Decision below |

Read at launch + 14 days (written before launch): keep and scale if ≥ 20 paying subscribers or ≥ 3% of weekly active users paying, with ≥ 300 users and D7 ≥ 15%. Kill if under 100 users and no post over 5K views, or ≥ 300 users and nobody pays. In between: one more 14-day round fixing the weakest link (pricing, checkout or content). A native app is considered only after a keep, if the numbers show the web is the bottleneck.

## Candidate 2: Ramadan group khatma, working name ختمتنا معًا: KILLED 2026-12-07
Killed at study stage: free competitors already do the job (khatma.eu, Quran Club, Telawa), and there's no evidence anyone pays. See `research/2026-12-07-business-study-khatma.md`. The rest of this section is kept for the record.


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
### Plan and gates
The web product is the product (same approach as Durba). It works today with a tested shared backend.
| When | Step | Done when |
| --- | --- | --- |
| By 15 Jan | Launch on its own domain after Durba's setup (same hosting, Supabase products project); its own small launch case | Live |
| 15 Jan - 8 Feb | Ramadan-prep content (TikTok/Reels), mosque and Quran-circle organisers | Khatmas created before Ramadan |
| 25 Jan | Early read: ≥ 50 khatmas created with ≥ 3 members on average, else stop spending effort on it | Decision |
| Eid (~10 Mar) | Final read | Decision below |

Final read: keep (and run a Premium offer) if ≥ 500 khatmas with ≥ 3 members on average and ≥ 3% of organisers leave a contact for Premium; otherwise archive after Ramadan. Native app only if organisers ask for it in numbers. No Quran text bundled; reading links out to Quran.com.

## What Feras gives
One yes per launch case (Durba: ~$165, `durba-launch-case.md`). Setup is done by the GM through the built-in browser; Feras only handles card, ID and 2FA moments in one sitting. Store developer accounts are not needed until a native app is justified.

## Costs
Durba launch ~$165 (see launch case). No live AI cost at launch (explanations are pre-written and checked). Paid content only via an investment case.
