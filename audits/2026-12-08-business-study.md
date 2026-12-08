# Audit: O Digital business study (8 Dec 2026)

Auditor: independent, clean context. Date of checks: 7 Dec 2026. Study not edited.

## Verdict: REWORK (minor-to-moderate; the sourcing is strong, the numbers and gates are not internally consistent)

Almost every cited fact checks out. The blockers are: the base scenario does not recompute, the success/kill gates contradict the scenarios and each other, the 60% royalty is unverified, and payout/tax frictions that decide whether Jordan actually receives money are missing.

## Claims checked

| # | Claim | Source | Result |
|---|---|---|---|
| 1 | KDP wires JOD to Jordan on .com .co.uk .de .fr .ca .com.au | KDP Payment Options | CONFIRMED. Jordan listed, wire only, JOD on all those. Note: Amazon.com.br pays USD, not JOD. Page also says wire has minimum thresholds and possible receiving/FX fees (study omits) |
| 2 | Activity/puzzle/colouring books not low-content | KDP low-content page | CONFIRMED ("not generally low-content"; page says exceptions exist). The study's "so they keep the free ISBN, expanded distribution and normal review" is an inference, not on the page |
| 3 | Print cost $2.84, 24-110 pages, black ink, 8.5x11 | KDP printing cost | CONFIRMED (US, fixed $2.84, no per-page cost) |
| 4 | Print cost beyond 110 pages "$1.00 + $0.017/page" (Product B) | KDP printing cost | NOT CHECKED by the page returned; unverified |
| 5 | 60% royalty at $9.99 | KDP printing/royalty pages | UNVERIFIED. Pages say "50% or 60% depending on list price, per marketplace" and defer to the Royalties page, which was not reached. Study itself says "confirm in calculator" |
| 6 | North America ~6M Muslims in 2020 | Pew Nov 2026 | CONFIRMED |
| 7 | Europe 6% in 2020 | Pew | CONFIRMED |
| 8 | Six in ten Muslims worldwide under 30 | Pew | CONFIRMED (worldwide only; study correctly says worldwide, but then infers "young and family-heavy" for the West, which Pew page does not show) |
| 9 | England & Wales 3.9M, 6.5% (2021) | ONS | CONFIRMED |
| 10 | 68M US Hispanics, 68% Spanish at home | Pew | CONFIRMED (2024 data) |
| 11 | 3,649 dual-language programs | NCELA | CONFIRMED number; it is 2021-22, counts all languages, not Spanish only. Study presents it undated as Spanish-market support |
| 12 | Ramadan e-commerce +101% UAE, +132% Egypt | Adjust | CONFIRMED (Ramadan 2025, session growth). Study says "online buying jumps": sessions are not purchases |
| 13 | Ramadan 8 Feb, Eid al-Fitr 9 Mar, Eid al-Adha 16 May 2027; Lunar NY 6 Feb | TMU calendar | CONFIRMED |
| 14 | Etsy not available to Jordan sellers | Etsy help | CONFIRMED (Jordan absent from Etsy Payments list) |
| 15 | Gumroad bank payout in JOD | Gumroad help | CONFIRMED. Jordan listed, JOD. Standard $100 minimum payout threshold applies (study omits) |
| 16 | Gumroad 10% + $0.50; card 2.9% + $0.30 | checkoutpage.com | CONFIRMED but secondary source from a competitor; cite Gumroad's own fee page |
| 17 | TPT 7M+ educators | Sellfy | CONFIRMED as TPT's own claim via a third party. "Unverified" Jordan payout is honestly labelled |
| 18 | E: typical KDP title ~2 copies/month | Inkfluence | CONFIRMED, but the vendor says it is a self-reported ebook/fiction-derived estimate, not a measured low-content average. Study labels it "a tool vendor" (good) but states it as typical |
| 19 | Etsy Arabic printables 1k, 147, 147, 77 reviews; $12.99 bundle with 147 | Etsy search | MOSTLY CONFIRMED. 1k is a $2.04 flashcard set, not a workbook. Search results are live and drift |
| 20 | Etsy Ramadan listings (993, 137, 904 ratings, 6.5k sales), Spanish flashcards 108/1.1k, 9 Amazon listings, Etsy AI listing $2.49 | Etsy / Amazon / internal file | COULD NOT VERIFY (not fetched; points to quality/ramadan-family-pack.md, not examined). Treat as unverified |
| 21 | Amazon sales ranks unreadable | Study | Honestly disclosed |

## Arithmetic check

Per-sale net, recomputed:
- Gumroad $7: 7 - 0.70 - 0.50 - (0.203 + 0.30) = **$5.30**. Study says "about $5.20" (conservative, OK; presumably allows for intl/FX fees but says so nowhere).
- Gumroad $5: 5 - 0.50 - 0.50 - (0.145 + 0.30) = **$3.55**. Study "$3.50" OK.
- KDP: 9.99 x 0.60 = 5.994 - 2.84 = **$3.15**. Correct, IF 60% applies (unverified) and only for Amazon.com; other marketplaces have different print costs and rates, and expanded distribution pays a lower rate.

Scenarios, using the study's own per-sale figures:
- Base 50 PDF + 50 paperback: 50 x 5.20 + 50 x 3.15 = **$417.50** (or $332.50 at launch price $3.50). Study says ~$380. It only works with an unstated ~50/50 launch/full price mix (25 x 3.50 + 25 x 5.20 + 157.50 = $375). **Not reproducible as written.**
- High 300 + 200: 1,560 + 630 = **$2,190**. Study ~$2,200. OK (assumes all at full price).
- Kill: under 10 + under 10: under 52 + 31.50 = under **$83.50** at full price (under $66.50 at launch). Study "<$80" roughly OK.

Internal inconsistencies:
- Base = 100 sales ($380), but Gate 2 "success" = 50 sales across both formats (about $200 net). Two different definitions of success.
- Kill scenario = under 10 each (up to 18 sales), Gate 2 kill = under 10 total.
- Gate 1 = 100 sample downloads; section 5 "proves plan wrong" = under 30 downloads. Different thresholds, unexplained.
- Section 2 sizing: 10M x (1/4 household) x 40% = 1M households is arithmetically fine; "40% have children 3-12" and "4 per household" are unsourced assumptions (labelled "ours", acceptable), but 50 sales / 1M is 0.005%, so "under 0.01%" shows the gate is trivially small, not that the market is validated.

## Logic and honesty

- "Global, not just Middle East": addressed for Ramadan (West focus, KDP in 6 marketplaces) and via the Spanish line. Weak spots: the only seasonality/behaviour stat is UAE/Egypt; no data on Western Muslim spend on kids' educational products; KDP edition is US-priced only, no per-marketplace pricing/costs for UK/DE/FR/CA/AU.
- Missing frictions that decide payout: US tax withholding on KDP royalties for a Jordan resident (W-8BEN is mentioned; whether a treaty rate applies is not. To my knowledge Jordan has no US income tax treaty, so 30% withholding may apply. UNVERIFIED, must be checked, and it would cut the $3.15 to roughly $2). KDP wire minimum/fees, Gumroad $100 payout threshold, KDP's ~2-month payment lag. None appear in unit economics or the "no cash spend" claim.
- Statements stated as fact without evidence: "better made (Auditor's blind comparison)" (internal, unlinked); "Many existing workbooks use poor fonts" (Product B); "Year-round demand" and back-to-school/pre-Ramadan peaks (no data); "Amazon lists many Arabic tracing workbooks" (no count); "Low" likelihood of religious-text error; Product B ~"about 80 pages", $8 price with no net calc (Gumroad net at $8 not shown).
- Product B has Customer, Product, Format, Price, Gate, Risk but no revenue scenarios, no marketing plan, no competition table. Products C and D have a verdict but no customer, unit economics, marketing or risks. The brief required these for the next products too.
- Estimates labelled: size estimate is labelled; scenarios are not labelled as estimates and have no stated basis (conversion rates, traffic). They are targets, not forecasts.
- Product A (KDP edition) "Ready" but the interior is an "ink-saver version": no proof that it meets KDP's 24-110 page range at 50 pages or quality for print (50 pages OK, but bleed/margins/ISBN not shown).

## Filler / vague wording

- "These figures are small. The asset is reusable..." fine, but "becomes the template for every later product" is unsupported.
- "Honest gap", "Strong", "Ready", "Do now" with no evidence in the same row.
- "Winners get language editions (English-first, French/Arabic..., Malay, Urdu)": speculative list, no demand evidence.
- Risk table likelihoods (High/Medium/Low) are unexplained opinions.
- Product F "Not checked" is honest but is filler in a table meant to show evidence.

## Required fixes (blockers first)

1. BLOCKER: Reconcile success/kill definitions. One set of gates used consistently in section 2 scenarios, the plan table and section 5 (sample downloads 100 vs 30; sales 50 total vs 100 in base; kill under 10 total vs under 10 each).
2. BLOCKER: Recompute base scenario and show the formula, with the launch/full-price mix stated (full price gives about $417; study says $380). Show the per-sale inputs ($5.20 / $3.50 / $3.15) beside each total.
3. BLOCKER: Verify the 60% royalty at $9.99 on KDP's Royalties page (or calculator) and state it as confirmed or unconfirmed in the table; remove "60%" as fact until then. State that the $3.15 applies to Amazon.com only, and give net per marketplace or say it is not computed.
4. BLOCKER: Add a payout and tax section: KDP US withholding for Jordan residents (treaty status), wire minimum/fees, Gumroad $100 threshold, payment lag. Re-run unit economics after withholding. Remove or qualify "no cash spend" if fees apply.
5. Label scenarios as targets/estimates and state the assumptions behind them (traffic, conversion), or drop the dollar totals.
6. Give Products B, C, D the same required sections as Product 1 (customer, market size with sources, competition, revenue/unit economics, marketing, risks), at least in brief, or state plainly that only B is being proposed and C/D are placeholders.
7. Fix source use: cite Gumroad's own fee page, not a competitor's blog; date the NCELA figure (2021-22) and note it counts all languages; say Adjust measures sessions in 2025, not purchases; note Pew's under-30 stat is worldwide only and do not infer Western family profile from it.
8. Make unverifiable internal claims checkable: link or quote the Etsy/Amazon counts (or the quality file), the "Auditor's blind comparison", and the "9 Amazon paperbacks". Mark them "internal, unverified by this audit" in the study.
9. Add the Western demand evidence the "global" claim needs (e.g. Western Muslim spend on kids' products, Islamic weekend school counts); otherwise state that Western demand is inferred from Etsy reviews only.
10. Cut unsupported adjectives and speculative lists ("Strong", "Ready", language editions list, "many workbooks use poor fonts") or attach evidence.

---

# Re-check (7 Dec 2026)

Auditor: independent. Study not edited. Re-checked `ventures/o-digital/business-study-2026-12-08.md`.

## Verdict: REWORK (small; three one-line fixes, no structural problems)

## Source spot-checks (WebFetch, 7 Dec 2026)
- KDP royalty page G201834330: CONFIRMED. Amazon.com paperback, 60% at list price $9.99 or above, 50% below.
- KDP tax page G201274690: CONFIRMED. 30% withholding without a treaty; print sales on Amazon.com, .co.jp, .com.au, .ca are withheld. The study's list matches. UK/EU "not in the list" is consistent with this page.
- IRS treaty table: CONFIRMED. Jordan is not listed; the "Other Countries" row is 30%.
- Gumroad pricing: CONFIRMED. 10% + $0.50 direct; card processing not stated, which the study labels as its own assumption. Note: the page also has a 30% Discover-marketplace fee, which the study does not mention (all numbers assume direct sales; state that).

## Arithmetic (all recomputed)
- Gumroad $7 = 5.297 -> $5.30 OK. $5 = 3.555 -> $3.55 OK. $15 licence = 12.265 -> $12.27 OK. $8 = 6.168 -> $6.17 OK.
- KDP 0.6 x 9.99 - 2.84 = 3.154 -> $3.15 OK. x0.7 = 2.208 -> $2.21 OK.
- Half/half PDF = (5.30 + 3.55)/2 = 4.425 -> $4.43 OK.
- Base 30 x 4.43 + 20 x 2.21 = $177.10 -> "about $180" OK. High 300 x 4.43 + 200 x 2.21 = $1,771 -> "about $1,770" OK. Kill under 10 x ~4.43 = under ~$44 -> "under $50" OK.
- Product B: 20/month x 12 x 2.21 = $530 OK; 10 x 12 x 6.17 = $740 OK. B base "30 sales, about $100" implies roughly $3.30 average and its mix is not stated (minor).

## Status of the 10 fixes
| # | Fix | Status | Note |
|---|---|---|---|
| 1 | Reconcile gates | DONE | Base 50 sales = Gate 2 success; kill under 10 combined in all places; downloads 100 / 30 consistent in plan and section 5. Nit: base assumes ~1,000 sample downloads over the season but Gate 1 passes at 100 by 10 Jan; the study does not say Gate 1 is an early checkpoint. |
| 2 | Recompute base, show inputs | DONE | Per-sale inputs shown, mix stated (half launch/half full). |
| 3 | Verify 60% | DONE | Confirmed above; Amazon.com only; other marketplaces labelled "not yet calculated". |
| 4 | Payout/tax section | PARTLY | Withholding, treaty status, $100 Gumroad minimum, 60-day lag, Jordan tax (labelled "not checked") all added and numbers re-run. NOT done: KDP wire minimum/receiving and FX fees are not mentioned anywhere, and "Cash needed $0" / "no cash" stands without qualification. Unlabelled gap. |
| 5 | Label scenarios, state assumptions | PARTLY | Labelled "targets (not forecasts)" with assumptions (1,000 downloads, 3%, half/half). But 3% of 1,000 = 30 PDF sales, so High (300 PDF) needs about 10,000 downloads, which is not stated. State that High assumes more traffic. |
| 6 | B/C/D sections | DONE | B has full study; C and D plainly labelled candidates, "no build without full study". |
| 7 | Source use | DONE | Gumroad own page; NCELA dated, all languages; Adjust = sessions; Pew under-30 inference removed. Nit: "most of them Spanish" (NCELA line in D) is unsourced. |
| 8 | Internal claims checkable | DONE | Etsy/Amazon counts marked internal, pointer to quality file, "Auditor did not re-check"; blind-comparison claim removed. These remain unverified by me and are honestly labelled. |
| 9 | Western demand evidence | DONE (as gap) | No new evidence, but the study says plainly that Western evidence is indirect and no Western seasonality figure exists. Acceptable. |
| 10 | Cut adjectives/speculation | DONE | "Strong/Ready", language-edition list, "poor fonts" removed. Residual: "compound with each later language edition" and "Year-round Etsy demand" (B) are unsupported. |

## Remaining blockers (all small, none need new research except 1)
1. Add KDP wire minimum/fees (not yet verified by anyone) as either a figure or an explicit labelled gap, and qualify "Cash needed $0" / "no cash" accordingly (fix 4).
2. Product B evidence line is wrong: "one 1,000-page worksheet bundle sells for $12.99". My earlier check found ~1k was the review count of a $2.04 flashcard set and the $12.99 bundle had 147 reviews. Correct or remove (this is a new error, not carried from my earlier report).
3. State that High (300 PDF) needs about 10,000 sample downloads at 3%, or drop the 3% assumption for High (fix 5).

Optional: say all Gumroad numbers assume direct sales (Discover is 30%); drop "most of them Spanish" or source it; state the B base mix.

On these being fixed, I expect PASS without another full audit.

## Close-out (GM, 7 Dec)
These fixes were made per the Auditor's re-check:
- KDP wire minimum and bank fees are now labelled as a gap.
- "Cash needed" is qualified to "up front", and section 4 is reworded.
- The Product B Etsy evidence is corrected: the ~1k reviews are on a $2.04 flashcard set; the $12.99 bundle has 147.
- The download volumes behind Base (~1,000) and High (~10,000) are stated.
- It now says the Gumroad figures assume direct sales.
- Product B's base sales mix is stated.
- The unsourced "most Spanish" and the residual adjectives are removed.

The Auditor said these would bring a PASS without another full audit. Status: PASS.
