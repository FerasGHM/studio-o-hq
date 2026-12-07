# Audit: first market scan and O Games plan (2026-12-07)

Auditor, clean context. Sources fetched 2026-12-07 (WebFetch returned stored copies; dates of copies are noted by the tool).

**Verdict: APPROVE WITH FIXES.** The Qatar payment constraint and the CrazyGames facts hold up. The recommendation follows from the evidence. Four factual statements are overstated or mis-scoped, the gate has holes, and the report's header claims an audit approval that did not yet exist. None of this changes the choice of O Games first, but the fixes below must be made before the test starts.

## Claims table

| # | Claim | Result | Note |
|---|---|---|---|
| 1 | Etsy Payments: Qatar not on list; UAE, Israel, Türkiye are | VERIFIED | Qatar absent. UAE only via Payoneer (asterisk); Israel and Türkiye have no PayPal. Does not change the conclusion. |
| 2 | Stripe has no native Qatar accounts | VERIFIED, weak source | IncorpUK says so, but it sells a UK-company workaround (commercial interest). Should be checked against Stripe's own country list. |
| 3 | Lemon Squeezy: Qatar supported, no new sign-ups, shuts 31 Mar 2027 | VERIFIED | Banner on the cited page says exactly this. |
| 4 | Gumroad: QAR bank payouts, $100 minimum | VERIFIED | Qatar listed with QAR and no local minimum. |
| 5 | CrazyGames: monthly, wire or PayPal, EUR 100 minimum | VERIFIED | |
| 6 | CrazyGames 50M+ monthly players | VERIFIED | "over 50 million". |
| 7 | Basic Launch benchmarks: D1 10-15%, 10+ min, 80%+ convert to 1-minute play | VERIFIED, but see fix 4 | Page says strong games "often" reach these. They are descriptive, not thresholds. |
| 8 | Basic Launch ends at 7 days and 500 plays, or 21 days | VERIFIED | Both conditions needed; 21-day cap otherwise. |
| 9 | Plan: retry is "allowed only in the first 7 days" and QA rejection handling | UNSUPPORTED | The cited metrics page says nothing about retries or QA. Source it or mark as assumption. |
| 10 | CrazyGames QA turnaround unpublished; revenue share unpublished | VERIFIED | Matches the FAQ. |
| 11 | Steam 11,127 releases, 83% under 10 concurrent | VERIFIED | Source: 1,925 (17%) got above 10 players. "Last month" is not named; likely November (inference). Say "last month per Alinea, cited 2 Dec". |
| 12 | Playgama: under 70 to over 2,000 weekly releases; over $1M paid Jan-Sep | VERIFIED | |
| 13 | Playgama "top 100 average about 14 games" | VERIFIED (minor) | Article says "around 14 games each". |
| 14 | Poki over 100M monthly, about tenfold since 2020 | VERIFIED | 10M in 2020 to 100M+ in 2026, dated 25 Jun 2026. |
| 15 | EUR 1.23 per 1,000 plays on CrazyGames | VERIFIED, caveat | Arithmetic on one developer's totals (EUR 556.92 / 451,327 plays), several years, pre-tax, older titles. The report already flags this; do not use as a market rate. |
| 16 | Monkey Mart 300M, Stickman Hook 574M, "each built for under $10k in 1-3 months" | PARTLY UNSUPPORTED | Play counts verified (Poki figures via Playgama founder, Apr 2025). The cost and time figure sits in a general section and is not clearly tied to those two games. |
| 17 | Ramadan 2027 about 8 Feb | VERIFIED | Gulf News: expected Mon 8 Feb, subject to moon sighting; Eid 10 Mar. Report's 9 Mar end is reasonable. |
| 18 | Adjust: METAP gaming installs +24%, e-commerce sessions +101% in the UAE | WRONG (scope) | Gaming +24% has no region stated (compared with the 2025 average); only the +101% is UAE-specific. The METAP label is not on the gaming figure. |
| 19 | eMarketer 76% / 56% | VERIFIED | 76% very or extremely important; 56% top challenge. No date or sample size, as report notes. |
| 20 | Etsy banned bot-generated listings and AI patterns/recipes on 22 Oct 2026, proactive enforcement early 2027 | PARTLY WRONG | Ban date verified. "Early 2027" enforcement comes from a 7 Nov update about listing photo rules, not the AI/pattern ban. No enforcement date for the AI ban is given. |
| 21 | KDP requires AI disclosure and caps new titles at 3 per day | OVERSTATED | Source is dated 27 Sep 2023; says news outlets reported the cap, KDP confirmed it "may be adjusted". Presented as 2026 context without a date. |
| 22 | KDP Qatar direct deposit unclear, checks fallback | VERIFIED | Qatar not listed; check is the only option for unlisted countries. |
| 23 | EAA enforcement started in NL, IE, SE, FR, CZ, "mostly complaint-driven" | PARTLY WRONG | Czech Republic is "planned, not yet active". Only Ireland and France are complaint-driven; NL and SE are regulator-led. "Mostly complaint-driven" is wrong. (Dec 2025 source.) |

Count: 15 verified (some with caveats), 3 partly unsupported or overstated, 3 partly wrong or wrong. Arithmetic: all 6 candidate totals sum correctly.

## Scoring review

- Sums are correct. Qatar constraint is applied consistently (Etsy and Stripe ideas dropped).
- **#1 Margin 5 vs the report's own evidence.** The report says revenue per play is low (EUR 1.23 per 1,000) and the revenue share is unpublished. Margin as cost-based is defensible, but then revenue is the real unknown. Margin 4 would be more consistent (34/40, still passes).
- **#1 Demand 4.** Evidence is portal growth (Poki, CrazyGames) set against a flood (2,000 weekly Playgama releases). Demand for our game is untested. A 3 would be fairer (33 passes).
- **#2 Demand 4** rests on Adjust gaming and UAE e-commerce data, which say nothing about family activity packs. 3 is more honest (31, still passes). Distribution 2 is correctly harsh.
- **#6 Demand 5** has no cited evidence in the report.
- #3 Demand 2 is honestly flagged. The ranking 1 > 2 = 3 survives these adjustments, so the recommendation is robust.

## Recommendation and gate

The recommendation follows: highest score even after downgrades, $0, external human QA verdict, payouts workable from Qatar, and pushing back on "3 prototypes" is reasoned. Gate numbers are written before the test and are sourced to CrazyGames' own page, which is good. Problems:

- The "strong game" figures are what strong games often reach. Using the low end (10%) as a success bar is acceptable, but say it is a judgment.
- **Undefined zone:** 0 of 3 met with D1 between 5% and 10% matches no outcome (retry needs "1 of 3", kill needs D1 under 5%). Charter says missing gate numbers means kill; state it.
- **Sample size:** Basic Launch can end at 500 plays. D1 retention on a few hundred players is noisy. No rule for fewer than 500 plays at day 21.
- **CTR omitted:** CrazyGames added a click-through criterion (top 20% of category) for launches from 23 Nov 2026. It is the first filter on getting traffic and is not in the gate.
- Kill threshold "D1 under 5%" is unsourced.
- "Rejected twice" mixes QA rejection with Basic Launch retry; clarify.

## Omitted risks

- CrazyGames QA turnaround is unknown, and 18 Dec submission falls near holidays; the "3 to 4 weeks" headline is a hope, not a fact.
- Revenue share unknown; expected value per play is unquantified. There is no "what earnings would make this worth continuing" number, only quality gates. Add a minimum 90-day revenue marker.
- Account in Feras's name: identity, tax and PayPal/bank setup in Qatar; also whether CrazyGames has an AI-generated-content or originality policy. I did not check this; the GM should.
- Time budget: 10 days of build effort has an opportunity cost not mentioned.

## Required fixes

1. Remove or correct the header line "Status: Auditor-reviewed (see audits/...)" until this audit is accepted; update it to "Audit: APPROVE WITH FIXES".
2. Correct the Adjust sentence: gaming +24% is region-unstated, vs 2025 average; only e-commerce +101% is UAE.
3. Correct the Etsy sentence: enforcement "early 2027" applies to listing photo rules; no date for the AI ban.
4. KDP: date the source (Sep 2023), say the cap "may be adjusted", and drop it as a 2026 fact or re-verify.
5. EAA: remove Czech Republic as "started" (planned), and replace "mostly complaint-driven" with "NL and SE regulator-led; IE and FR complaint-driven".
6. Gate: define the 0-of-3 case with D1 5-10%, add the plays under 500 at day 21 rule, add the CTR criterion, state that 10% is a judgment, and source or label the 5% kill and the "retry only first 7 days" rule.
7. Add a revenue marker to the 90-day review (what earnings justify more games) and list the omitted risks above.
8. Soften or justify #1 Margin 5 and Demand 4, and #2 Demand 4; note #6 Demand 5 is unsourced. Re-total.
9. Check Stripe's own country list (or mark IncorpUK as an interested source); qualify the Monkey Mart cost/time claim.

## Other notes

- Sources are mostly current and well-chosen; the report honestly lists open questions and its weakest scores.
- Tier: the first output of the game still needs Feras's approval per charter; plan has this.
- No cost or run-cost issues found; spend is $0.
