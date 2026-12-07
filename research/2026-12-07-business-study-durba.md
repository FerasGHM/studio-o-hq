# Business study: Durba (دُربة), Qudurat/Tahsili practice coach

Date: 2026-12-07. Author: GM. Status: Auditor-checked (`audits/2026-12-07-business-studies.md`), fixes applied. Facts carry links; estimates are labelled.

## 1. The opportunity in one paragraph
Every Saudi high-school graduate who wants a university place sits the General Aptitude Test (Qudurat), and science-track students also sit the Achievement Test (Tahsili) for many programmes (share not sourced). The score carries 30-50% of admission weight at many universities ([Keystone](https://www.keystonetutors.com/news/general-aptitude-test-guide)), the test can be retaken (sources say 4 computer attempts, or 5 attempts within 3 years), and families already pay for preparation. Prep today is either expensive courses (Noon Academy sells Qudurat programmes at $99.99-$229.99) or static question-bank apps. Durba sits between: daily adaptive practice with an explanation of every mistake, at a fraction of course prices.

## 2. Market
- **Volume:** ETEC tested 219,737 students in a single paper GAT period in Oct 2021 ([SPA](https://www.spa.gov.sa/2295969)); computer-based sittings run year-round on top. Unique candidates per year: **estimate 250,000-400,000** (official annual total not found; open question).
- **Proof of spend:** Almakhfi, a Qudurat/Tahsili prep platform founded 2018, served 250,000+ students and was acquired by Noon Academy in July 2026 to build "AI-powered learning paths" ([Wamda](https://www.wamda.com/index.php/en/2026/07/noon-academy-acquires-almakhfi-strengthen-saudi-edtech-offering)). Four individual-developer prep apps (الموجه #9, مجتهد #17, المعلم الذكي #26, دال للقدرات #32) sit in the SA top-40 grossing Education chart ([AppBrain, Nov 2026](https://www.appbrain.com/stats/appstore-rankings/top_grossing/education/sa)).
- **Market growth:** Saudi in-app revenue +43% from Q1 2024 to Q1 2026 ([Sensor Tower x Bidease](https://sensortower.com/blog/sensor-tower-bidease-2026-middle-east-app-growth-report)).
- **Serviceable market (estimate):** 300,000 candidates x ~10% paying for a digital practice tool x ~$25 per exam cycle ≈ **$750K a year**. Durba's realistic share in year one: 2-5% ≈ **$15K-37K**. A niche, not a big market on its own; the upside is replication (section 8).

## 3. Customer
Saudi students aged 17-19 in their final secondary year or retaking the GAT, studying on phones, heavy TikTok and Snapchat users. Parents often pay. Pain: limited time, not knowing why they get questions wrong, expensive courses, ad-filled free apps.

## 4. Competition
| Competitor | Offer | Price | Weakness we target |
| --- | --- | --- | --- |
| Noon Academy (+ Almakhfi) | Live courses, camps, now AI paths | $99.99-$229.99 per programme ([App Store](https://apps.apple.com/us/app/id1214874641)) | Price; course format, not daily practice |
| Jahez Academy | 15,000+ questions, 120 mocks, stats, AI courses claimed | $9.99/month, $27.99/3 months, $39.99/year ([App Store](https://apps.apple.com/us/app/id1609697872)) | Only 2 ratings; depth of explanations unknown |
| قياس القدرات (bader alshammari) | Free bank, ads | Free + ad removal | 4.3★ from 6.2K ratings (well liked); written reviews average 3.5 ([MWM](https://mwm.ai/apps/qys-lqdrt/953441582)) |
| Individual-dev apps (الموجه، مجتهد، دال…) | Banks, explanations | One-off or subscriptions | Unknown depth; not reviewed hands-on yet |
Our edge: explanation of the specific wrong answer the student chose, adaptive selection by weak type, mock exams in the real digital format, clean and ad-free. Noon is the main threat: well funded and moving into AI paths. We do **not** win on price (Jahez costs about the same and has far more content) or on volume (553 items vs 15,000+). We can only win on explanation quality, adaptivity and polish, and we must grow the bank fast (see risks).

## 5. Product (built)
Web app on its own domain. Free: 10-question daily set with full explanations. Premium: unlimited adaptive practice and mock exams. 553 questions now (505 maths from 24 code-verified templates plus hand items; 48 verbal pending native Saudi review). Target at launch: 1,000+, with verbal the bottleneck.

## 6. Revenue model and unit economics
- Prices: 39 SAR/month (~$10.40) and 99 SAR per 3 months (~$26.40), via Gumroad membership.
- Fees: Gumroad ~10% + $0.50 plus card processing ≈ 13% + $0.80 per charge on a US card ([Checkout Page summary](https://checkoutpage.com/blog/gumroad-fees)); Saudi cards add ~1.5% international plus ~1% currency conversion, and Gumroad as merchant of record collects VAT on top. Net ≈ $7.95 per monthly charge, ≈ $21.40 per 3-month charge (estimate).
- Revenue per paying student per exam cycle (assumption: 70% choose 3 months, monthly payers stay 2 months): ≈ **$19.70** (estimate; refunds and chargebacks not yet included).
- Running costs: hosting $0 (Cloudflare Pages), database $0 (Supabase free), no live AI cost, domain ~$15/year. Content review ~$150 per 300 items.
- Conversion benchmark: download-to-paid 2.1% freemium, 10.7% hard paywall medians ([RevenueCat SOSA 2026](https://www.revenuecat.com/state-of-subscription-apps-2026/)). Durba is freemium, so the median is ~2%.
- Paid acquisition check (estimate): a $50 creator video at 20K views → ~200 visits → ~60 users → 2-3 payers ⇒ CAC ~$17-25 against ~$19.70 revenue. **Paid growth only works if conversion beats 5%; organic content must carry launch.**
- Scenarios, first 3 months (estimates): bad 2,000 users x 1% = 20 payers ≈ $390; base (freemium median) 10,000 x 2% = 200 ≈ $3,940; good (top-quartile) 25,000 x 5% = 1,250 ≈ $24,600.

## 7. Marketing
Organic first: 2 short videos a day on TikTok and Snapchat filmed from the real app ("Qudurat question in 10 seconds", traps, speed tricks); pushes around ETEC registration and test windows; Arabic search keywords; referral (a free week per friend). Paid Saudi student creators only after a format converts organically, via an investment case. Honest marketing: no score promises, no claim of AI features that don't exist.

## 8. Growth path if it works
Same engine, new exam content: Tahsili (science subjects), STEP (English, also run by ETEC), then exam markets outside Saudi with weak practice apps (to be researched globally, e.g. professional licensing exams). Native app only if the web limits growth.

## 9. Risks
| Risk | Mitigation |
| --- | --- |
| Noon/Almakhfi out-execute us | Stay cheaper and sharper; kill fast if no traction |
| Wrong answers damage trust | Code-verified maths, native review of verbal, report button, Auditor gate |
| mada cards fail on Gumroad | Watch checkout drop-off; add PayTabs (mada) |
| TikTok reach from Jordan into KSA | Location helps within MENA; add Saudi creators if needed |
| Seasonality around test windows | 3-month plan aligned to the student's exam date |
| ETEC copyright | Original items only, never copied banks |
| Thin content: 10 free questions a day uses up 300 items in a month; rivals have 15,000+ | Templated maths generators (code-verified) to 1,000+ items; verbal batches with native review; this is the top build priority before launch |
| Minors paying through parents | Checkout and terms written for parents; clear cancellation |
| Refunds and chargebacks (Gumroad keeps its fees) | Clear terms, 3-day free trial instead of refunds |

## 10. Plan and gates
Launch on its domain about 8-11 Dec after the one yes (~$165). Read 14 days after launch: keep if ≥ 20 paying subscribers or ≥ 3% of weekly users paying, with ≥ 300 users and D7 ≥ 15%; kill if < 100 users and no post over 5K views, or ≥ 300 users and nobody pays.

## Open questions
Official annual GAT candidate count; hands-on review of the four top-grossing individual apps; real mada share of card payments.
