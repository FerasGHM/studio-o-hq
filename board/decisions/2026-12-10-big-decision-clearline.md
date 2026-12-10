# Big decision 2026-12-10: start Clearline (FAA Part 107 web coach)?

**Decision: HOLD. Don't start the build this week.** Re-plan, then re-decide on Thursday 17 Dec.

## Case (ideas/2026-12-08/clearline-business-case.md)
- 73,914 Part 107 tests in 2025, rising; pass rate falling to 82.96%; $175 per attempt.
- Web incumbents charge $199-299.
- $39 one-time on Gumroad nets $33.17.
- 12-month low/base/high: $6K / $20K / $40K.
- Launch cost about $15.

## Auditor (clean context): figures verified
- Volumes, pass rates, fee, competitor prices, App Store data, test format and revenue maths all check out.
- **Struck:** "FAA content is free to use" had no citation (probably true under 17 U.S.C. 105, but third-party chart reproductions are not covered).
- **Missing from the net figures:** affiliate sales (30%, net about $23) and Gumroad Discover sales (net about $27).

## Strongest case against (independent subagent)
1. **The test changed on 26 Oct 2026.** It now uses current sectional excerpts that are not in the supplement, and the FAA does not publish them. More changes are pending under the FAA's Graphics Conversion Project. Sources: https://uavcoach.com/part-107-changes-2026/ and https://dronelife.com/2026/10/09/faa-part-107-test-changes-october-2026/. Our plan's "60+ drills on supplement figures" trains for the old format.
2. **A cheaper rival already sells our core feature.** Rotate offers interactive chart questions free, a $19 Charts Pack and a $69 Pass with a pass guarantee, and it is already active on Reddit (https://rotatepilot.com/part-107/chart-image-questions). We would launch as the third-best option into a moving target.
3. **The base case needs too many free users.** 610 sales at a 3-5% conversion means 12-20K free users, which is 20-33% of all candidates.
4. **Chargebacks:** Gumroad holds back 25% of the balance above a 1.5% chargeback rate.

## Best alternative (independent subagent)
No candidate is clearly better than Part 107.
- **FAA A&P mechanic tests** have more pain: pass rates of 63-74%, about 57K tests, and incumbents at $179+. But they are three exams, about three times the scope. Treat A&P as the follow-on on the same engine.
- **Ham radio and CDL are weaker:** ham radio has free incumbents and a low price ceiling; CDL is crowded and per-state.

## Why HOLD and not build or kill
- Two objections go to the core of the plan: the content format is out of date, and a guaranteed rival undercuts us. Fixing them changes the product, not the details.
- Feras's rule is "testing means launch" (no landing-page demand tests), so the subagent's 3-day fake-door test is not used. The re-plan must instead show a product that beats Rotate on the new format before we build.
- The games pipeline (Douse, Comet Kip, Echo, Crane) is Feras's focus this week, and building Clearline now would compete for it.

## Re-plan required (owner: the idea-run thread, due 16 Dec)
1. Verify the Oct 2026 change against FAA sources, and redesign the chart drills for current sectional excerpts (a legal source for current charts: FAA digital sectionals are free).
2. Position against Rotate: decide price, guarantee and what we do better. Include affiliate and Discover net figures.
3. Cite the copyright basis (17 U.S.C. 105) and state the limits on chart reproduction.
4. If it still clears the filter, it comes back on 17 Dec. A&P is queued as the follow-on.

**Strongest dissent kept:** Part 107 is still the best web exam-prep opening we've found (largest volume, one exam, highest web prices, a visual hook). Holding costs about a week of SEO age.

## Update 2026-12-10 13:30Z: KILLED (decided early, no need to wait for 17 Dec)
The re-plan (board/decisions/2026-12-10-clearline-replan.md) confirmed both objections. Four products already sell current-sectional chart drills at $19-69, and Part 107 HQ sits at our exact $39 price with a 759-question bank. Charts are only about 20% of the test under the new weighting, and the blended net at $39 is about $29.8. The only re-angle (auto-generated "your own airspace" drills at $19) comes to about $8.7K a year and needs a GIS pipeline we can't run from the sandbox. **Decision: KILL Clearline.** Sunk cost is $0: no code written, nothing bought.
- **Lesson** (playbooks/apps): for exam-prep ideas, scan competitors against the exam's latest format change and blueprint. Exam formats that move fast favour incumbents who already rank.
- **FAA A&P mechanic tests:** these go through the idea filter as a new idea with their own business study. There is no Clearline engine to reuse.
