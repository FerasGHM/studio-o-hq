# Audit: business study, Life in the UK test prep ("Settle") (2026-12-07)

Auditor, clean context. Scope: `research/2026-12-07-business-study-life-in-the-uk.md`, with the backing scan `research/2026-12-07-o-apps-global-scan.md`. Method: every cited source was opened on 2026-12-07, the key facts were checked against other sources, and every calculation was recomputed. The study was not edited.

## Verdict: **PASS WITH FIXES**

The study covers every required section (market with sources, customer, competition, product, revenue, unit economics, marketing, risks, plan and gates). The core facts are correct: test volumes, test format and fee, and the competitor ranks and prices it lists. The marketing rules are truthful (no AI claims, no pass promise, a "not affiliated" notice). The arithmetic is correct.

The investment case is weaker than the study says, for five reasons:
1. The price "incl. VAT" cannot be set up on Gumroad.
2. The cheapest official competitor (£4.99) and a free library-funded course are missing.
3. The earned-settlement reform is a demand risk, but the study treats it only as a content risk.
4. The conversion assumption is called "conservative" but rests on the wrong benchmark.
5. A 21-day kill gate cannot measure an SEO-led launch.

Fix these before the launch kit is approved. None of them is a reason to drop the idea.

Totals: 17 claims checked. 11 verified, 3 partly supported or stale, 3 wrong or missing. No arithmetic errors. 3 assumption errors.

## Claims checked

| # | Claim | Verdict | Evidence |
|---|---|---|---|
| C1 | Tests taken: 276,998 (2023), 317,555 (2024), 347,203 (2025, 74.0%), 224,663 (H1 2026, 75.8%) | VERIFIED | [huntukvisasponsors](https://huntukvisasponsors.com/life-in-the-uk-test/pass-rate) quotes Home Office LUK_01 (release of 27 Aug 2026). This is a third-party copy. The page says a newer release was due on 26 Nov 2026, so the figures may be stale. |
| C2 | 24 questions, 45 minutes, 18 to pass, £50 per attempt, 3rd edition handbook | VERIFIED | [Connaught Law](https://connaughtlaw.com/life-in-the-uk-test/) |
| C3 | "About a quarter fail" | VERIFIED | 26% failed in 2025. Note that 29.5% failed in 2024. |
| C4 | Reform "promises a refreshed test; no date or new handbook" | PARTLY | [gov.uk response, 12 Nov 2026](https://www.gov.uk/government/consultations/earned-settlement/outcome/a-fairer-pathway-to-settlement-government-response-to-the-consultation) says only that the government "is also reviewing the test". The test requirement continues. Calling this a "promise" overstates it. |
| C5 | Reform "lengthens some routes" | **UNDERSTATED** | Same gov.uk page: the default route becomes **10 years**. There are also 3-year, 5-year and 20-year paths. See finding 3. |
| C6 | TSO official app is #35 iOS and #40 Play (GB top-grossing Education); "Life in the UK Test: 2026" is #75 iOS and #29 Play | VERIFIED | [AppBrain iOS](https://www.appbrain.com/stats/appstore-rankings/top_grossing/education/gb), [AppBrain Play](https://www.appbrain.com/stats/google-play-rankings/top_grossing/education/gb). Both "2026" apps are by Learnify. Play also lists Reev Tech (#71) and Lavagon (#80), which the study leaves out. |
| C7 | TSO official app price is "paid" | **INCOMPLETE** | The official app costs **£4.99** ([TSO shop](https://www.tsoshop.co.uk/article/647645/Society/Life-in-the-UK/Official-Life-in-the-UK-Test-App)). It contains "hundreds of official practice questions" from the handbook. |
| C8 | Mamunur Rahman app: 4.3 from 823 ratings, £4.99 for 6 months or £9.99 lifetime, 13 languages | VERIFIED | [App Store](https://apps.apple.com/gb/app/id1445636024). Both purchases only **remove ads**. All the content is free. |
| C9 | BritReady: £2.99 a week, £8.99 a month, £14.99 lifetime, 501 questions | VERIFIED | [Play](https://play.google.com/store/apps/details?id=app.britready). It has only 100+ downloads, so it is not evidence of demand. |
| C10 | BritPass: $2.99 a week, $9.99 one-time, 1,200+ questions | VERIFIED | [App Store](https://apps.apple.com/app/id6754894750). The developer is Diffused Innovations Ltd. It does not have enough ratings to show a score. |
| C11 | lifetest.uk is "no paywall" | VERIFIED, understated | [Trustpilot](https://uk.trustpilot.com/review/lifetest.uk): it is free with no signup and offers **2,000+ questions, 16 timed mocks, chapter banks and flashcards**. That is more than the study's 800-item target. |
| C12 | Handbook costs about £10-15 | VERIFIED | Paperback, 3rd edition, **£12.99** ([TSO shop](https://tsoshop.co.uk/Life-in-the-UK/Life-in-the-United-Kingdom-A-Guide-for-New-Residents/)). eBook and PDF editions also exist. |
| C13 | Price "£9.99 incl. 20% UK VAT" on Gumroad | **WRONG** | [Gumroad help: VAT](https://gumroad.com/help/article/10-dealing-with-vat): "Can I choose not to charge VAT on my digital products? Or make it inclusive?" The answer is "No." VAT is added on top of the listed price. See finding 1. |
| C14 | Gumroad charges about 13% + $0.80 | PARTLY | This is the US-card figure ([Checkout Page](https://checkoutpage.com/blog/gumroad-fees)). UK cards add 1.5% for international cards and 1% for currency conversion. International payouts go via PayPal at about 2-3%. Gumroad keeps its fees on refunds. |
| C15 | £1 = $1.27 | STALE (favours us) | GBP/USD was about 1.295 on 3 Dec 2026 ([Pound Sterling Live](https://www.poundsterlinglive.com/usd/23986-pound-to-dollar-fresh-2026-lows-below-1-30-fed-hike-bets)). |
| C16 | RevenueCat: 10.7% hard paywall vs 2.1% freemium | VERIFIED number, **misapplied** | This was verified in the earlier audit. These are app **download**-to-paid rates. The study applies them to web **visitors**. See finding 4. |
| C17 | "Question pool not published, so quality is a moat" | PARTLY | The live pool is secret. However, TSO sells official practice questions (app, study guide), and free sites carry 1,500-2,000+ items. A question bank is not scarce. |

## Calculation checks (recomputed)

| Item | Study | Recomputed | Verdict |
|---|---|---|---|
| Fee spend | ~£17M | 347,203 x £50 = £17.36M | OK |
| Unique candidates | ~280K (x0.8) | Arithmetic OK. However, at a 74% pass rate per attempt, attempts per eventual pass are 1/0.74 = 1.35, not "1.2-1.3", which gives about **257K**. The study's own run-rate for 2026 (~450K tests) gives about 330-360K. Arrivals per month are therefore about 21-30K, not a fixed 23K. | Minor inconsistency; state a range |
| Serviceable market | ~£700K | 280K x 25% x £10 = £700K | Arithmetic OK. Both the 25% and the £10 are unsourced GM estimates, and they are labelled as estimates. |
| Net per sale | ~$8.40 | If £9.99 is listed on Gumroad, the buyer pays **£11.99**, because VAT is added on top. To keep £9.99 at checkout, list at £8.32. At $1.295 that is $10.77 ex-VAT. Gumroad's 10% + $0.50 = $1.58. Card processing on the VAT-inclusive charge ($12.93) at 2.9% + 1.5% + 1% + $0.30 = $1.00. That leaves **$8.19**. After a PayPal payout to Jordan at about 2.5%, it is **about $8.00**. | About 5% below the study. Use $8.00. |
| Bad scenario | 22 payers, $185/mo, $2.2K/yr | 1,500 x 1.5% = 22.5; x $8.40 = $189 | OK (about $180 at $8.00) |
| Base scenario | 200 payers, $1,680/mo, $20K/yr | 8,000 x 2.5% = 200; x $8.40 = $1,680 | Arithmetic OK. **Plausibility:** 8,000 visitors a month is 96K a year, or about a third of all candidates reaching a new domain. 2,400 payers a year is 0.9% of candidates. |
| Good scenario | 750 payers, $6.3K/mo, $76K/yr | 25,000 x 3% = 750; x $8.40 = $6,300 | Arithmetic OK. **Implausible as labelled:** monthly visitors would exceed the monthly flow of candidates (21-30K). The case implies 9,000 payers a year, which is 3.2% of all candidates and above the scan's own 1-3% capture range. It also implies about £90K gross, which is 13% of the study's whole serviceable market in year 1. |
| Gates | Keep at ≥60 payers or ≥2%; kill at <15 payers per 2,000 visitors | The kill line is 0.75%. Results between 0.75% and 2% (with fewer than 60 payers) have no rule. | Add a middle-zone rule |

## Findings

1. **HIGH: The price "£9.99 incl. VAT" is impossible on Gumroad.** Gumroad adds UK VAT on top and does not allow VAT-inclusive pricing (C13). As written, buyers would pay £11.99 at checkout, above the Mamunur lifetime tier (£9.99) and more than twice the official app (£4.99). Store prices, by contrast, are shown with VAT included. Evidence: [Gumroad help](https://gumroad.com/help/article/10-dealing-with-vat). **Fix:** either list at £8.32 (checkout total about £9.98) and say so, or keep £9.99 + VAT and redo the price positioning. Recompute net per sale at about $8.00 (international card, FX and PayPal payout to Jordan) and rescale the scenarios. Confirm that Gumroad pays out to Jordan; this was already flagged in the prototypes audit and is still unsourced.

2. **HIGH: Major low-price and free alternatives are missing or understated.** These are:
   - The **official TSO app at £4.99**, which is the obvious price anchor and carries the "Official" brand (C7).
   - **Go Citizen** (gocitizen.co.uk), a full course with practice tests that **many UK councils provide free with a library card**. Examples: [Manchester](https://www.manchester.gov.uk/online-directories/libraries-directories/online-reference-library/courses-and-tutorials/go-citizen), [Cornwall](https://www.cornwall.gov.uk/libraries-museums-and-archives/libraries/your-free-library-resources/go-citizen/), [Coventry](https://www.coventry.gov.uk/gocitizen), [Croydon](https://libraries.croydon.gov.uk/digital-content/digital-library/online-resources/go-citizen).
   - **lifetest.uk**: free, no signup, 2,000+ questions and 16 mocks (C11).
   - **freelifeintheuktest.com**: free, 1,500+ questions ([Trustpilot](https://ie.trustpilot.com/review/freelifeintheuktest.com)).
   - The Mamunur app: all content free, with payment only to remove ads (C8).

   Against these, the claimed edges are weak. An 800-item bank is smaller than 1,200-2,000+ free or cheap banks. "No ads" is already offered by lifetest.uk and BritPass. **Fix:** add these rows. Restate the edge in terms a buyer can check in a free trial, for example explanations per wrong option with handbook references and a dates-and-numbers drill. Justify a price above £4.99 for the official app, or price at or near it.

3. **HIGH: The earned-settlement reform is a demand risk, and the study does not treat it as one.** The government response (12 Nov 2026) makes **10 years the default qualifying period**. It is not "lengthens some routes". Rules are to be laid from December 2026 and take effect during 2027. Only targeted groups keep 5-year routes: those already on 5-year pathways, and pre-May-2025 care workers. B2 English for settlement applies from 26 March 2027. Evidence: [gov.uk](https://www.gov.uk/government/consultations/earned-settlement/outcome/a-fairer-pathway-to-settlement-government-response-to-the-consultation), [QC Immigration tracker](https://www.qc-immigration.com/knowledgebase/earned-settlement/updates). Applicants who switch to a 10-year route will take the test years later. The H1 2026 run-rate may be a rush to apply before the rules change, and volume could fall afterwards. The study's "volume is large and rising" and its 450K pace are extrapolated over this policy break. The gov.uk page also says only that the test is being "reviewed" (C4). **Fix:** add a demand-side risk with a downside volume case (for example 2027-28 volume at 2023 levels, about 277K tests). Rephrase "promises a refreshed test". Check LUK_01 for the 26 Nov 2026 release.

4. **MEDIUM: Calling the conversion assumption "conservative" is unjustified.** RevenueCat's 2.1% and 10.7% measure app downloads converting to paid. The study applies 1.5-3% to web **visitors**, and visitors convert at a lower rate than installers. SEO visitors include casual readers and people with no test booked, and a strong free web alternative (lifetest.uk) is one click away. The source is cited as "ventures.md" rather than as a link. **Fix:** relabel. Base the case on 1% of visitors (or 2% of signed-up free users, if sign-up is required) and treat 2.5-3% as the good case. Cap visitors with a stated share of candidates. Cut or justify the good case (finding in the calculations: it exceeds the monthly flow of candidates).

5. **MEDIUM: The gates do not fit the channel.** Marketing channel 1 is SEO. A new domain will not rank for "life in the uk test practice" within 21 days, against incumbents with 2,000+ free questions. The 21-day read therefore measures only the UGC clips and community posts. There is also no rule for results between 0.75% and 2%. **Fix:** make the 21-day read about paid conversion from short video and community traffic only. Add an SEO read at about 90 days (indexed pages, impressions, clicks). Add a middle-zone rule (iterate once, then re-read).

6. **MEDIUM: There is no CAC or marketing budget logic.** UGC clips are estimated at $50-150 each with no expected views, click-through rate or payers. The Durba study had a CAC check; this one does not. **Fix:** add a funnel per clip (views → clicks → payers at the relabelled conversion) and the break-even CAC at about $8 net per payer. At $8 per payer, a $100 clip must produce more than 12 payers.

7. **MEDIUM: The web-only launch is weakly supported by the grossing evidence.** All of the grossing evidence is from app stores (C6). On the web, the comparable offers are free (lifetest.uk, Go Citizen via libraries). The study acknowledges this (section 8a, risk "web-only leaves store money"). However, it does not cost the store path:
   - developer accounts are needed (Google Play one-off fee, Apple yearly fee; registration from Jordan is unverified);
   - stores require their own in-app billing, at 15% on small-business programmes;
   - a Gumroad licence key cannot be sold inside store apps.

   **Fix:** state the web launch explicitly as a cheap test of conversion and content quality. Add the store-account steps and their cost. Consider a Play listing early, given that Play shows four "Life in the UK" apps in the top 80 grossing.

8. **LOW-MEDIUM: Legal and naming points are not checked.**
   - (a) The name "Settle" has not been searched at UKIPO. It is a common word that other apps use, and it suggests settlement or immigration services.
   - (b) Giving immigration advice in the UK is a regulated activity (OISC, Immigration and Asylum Act 1999). Content must stay on test prep. It must not advise on ILR or citizenship eligibility or routes. Add this rule next to the claims rule.
   - (c) Copyright: besides the Crown-copyright handbook text, the TSO practice questions and competitors' banks must not be paraphrased or copied. Write items only from handbook facts.
   - (d) The video clips say "real items, real answers". Make sure no one reads "real" as actual test questions. Say "practice question".

   **Fix:** add (a)-(d) to Risks and the claims rule.

9. **LOW: Sourcing and accuracy.**
   - Cite the Home Office LUK_01 table directly, not only a third-party copy.
   - Label the nationality and age profile in section 3 as an estimate. It is unsourced.
   - Fix the resit multiplier (1.35, not 1.2-1.3) and state the candidate count as a range (about 257-360K).
   - Update GBP/USD to about 1.29-1.30.
   - In the Play ranks, name the Learnify developer and add Reev Tech (#71) and Lavagon (#80).
   - An app titled "Life in the UK Test: 2027" ([App Store](https://apps.apple.com/app/id6805856072)) already exists. Incumbents re-badge each year.

## Is the product worth building?

Yes, as a **cheap, time-boxed test**, but not on the revenue the study shows.

Reasons to build:
- The demand is real and verified: 347K tests a year, at £50 each, with a 26% fail rate.
- People pay for prep: two titles rank in the top-grossing charts on both stores.
- The Durba engine makes the build cost low.

The web case is weak:
- The paid web offer competes with free alternatives (lifetest.uk, library-funded Go Citizen) and a £4.99 official app.
- Gumroad adds VAT on top of the price.
- The SEO channel needs months to show results.
- Policy may lower near-term volume.

A realistic year-1 web expectation sits between the study's bad and base cases (about $2-10K net). The money, if any, is in the stores. Approve the launch kit (about $200-400) only after:
- fixes 1-5;
- a decision on price (list at £8.32 + VAT, or lower);
- a clear note that store accounts are the likely next spend if conversion is proven.
