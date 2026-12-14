# Business plan: chess game-analysis web app (GM task from the 14 Dec weekly scan)

Status: written by the idea thread on 14 Dec 2026, then checked by the Auditor. **Recommendation: do not build.** The reasons are in sections 2, 8 and the verdict.

## 1. Idea
A web app where players paste or import their Chess.com and Lichess games and get a full engine review with coaching notes. It's paid by subscription through Paddle. The engine (Stockfish, compiled to WebAssembly) runs in the browser, so serving costs are near zero.

## 2. Why it might be good, and the evidence against it
- **Demand is real.** Chess.com's free tier gives 1 full Game Review a day. Unlimited review needs the Platinum or Diamond plan (support.chess.com/en/articles/8562418, stored copy 13 Dec 2026). So players do pay for unlimited reviews.
- **A web-only comparable earns money.** Chessigma has $14,132 MRR from 1,116 subscriptions and 1,601,397 visitors in the last 30 days (trustmrr.com/startup/chessigma, updated 10 Dec 2026, Stripe-verified; founded March 2025, bootstrapped, open source).
- **The catch:** Chessigma gives *unlimited game review away free*. It charges for training features instead: an opening trainer, human-like bots, Woodpecker sets, personal plans and more AI coach uses. Prices are $14 a month, $97 a year or $490 lifetime (chessigma.com/pricing). Lichess analysis is also free. Our core feature would be free at two strong rivals on the day we launch. The money is in a training suite, and Chessigma had a 21-month head start building one (founded March 2025).

## 3. Target market
Online chess players worldwide who play on Chess.com or Lichess and want to improve. They're mostly US/EU adults. Size: Chessigma alone reports 1.6M visits a month. No source we opened gives a market total, so none is claimed.

## 4. How it makes money
- **Model:** free game review plus a paid training tier, the same as the comparable. A paid-only review would lose to the free ones. Price $6.99 a month or $49 a year, undercutting Chessigma's $14 / $97.
- **Conversion assumption:** Chessigma converts about 0.07% of monthly visitors into paid subscriptions (1,116 / 1.6M). We assume the same rate.
- **Revenue basis:** Chessigma earns about $8.8 MRR per 1,000 monthly visits ($14,132 / 1.6M) at its $14 / $97 prices. We'd charge about half as much, so at the same conversion that's about $4.4 per 1,000 visits. That's still a winner's ratio, so the low case uses a quarter of it and the base case half.

| | Month 3 visits | Month 3 MRR | Month 12 visits | Month 12 MRR |
|---|---|---|---|---|
| Low (¼ of $4.4) | 5,000 | ~$6 | 20,000 | ~$22 |
| Base (½ of $4.4) | 20,000 | ~$44 | 100,000 | ~$220 |
| High ($4.4) | 60,000 | ~$265 | 300,000 | ~$1,320 |

The visit numbers are assumptions with no evidence behind them. We have no chess audience, and the 12 Dec scan found little proof that short-video clips bring traffic. After Paddle's fee (5% + $0.50 per transaction), the base case nets about $195 a month at month 12.

## 5. Plan, if it were built
- **Version 1 (about 3 weeks for one builder):** PGN import and username import (the Lichess API is public, and Chess.com's published-data API is read-only), Stockfish WASM review, move classification, a blunder trainer from your own games, Paddle checkout.
- **Gates:** 1,000 weekly active reviewers by day 30 and 1% paid by day 60 to continue. A 1% paid rate is about 14 times Chessigma's visitor-to-paid rate, so this gate is deliberately strict. Fewer than 300 weekly users by day 30 means kill.

## 6. Marketing
Reddit r/chess and r/chessbeginners (self-promotion rules are strict), SEO for "free game review" (Chessigma and Chess.com already rank), and chess creator sponsorships (paid, no budget). The honest hook would be "unlimited reviews free", but that's exactly Chessigma's hook.

## 7. Cost for 3 months
A domain at about $10. Static hosting free (Cloudflare Pages). Engine compute is on the client. Supabase free tier. Paddle fees only on sales. No paid tools. Total about $10 plus builder time.

## 8. Risks
- **The free incumbent:** Chessigma and Lichess give the core feature away. Without a feature they lack, this is a look-alike product.
- **GPL:** Stockfish is GPLv3. Distributing it to browsers means the engine source, plus any work combined with it, must be offered under the GPL. Chessigma's open-source listing is consistent with this, and the ChessBase case shows the Stockfish team enforces it (stockfishchess.org/blog/2022/chessbase-stockfish-agreement). If our app counts as combined with the engine, its code may have to be open-sourced too, and then anyone could copy it.
- **Distribution:** we have no chess audience, SEO is held by incumbents, and there's no paid budget.

## 9. Lessons used
- playbooks/apps (Clearline kill): scan current competitors before building. Here that scan finds a free, open-source competitor doing the core job.
- The web-vs-store and free-rival check from the Life in the UK study: free web rivals sink web-only paid products.
- The look-alike rule.

## Verdict
**Do not build.** Demand is proven, but the paid part of the market belongs to training suites built on free review, and both leaders give review away free. Revisit only if we find a chess feature that Chessigma and Lichess both lack and players ask for, with evidence.
