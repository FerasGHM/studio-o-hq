# Audit: 14 Dec idea run, two business plans

Auditor, 14 Dec 2026. All cited sources opened (stored copies 10-13 Dec). Both plans have all 9 template sections.

## A. Chess analysis plan: PASS WITH FIXES

Confirmed: TrustMRR Chessigma ($14,132, 1,116 subs, 1,601,397 visitors, Mar 2025, Stripe, bootstrapped, open source, updated 10 Dec); chessigma.com/pricing ($14 / $97 / $490; free unlimited review); Chess.com 8562418 (1 review a day free, unlimited on Platinum/Diamond); Stockfish GPLv3 and ChessBase settlement. Ratio $8.82 per 1,000 visits and the table maths are correct.

1. "Chessigma had a 9-month head start" -> "Chessigma had a 21-month head start (founded March 2025, TrustMRR)".
2. Revenue basis overclaims: Chessigma's ratio is earned at $14 / $97; we charge half. Change "the low case uses a quarter of it" -> "at half Chessigma's price the same conversion gives about $4.4 per 1,000 visits; the cases use ¼, ½ and all of that". Table -> Low ~$6 / ~$22, Base ~$44 / ~$220, High ~$265 / ~$1,320 (month 3 / month 12).
3. "the base case nets about $350 a month at month 12" -> "the base case nets about $195 a month at month 12" (~31 monthly subs x ($6.99 - $0.85 fee)). Even on the old $440 figure the net is ~$386, not $350.
4. Template s4 asks for a conversion assumption. Add: "Chessigma converts about 0.07% of monthly visitors to paid subs (1,116 / 1.6M, TrustMRR)." The 1% day-60 gate is about 14x that; label it a stretch gate.
5. "Our app code would likely have to be open-source too" -> "Our app code may have to be open-source too if it is combined with the engine (legal question, not settled by the source)". The ChessBase page shows enforcement only.

Verdict "do not build" follows: core feature free at Chessigma (confirmed) and Lichess; fixes 2-3 make the case weaker still.

## B. Faceless video plan: PASS WITH FIXES

Confirmed: TrustMRR Faceless.so ($47,582, 1,110, Aug 2023) and StoryShort ($21,690, 393, Aug 2024, $39-$199), both updated 13 Dec; ReelForge page (7 tools, $17-$39, checked 31 Oct-27 Nov); ElevenLabs Flash $0.04/1K, Creator $22; FLUX schnell $0.0005-$0.0028 (undated); Paddle wording and 13 Apr 2026 date; freemius 1-3 weeks; tubefilter 13 Jul 2026. Unit cost ~$0.094 (~$0.10), $2.82 a month, Paddle $1.45, net $14.55 and the MRR table maths are correct.

1. "StoryShort reached 393 subscriptions in about 16 months" -> "in about 28 months (Aug 2024-Dec 2026, TrustMRR)".
2. The scenario table follows from fix 1. StoryShort's pace is ~14 subs a month, so High 60 / 400 overclaims. Change to High 42 subs $800 / 168 subs $3,190; Base (a third) 14 subs $266 / 56 subs $1,064. Low unchanged.
3. "prices are falling" (s2) and "prices falling to $17" (s8) -> "entry prices are low ($17-$39)" and "entry prices as low as $17". The ReelForge page is one snapshot, not a trend.
4. "about 8 subscriptions ($159 MRR)": the sub count assumes our $19 price. Change to "$159 MRR (subscriber count not checked; per 14 Dec scan)".
5. "affiliate programmes at 30% (common in this category)" -> "affiliate programmes (rate to be set; no source checked)".
6. "(pricepertoken.com, undated)" -> "(pricepertoken.com/image/model/black-forest-labs-flux-schnell, undated; DeepInfra $0.0005, Together $0.0028)".
7. s8 understates the rail risk. Add: "Paddle lists 'Content generation' as a prohibited category (item 16), and freemius says AI image generators are 'outright prohibited' on Paddle (secondary)." In the verdict, change "which fits Paddle's test" -> "which fits the workflow-vs-output test freemius reports Paddle uses (secondary)".
8. Tubefilter quote is spliced. -> "YouTube's July 2026 clarification says 'generic or repetitive content', including 'content that looks like it's made with a template', is not allowed to be monetized (tubefilter.com, 13 Jul 2026)".

Verdict "do not build now" follows. The corrected high case is less than half the plan's, which strengthens it.
