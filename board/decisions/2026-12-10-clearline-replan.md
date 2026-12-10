# Clearline re-plan for the 17 Dec re-decision

Written 2026-12-10 by the Clearline thread (owner per `2026-12-10-big-decision-clearline.md`). Sources were opened on 9-10 Dec 2026 unless noted.

**Bottom line: Clearline as planned ($39 full prep, chart drills as the edge) fails the filter. Recommend KILL on 17 Dec.** Since 26 Oct at least four products already sell current-sectional chart drills at $19-69, and one of them sits at our exact $39 price point with a bigger bank. The test's new weighting also shrinks charts, our edge, to about a fifth of the score. A re-angled option is set out in section 5 in case the run disagrees, but I don't recommend building it.

## 1. The Oct 2026 change: verified
- From **26 Oct 2026** the UAG (Part 107) test includes "image-based questions not found in the test supplements". The source is the FAA's August 2026 Airman Testing Community Advisory, repeated in the September special edition. The FAA's two published samples are current VFR sectional excerpts (Millville NJ Class E; Grand Canyon part-time tower CTAF). Live images "cannot be previewed". The printed supplement stays at test centres; no retirement date is set. On-screen measuring tools may come later. ([DroneXL, 9 Oct 2026](https://dronexl.co/2026/10/09/faa-part-107-test-chart-questions-october-26/), [The Drone Girl, 13 Aug 2026](https://www.thedronegirl.com/2026/08/13/part-107-changes/)). I could not open faa.gov from the sandbox, so the advisory is cited through these two outlets.
- Self-reported test takers (27-30 Oct) describe **3 to 10** new chart questions per test ([Rotate](https://rotatepilot.com/part-107/chart-image-questions); unverified).
- **A second change matters more for us.** Since 29 Sep 2025 the FAA points to PSI's bulletin instead of the ACS blueprint. The reported weights are regulations 48%, airspace 20%, operations 25%, weather 5% and loading/performance 2% ([The Drone Girl](https://www.thedronegirl.com/2026/08/13/part-107-changes/)). Charts sit inside the 20% airspace share, so the feature our case leaned on drives roughly 12 of 60 questions.

## 2. Competitors that adapted (the market moved in 6 weeks)
| Product | Price | Current-sectional chart Qs | Bank | Guarantee |
|---|---|---|---|---|
| [Rotate Part 107 Pass](https://rotatepilot.com/part-107-pass) | $69 one-time; Charts Pack $19 | 87 (Oct 29 edition, keyed against FAA datasets, double-reviewed); 13-16 free | 470+, lessons, 543 flashcards, timed mocks, AI tutor | 100% refund plus $175 retest if you fail (conditions apply) |
| [Part 107 HQ](https://part107hq.com/) | $19 / **$39** / $59 | 58 (Oct 29 edition); 5 free | 759 (189 free), free mock | 7-day refund |
| [107 Charts](https://107charts.com/) | $19 (Gumroad PDFs) | 200 drills on original diagrams | 40-Q mock | 14-day refund |
| [Sectional Cue](https://sectionalcue.web.app/faa-testing-supplement-figures/) | not listed (Android) | supplement figures only | 1,150+ (152 free) | n/a |
| Incumbents (DPGS, Pilot Institute, DLA) | $199-299 | not checked | full courses | yes |

Part 107 HQ also runs a free GitHub study guide that ranks for the Oct 2026 change. Our $39 slot is taken by a bank twice our planned size, and Rotate already owns "guarantee + current charts" at $69.

## 3. Copyright basis and limits
- **Basis:** 17 U.S.C. 105(a): "Copyright protection under this title is not available for any work of the United States Government" ([Cornell LII](https://www.law.cornell.edu/uscode/text/17/105)). The FAA's chart FAQ: "All digital products published by the FAA are in the public domain and are not copyright protected", and no release or credit is needed ([FAA AeroNav FAQ](https://www.faa.gov/air_traffic/flight_info/aeronav/faq)).
- **Limits:**
  1. A tailored version must keep "all notations and symbology in the original products". So crops are fine but edited charts must keep the FAA symbols.
  2. The FAA endorses no private product and advises legal advice before marketing products built on its data. So we can't imply endorsement.
  3. Third-party reproductions (ASA's printed supplement, app redraws, competitors' annotated crops) carry their own copyright. Source only from FAA downloads.
  4. Live exam images can't be previewed, so no "real exam questions" claims.

## 4. Net per sale on Gumroad ([fees](https://gumroad.com/help/article/66-gumroads-fees.html))
Direct = 10% + $0.50 plus card 2.9% + $0.30. Discover = flat 30%. Affiliate at 30%: the affiliate carries 30% of the fees, and the commission is taken on the price (Gumroad doesn't say whether it is taken before or after fees; this assumes before).
| Price | Direct | Discover | Affiliate (30%) |
|---|---|---|---|
| $39 | $33.17 | $27.30 | $23.22 |
| $29 | $24.46 | $20.30 | $17.12 |
| $19 | $15.75 | $13.30 | $11.02 |

At $39 with a realistic mix (60% direct, 25% affiliate, 15% Discover) the blended net is about **$29.8**, not $33. The base case of 610 sales falls to about $18K/yr, and that was before four competitors appeared.

## 5. The only re-angle with a real edge (not recommended)
**"Your own airspace" drills.** Questions are generated from current FAA digital sectionals and keyed in code against FAA datasets: NASR airports and frequencies, Class Airspace shapes, the Digital Obstacle File and Special Use Airspace. Every 56-day chart cycle refreshes the bank automatically. The pilot picks their home area and drills thousands of keyed questions, against 58-87 at the best rivals, and it stays useful after the test for LAANC planning.
- **Price:** $19 charts-only, the market price. Net $15.75 direct, about $14 blended.
- **Why I still say no:**
  - It's a chart pack, and charts are about 20% of a test buyers prepare for with all-in bundles.
  - At 1% of ~61K candidates it makes about $8.7K a year.
  - It needs a GIS pipeline: GeoTIFF sectionals of ~100 MB each, plus airspace shapefiles. faa.gov is blocked from our cloud sandbox, so every 56-day refresh would depend on Feras's computer or a new environment allowance.
  - Rotate could copy the selling point with a page of copy.
- **Gate if the run builds it anyway:** a 30-day read at launch. Keep at 40+ sales. Kill below 15 sales or at 500+ users with fewer than 2% paying.

## 6. Recommendation for 17 Dec
1. **KILL Clearline.** It costs nothing: no code was written and nothing was bought.
2. **Lesson for `playbooks/apps`:** for exam-prep ideas, check the competitor scan against the exam's latest format change and blueprint. The 8 Dec scan priced the market as it was before 26 Oct and missed four products that adapted within weeks. Fast-moving exam formats reward incumbents who already rank, not new entrants.
3. **A&P mechanic tests**, the follow-on named on 10 Dec, need their own business study before any build. Run them through the idea filter like any new idea, not as "Clearline's engine". There is no Clearline engine to reuse.
