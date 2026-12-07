# Business study: Life in the UK test prep (working name "Settle")

Date: 2026-12-07. Status: GM draft, pending Auditor check. Venture: O Apps, product 2.
Backing scan: research/2026-12-07-o-apps-global-scan.md.

## 1. The opportunity in one paragraph
Everyone applying for UK settlement (ILR) or British citizenship must pass the Life in the UK test: 24 questions from the official handbook, 18 to pass, GBP 50 per attempt, about a quarter fail. Volume is large and rising (347K tests in 2025, ~450K/yr pace in 2026). The question pool is not published, so a good, accurate question bank is real value, and people already pay for it: two Life in the UK apps rank in the UK top-grossing Education charts on both stores. It is the same mechanism as Durba (paid test, costly fail, small price to pass first time), in English, in the UK, with our engine already built.

## 2. Market
- Tests taken (Home Office LUK_01, via [huntukvisasponsors.com](https://huntukvisasponsors.com/life-in-the-uk-test/pass-rate), data published 27 Aug 2026): 2023 276,998; 2024 317,555; 2025 347,203 (pass 74.0%); Jan-Jun 2026 224,663 (pass 75.8%). Counts tests, not people (resits counted again).
- Unique candidates: ~347K x ~0.8 (resits) = ~280K people/yr (GM estimate; pass rate ~74% implies roughly 1.2-1.3 attempts per eventual pass).
- Spend at stake: ~347K x GBP 50 = ~GBP 17M/yr in test fees alone (2025).
- Drivers: settlement and citizenship applications after the 2021-23 visa surge (skilled worker, health and care, Hong Kong BN(O)). Policy: the earned-settlement reform ([gov.uk response, Nov 2026](https://www.gov.uk/government/consultations/earned-settlement/outcome/a-fairer-pathway-to-settlement-government-response-to-the-consultation)) lengthens some routes and promises a refreshed test; no date or new handbook yet ([Connaught Law](https://connaughtlaw.com/life-in-the-uk-test/)).
- Serviceable market (GM estimate): ~280K candidates x ~25% who pay for any prep x ~GBP 10 = ~GBP 700K/yr paid prep spend, before books and courses.

## 3. Customer
Adult migrants in the UK, 25-45, mostly from India, Pakistan, Nigeria, Hong Kong, Philippines, EU and others; working (often NHS/care), studying in spare minutes on a phone, English as a second language for many. Job to be done: "pass first time so I don't lose GBP 50 and delay my application". They search Google ("life in the uk test practice"), YouTube, TikTok, and community groups (WhatsApp/Facebook per nationality).

## 4. Competition
| Product | Price | Notes |
|---|---|---|
| Official Life in the UK Test (TSO) | paid | #35 iOS UK top-grossing Education, #40 Play GB ([AppBrain iOS](https://www.appbrain.com/stats/appstore-rankings/top_grossing/education/gb), [Play](https://www.appbrain.com/stats/google-play-rankings/top_grossing/education/gb)) |
| "Life in the UK Test: 2026" / "2026" | IAP | #75 iOS, #29 Play GB grossing |
| Life in the UK Test 2026 Prep (Mamunur Rahman) | ads, GBP 4.99/6 mo, 9.99 lifetime | 4.3 from 823 ratings; mocks, weak-spot practice, 13 UI languages ([App Store](https://apps.apple.com/gb/app/id1445636024)) |
| BritReady (Steady Lamp Ltd) | GBP 2.99/wk, 8.99/mo, 14.99 lifetime | 501 questions ([Play](https://play.google.com/store/apps/details?id=app.britready)) |
| BritPass | $2.99/wk, $9.99 one-time | 1,200+ questions, video lessons ([App Store](https://apps.apple.com/app/id6754894750)) |
| Free web: lifetest.uk, passlifeuk.com, many others | free / cheap | lifetest.uk "no paywall" (Trustpilot self-description) |
| Handbook + official study guide (TSO) | book | the source everyone studies |
Read: crowded and cheap (GBP 5-15). We do not win on price or on being first. We can win on (1) accuracy and depth of explanations (every answer cites the handbook chapter, every wrong option explains the trap, as in Durba), (2) adaptive practice that targets weak topics and dates/numbers (the known hard part), (3) a timed mock identical in format, (4) quality UI on the web with no ads. Weakness: incumbents have store presence and reviews; we start on the web.

## 5. Product (to build, on the Durba engine)
Web app, English: adaptive daily sets by handbook chapter, full 24-question 45-minute mocks, "dates and numbers" drill, per-answer explanations with chapter reference, readiness score based on recent mock results (shown as data, never a pass promise). Bank target at launch: 800+ items, all fact-checked against the 3rd edition handbook, deduplicated, Auditor-sampled. Free tier: 1 mock + daily practice limit. Paid: one-time unlock.

## 6. Revenue model and unit economics
- Price: GBP 9.99 one-time "until you pass" (incl. 20% UK VAT). Matches the market band; one-time fits a 2-6 week study window and avoids subscription-cancel friction.
- Net per sale (estimate): 9.99/1.2 = GBP 8.33 ex-VAT = ~$10.55 at ~1.27; Gumroad ~10% + $0.50 plus processing ≈ 13% + $0.80 (as in the Durba study) → ~$8.40.
- Scenarios per month (GM estimates; candidates arrive at ~23K/month):
  | | Visitors/mo | Paid conversion | Payers/mo | Net/mo | Net/yr |
  |---|---|---|---|---|---|
  | Bad | 1,500 | 1.5% | 22 | ~$185 | ~$2.2K |
  | Base | 8,000 | 2.5% | 200 | ~$1,680 | ~$20K |
  | Good | 25,000 | 3.0% | 750 | ~$6,300 | ~$76K |
  Conversion assumption: freemium web with a clear hard limit; RevenueCat SOSA puts hard paywalls at 10.7% vs 2.1% freemium for apps (ventures.md); we use 1.5-3% to stay conservative.
- Costs: domain ~$10/yr, hosting free (Cloudflare Pages), handbook as fact source ~GBP 10-15 (price to confirm on [TSO shop](https://tsoshop.co.uk/Life-in-the-UK/Life-in-the-United-Kingdom-A-Guide-for-New-Residents/)), UGC videos from UK-based creators ~$50-150 each (estimate, to quote).

## 7. Marketing (truthful, native)
1. SEO: one page per handbook chapter and per hard topic ("Life in the UK dates to remember", "kings and queens", "UK parliament questions"), each with free practice questions. Intent traffic, compounding.
2. Short video: "Can you pass this Life in the UK question?" quiz clips (real items, real answers) on TikTok/YouTube Shorts/Reels, posted from UK-targeted accounts; plus 3-5 paid UGC clips from UK-based creators (reach is location-tied from Jordan).
3. Communities: nationality-specific groups (Indian, Nigerian, Filipino, Hong Kong, NHS nurses) via helpful free-mock shares, no spam.
4. Claims rule: no "AI", no pass-rate or "guaranteed pass" claims, "not affiliated with the Home Office" on every page.

## 8. Growth path if it works
(a) Store apps (wrap the web app; Play then iOS) since grossing evidence sits in stores; (b) same engine for Canada citizenship test, Australia citizenship test (both public guides), and later the refreshed UK test when announced; (c) translations of explanations (Urdu, Hindi, Chinese, Arabic) for ESL learners.

## 9. Risks
| Risk | Mitigation |
|---|---|
| Test refresh / new handbook | Bank tagged by handbook section; fast rewrite; being first after a change is an opportunity |
| Inaccurate items (facts, dates) | Every item cites a handbook section; two-pass fact check; Auditor sampling; error-report button |
| Copyright (Crown copyright handbook) | Write our own questions and explanations from facts; never copy handbook text |
| Looking official / trademark confusion | Own brand, clear "independent, not affiliated" notice |
| Crowded, cheap market; store incumbents | Quality + SEO + content; kill fast if gates miss |
| Web-only leaves store money | Stage (a) above after the web proves conversion |
| Reach from Jordan | UK-targeted UGC creators, SEO is location-neutral |

## 10. Plan and gates
- Build: 7-10 days after Durba launch prep (bank 800+, mocks, paywall, SEO pages), Auditor gate before launch.
- Launch kit (one yes, via coordinator): domain + handbook + 3 UGC clips ≈ $200-400 (to firm up).
- Read at launch + 21 days. Keep if ≥ 60 payers or ≥ 2% of free users paying with ≥ 1,500 users. Kill if < 15 payers after ≥ 2,000 visitors, or < 500 visitors with no post over 5K views.

## GM decision (2026-12-07, after Auditor report audits/2026-12-07-life-in-the-uk-study.md)
PARKED, not built now. Reasons from the audit: (1) strong free web alternatives (lifetest.uk free with 2,000+ questions and 16 mocks, freelifeintheuktest.com, Go Citizen free via UK libraries, official TSO app GBP 4.99), so a web-only paid product has no clear edge; (2) the money in this category sits in the app stores, which we cannot reach yet; (3) the earned-settlement reform (10-year default route from Dec 2026) may cut test volume after a pre-rules rush; (4) realistic web result ~$2-10K net/yr. Gumroad pricing note: VAT is added on top, so list GBP 8.32 for ~GBP 9.98 checkout; net ~$8.00/sale.
Revisit when O Apps has store accounts (wrap the engine as a store app), or if the refreshed test/handbook is announced (first-mover window).
