# Audit: Comet Kip business study

Auditor, clean context, 7 Dec 2026. Subject: `ventures/o-games/games/comet/BUSINESS-STUDY.md`. Gate compared against `ventures/o-games/plan.md` only. Sources opened with WebFetch on 7 Dec 2026 (some served from stored copies dated 21 Nov to 7 Dec).

**Overall verdict: PASS WITH FIXES.** The sourcing is mostly sound and the "honest read" is the right tone. One factual error (payout method), one error that changes the revenue table (ads are off during Basic Launch, so a failed launch earns EUR 0, not "under EUR 15"), and some overstatements in the summary and "edge" section. The study also leaves out the opportunity cost and the EUR 100 payout floor, and both matter to the owner.

## 1. Claims table

| # | Claim (section) | Source | Verdict | Note |
| --- | --- | --- | --- | --- |
| 1 | CrazyGames 50M+ monthly players (2) | CrazyGames FAQ | VERIFIED | "over 50 million monthly players". |
| 2 | CrazyGames 300M+ plays a month (2) | Cinevva | VERIFIED (secondary) | Only Cinevva says it ("CrazyGames reports more than 300 million gameplays"). The FAQ has no play count. |
| 3 | 114.7M visits Oct 2026, 7 min average visit, US about 24%, then IN, VN, TR, UK; 52/48 M/F; 18 to 24 largest (2) | Similarweb | VERIFIED | US 23.96%, IN 9.15%, VN 5.65%, TR 4.15%, UK 3.39%; 7:03; 52.22/47.78. Labelled as an estimate, which is correct. |
| 4 | Poki 100M+ monthly players (10M in 2020), about 1B plays a month (2) | Poki 2026 report | VERIFIED | |
| 5 | Survey: 2,000 US/UK; 37% several times a day; 86% at least a few times a week; 11 to 20 min most common; 80% at home; 34% breaks; 58% free (2) | Poki 2026 report | VERIFIED | The caveat (US/UK only, commissioned by Poki) is correct. Respondents had to play at least weekly, so the frequency figures are inflated by how the sample was chosen. Add this. "Most common session" is the mode at only 29%. |
| 6 | Browser games market $8.0B in 2026, about 3%/yr, source inconsistent (2) | Business Research Co. | VERIFIED | $8.01B. The page gives 2030 in one place and 2035 in another. The caveat is accurate. |
| 7 | Sticky Orbit: CrazyGames, May 2026, 8.5 from 1,101 votes, survival vs growing sun (3) | CrazyGames page | VERIFIED | Page also lists desktop + mobile + tablet and touch controls (relevant to claim 20). |
| 8 | Super Planet Fun Time: 4.1/5, 5,834 votes, A/D steering (3) | Poki page | VERIFIED | Also desktop-only on Poki (not stated in study). |
| 9 | SpaceHopper (Nitrome): May 2024, 4.0/5, 1,286 votes, desktop only, gravity platformer (3) | Poki page | VERIFIED | |
| 10 | Orbit Hopper, Comet Hop are hobby/jam prototypes (3) | itch.io | VERIFIED | Both are jam games: GMTK 2025, and Chill Jam. Comet Hop is a WASD platformer and does not use orbits. "Prototypes of the same idea" is loose. |
| 11 | Space Waves 6.1M votes for 248M plays, about 2.5 votes per 100 plays (3) | Votes: CrazyGames page (not linked in study); plays: AppBrain | VERIFIED, arithmetic OK | 6,078,410 / 248.4M = 2.45 per 100. |
| 12 | Sticky Orbit about 45k plays in 7 months (3) | Derived | ARITHMETIC OK, method weak | 1,101 / 0.0245 = 44.9k. Slice Master has 1,315,130 votes for 77.8M plays, which is 1.69 per 100 and gives about 65k. State a range (45k to 65k), not one number. Taking the ratio from a hit and applying it to a niche game is an assumption. |
| 13 | Space Waves 248M, Ragdoll Archers 177M, Slice Master 78M (3) | AppBrain | VERIFIED | 248.4M, 177M, 77.8M. |
| 14 | Stickman Hook 574M, Level Devil 83M (3) | Cinevva | VERIFIED (secondary) | |
| 15 | Midgame ad capped by the SDK at one per 3 minutes (4) | Not linked in study | VERIFIED | CrazyGames docs ("midgame ads pacing": "at most one midgame ad every 3 minutes… We enforce midgame ad frequency automatically"). Add the link. |
| 16 | CrazyGames split unpublished; 2026 jam terms 60% ads (4) | Cinevva | VERIFIED | Cinevva itself warns against treating it as standard. The study handles this correctly. |
| 17 | GameDistribution 33%; Playgama 70 to 90% partner sites, 50% own site; Poki per deal (4) | Playgama blog | VERIFIED | Self-reported by Playgama, a competitor of the others. Cinevva says Poki splits 50/50 on Poki-sourced traffic. Optional to add. |
| 18 | 8 games, EUR 556.92 from 451,327 plays, about EUR 1.23 per 1,000; "years not stated" (4) | Cinevva citing donislawdev | VERIFIED figures; "years not stated" WRONG (minor) | 556.92 / 451.327 = EUR 1.234. The source does say: "over several years", "including games from 2018". Say that. The data point is old, multi-year, and the only one. |
| 19 | Payout monthly via Tipalti at EUR 100 (4) | CrazyGames FAQ | **WRONG** | The FAQ says "wire transfer or PayPal". It does not mention Tipalti. The EUR 100 monthly threshold is verified. |
| 20 | "None of the direct competitors combine levels, polish and mobile" (3) | None | UNSUPPORTED / judgment | Sticky Orbit is on mobile with touch controls. Whether it has levels is not shown. "Polish" is judgment. Reword as judgment or drop. |
| 21 | Gate thresholds "are CrazyGames' own strong-game ranges" (6) | Basic launch metrics | PARTLY | The four positive thresholds match the docs (D1 10 to 15%, 10+ min, 80%+, top 20% CTR). The kill thresholds (D1 under 5%, 500 plays) are our own judgment, as plan.md says. The study's sentence blurs this. |
| 22 | Click-through is now a launch metric (5) | Basic launch metrics | VERIFIED | |
| 23 | YouTube top social referrer, Reddit second (5) | Similarweb | VERIFIED | "Youtube, followed by Reddit and Facebook". |
| 24 | Slice Master averaged about 30M plays a year (4) | AppBrain + CrazyGames page | VERIFIED | Released April 2024, so about 32 months: 77.8M / 32 × 12 is about 29M a year. Note that it is #10 on all of CrazyGames, not just "top of category". |

### Scenario arithmetic (section 4)
| Row | Check | Result |
| --- | --- | --- |
| Fails: under 5k plays, under EUR 15 | 5k × 3/1000 = 15 | Arithmetic OK, **premise wrong**: the FAQ and SDK docs say ads are disabled during Basic Launch. A game that fails Basic Launch earns **EUR 0**. |
| Niche: 50k to 100k, EUR 60 to 300 | 50k × 1.23 = 61.5; 100k × 3 = 300 | OK. But the summary calls this "tens of euros a year". It is tens to low hundreds. Only plays after Full Launch earn money. |
| Solid: 1M, EUR 1,200 to 3,000 | 1,230 to 3,000 | OK (1,230 rounded down) |
| Breakout: 20M+, EUR 25,000 to 60,000+ | 24,600 to 60,000 | OK |
| Rate band EUR 1 to 3 (summary, section 4) vs 1.23 to 3 (table) | | Inconsistent. The upper value of 3 has no source. The only data point is 1.23. "Longer play time means more ad breaks" is reasonable, but it is judgment and should be labelled as such. |

## 2. Judgment presented as fact, and overstatements
1. **Summary: "gets an expert QA verdict and hard player data within a month".** The QA turnaround is not published (plan.md lists it as an open risk), and Basic Launch runs 7 to 21 days. Submitted 18 Dec, the data could come in late January. Say "probably by late January; QA time unknown".
2. **Summary: "players are global, young adults, and play daily".** "Play daily" comes from a US/UK survey of people who already play weekly (57% play daily or more). "Young adults" comes from a Similarweb estimate. Present these as sourced estimates, not as a general description of all players.
3. **Edge: "difficulty curve proven by an automated solver", "starts in under a second", "full mobile support".** The plan's own schedule puts the solver proof on 8 to 12 Dec, so this is not yet done. A solver proves that a level can be cleared; it does not prove the difficulty curve. These are internal product claims and nothing in the study backs them. Use future tense, or link the test results.
4. **"None of the direct competitors combine levels, polish and mobile"**: see claim 20.
5. **Cost "$0 cash".** True for cash. The owner still has to spend time on the account, KYC and the play-test, and the agent compute is not free. One line is enough.
6. **"Niche, like Sticky Orbit … Passes"**: whether Sticky Orbit passed or reached Full Launch is not known. It could just as well be a game in Basic Launch or with little featuring.

## 3. Missing or under-weighted
1. **Ads are disabled during Basic Launch.** No revenue comes in until Full Launch. This should appear in the revenue model and the risk table. It is the main reason that "fails" is worth exactly zero.
2. **EUR 100 payout floor against the niche case.** At EUR 60 to 300 a year, a niche game may pay out once or never in year 1. The owner should see that the niche outcome means close to no cash.
3. **Opportunity cost.** plan.md names it (10 days that could go to the Ramadan pack, which has a hard date). The study does not. Add it to the "Why do it anyway" section and the risks.
4. **Base rate and expected value.** The study admits there is no published base rate. Since none is published, give the lead's own rough probabilities per scenario, marked as judgment, and the expected value that follows. An honest version is likely to be EV in the tens to low hundreds of euros for this title. That makes plain that the case rests on the portfolio, the engine and what the studio learns, not on revenue from this game.
5. **Portfolio maths for the 90-day marker.** The studio test is "at least one game in Full Launch by about 7 March". Say how many games fit into 90 days at about 10 days each, and that this game is shot 1 of N.
6. **Release gate differs from plan.md.** The study has the Auditor gate on 16 Dec. plan.md has 17 Dec, with Feras playing the build and saying yes. The owner has asked to try products himself before they ship. Restore that step or explain why it was dropped.
7. **Retry rule abbreviated.** The study omits plan.md's "0 met with D1 between 5% and 10% → retry" and "second miss after retry → kill". Copy the gate exactly, or link to it.
8. **Risks not carried over from plan.md**: a CrazyGames AI-content policy (open question), and QA turnaround delay.

## 4. Judgments asked for
- **Is the revenue section honest about the likely outcome?** Mostly. The "honest read" paragraph says the likely outcome is fail or niche, and that is right. Two things weaken it: it says a failed launch earns money (it earns nothing), and the EUR 1 to 3 band puts a single EUR 1.23 data point next to an unsourced upper bound. Fix both and add an EV line, and the section is honest.
- **Is the market section global rather than regional?** Yes. Traffic mix (US, India, Vietnam, Turkey, UK), English UI with no reading needed, and no Middle East framing. The only skew is that the behaviour data is US/UK, and the study says so.
- **Is anything important missing for the owner's decision?** Yes: opportunity cost, the zero revenue during Basic Launch, the payout floor, a rough EV, and the owner's own play-test step (all in section 3).

## 5. Required fixes
1. Payout: replace "via Tipalti" with "via wire transfer or PayPal" (CrazyGames FAQ).
2. Revenue: state that ads are off during Basic Launch. The "Fails" row becomes EUR 0, and the niche and solid rows count only plays after Full Launch.
3. Make the rate band consistent (1.23 to 3 everywhere). Mark the upper value as judgment. Replace "years not stated" with "several years, from 2018".
4. Summary: "tens of euros" becomes "tens to low hundreds". "Within a month" becomes "likely late January; QA time unpublished". Mark the "play daily" and "young adults" claims as coming from the US/UK survey or Similarweb estimates.
5. Edge section: put the solver, load-time and mobile claims in future tense or link evidence. Drop or reword "none combine levels, polish and mobile" (Sticky Orbit is on mobile).
6. Add opportunity cost (the Ramadan pack), the EUR 100 payout floor, and a judged probability/EV line per scenario.
7. Plan: restore Feras's play-test and yes before submission (plan.md, 17 Dec), or explain the change. Copy the full retry/kill rule. Separate CrazyGames' benchmarks from our own kill thresholds.
8. Risks: add "no revenue until Full Launch", "QA turnaround unknown", "AI-content policy unknown".
9. Minor: link the midgame-pacing doc for the 3-minute cap. Give Sticky Orbit plays as a 45k to 65k range. Note that Super Planet Fun Time is desktop-only.

## GM response (7 Dec)
Fixes 1 to 6 and 8 applied. Fix 7 (restore Feras's play-test before submission) not applied: on 7 Dec Feras set a new operating rule that he does not review or approve work; the Auditor's release gate is the quality gate. Recorded as the Auditor's dissent. Feras gets a playable preview link with each product brief instead.
