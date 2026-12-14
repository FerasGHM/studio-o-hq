# Business plan: faceless short-video generator (GM task from the 14 Dec weekly scan)

Status: written by the idea thread on 14 Dec 2026, then checked by the Auditor. **Recommendation: do not build now.** The reasons are in sections 2, 8 and the verdict.

## 1. Idea
A web app that turns a topic, a script or a Reddit post into a narrated 30-60 s vertical video with AI voice, stock-style AI images and captions, then schedules it to TikTok, YouTube Shorts and Reels. It's sold as a monthly subscription with a video allowance through Paddle.

## 2. Why it might be good, and the evidence against it
- **Demand is proven, with repeat payments.** Faceless.so has $47,582 MRR from 1,110 subscriptions (founded Aug 2023). StoryShort has $21,690 MRR from 393 subscriptions (founded Aug 2024, plans $39-$199). Both are on TrustMRR, Stripe-verified and updated 13 Dec 2026 (trustmrr.com/startup/faceless-so, trustmrr.com/startup/storyshort). Creators post daily, so they buy again every month.
- **Execution decides who wins.** A clone, AutoAIShorts, has $159 MRR (per the 14 Dec weekly scan).
- **The market is crowded and entry prices are low ($17-$39).** One comparison lists 7 generators with entry plans from $17 to $39 a month (ReelForge $17 for 30 videos, AutoShorts $19, Faceless.video $20, Faceless.so $29, Revid $39, StoryShort $39). Prices were checked 31 Oct-27 Nov 2026 (reelforgeai.io/compare/faceless-video-generators; that page is a competitor's own comparison).

## 3. Target market
People who run faceless channels on TikTok, YouTube and Instagram, mostly side-hustlers worldwide. The comparables have a combined ~1,500 paid subscriptions, so the paid market we can see is thousands, not millions.

## 4. How it makes money
- **Price:** $19 a month for 30 videos. That's at the low end, because we would enter late.
- **Unit cost for a 60 s still-image video:**
  - About 900 characters of narration at $0.04 per 1,000 characters on ElevenLabs Flash (elevenlabs.io/pricing/api, stored copy 13 Dec 2026): ~$0.04.
  - 12 images at $0.0005-0.0028 each for FLUX.1 schnell (pricepertoken.com/image/model/black-forest-labs-flux-schnell, undated): ≤$0.04.
  - Script from an LLM: ≤$0.01 (estimate).
  - Render compute: ~$0.01 (estimate).
  - Total ≈ $0.10 a video, or ~$3 a month for a subscriber who uses all 30.
- **Net per subscriber:** $19 − Paddle (5% + $0.50 ≈ $1.45) − $3 ≈ $14.5 a month.
- **Subscriber scenarios:**

| | Month 3 subs | Month 3 MRR | Month 12 subs | Month 12 MRR |
|---|---|---|---|---|
| Low | 5 | $95 | 10 | $190 |
| Base | 14 | $266 | 56 | $1,064 |
| High | 42 | $800 | 168 | $3,190 |

The scenarios are based on the comparables. AutoAIShorts has $159 MRR and sets the low case. StoryShort reached 393 subscriptions in about 28 months (Aug 2024 to Dec 2026), about 14 a month. Matching its pace sets the high case. The base case is a third of that pace, which is an assumption.

## 5. Plan, if it were built
- **Version 1 (about 4 weeks):** script from topic, TTS voice, image scenes, captions, render to MP4 on a worker, download. Auto-posting comes later, because each platform's API needs approval.
- **Gates:** 30 paying subscribers by day 60 to continue. Fewer than 10 means kill.

## 6. Marketing
Show results with our own faceless demo channels, use an affiliate programme (rate to be set; no source for the category's norm), and do SEO comparison pages (competitors already do). No claim of income or virality. YouTube's inauthentic-content rules make "get monetized fast" claims false for template content.

## 7. Cost for 3 months
- A domain, about $10.
- A render worker, about $20-40 a month (estimate, needs a quote).
- API usage that scales with use (~$0.10 a video).
- An ElevenLabs Creator plan, $22 a month, or pay-as-you-go.

That's about $150-200 for 3 months before revenue. It needs an investment case under the charter, because it isn't a $0 test.

## 8. Risks
- **The payment rail (the biggest risk).** Paddle lists "Content generation" as a *prohibited category* (last updated 13 Apr 2026). It covers "human-like faces in realistic, stylized, or animated forms" (restricted), deepfakes and voice impersonation (paddle.com/help/start/intro-to-paddle/what-am-i-not-allowed-to-sell-on-paddle). A secondary source says AI image generators are "outright prohibited" on Paddle, and that flagged AI products get a 1-3 week extended review (freemius.com/blog/payment-platform-restrictions-ai-apps). Faceless videos are mainly AI-made images. Paddle may refuse the product entirely, and blocking human faces may not be enough.
- **The customer's channel risk.** YouTube's July 2026 clarification lists "generic or repetitive content" as not monetizable, describing it as "content that looks like it's made with a template" (tubefilter.com, 13 Jul 2026). Customers' channels fail, and they churn.
- **The crowd.** At least 7 rivals, prices falling to $17, and we have no audience.
- **Reputation.** Portals and platforms are filtering "AI slop" (itch.io purge, 3 Nov 2026, from the weekly scan). Building a slop engine could hurt the studio's name.

## 9. Lessons used
- Check rails before building (Etsy and Stripe are unavailable from Jordan, so check Paddle's AUP early).
- The Clearline lesson: check fast followers and current competitors, not last year's market.
- Charter capital rule: any spend needs an investment case.
- Quality bar: we'd need to beat products with 2-3 years of polish.

## Verdict
**Do not build now.** Demand and margins are real, but we would be the 8th entrant at the lowest price, with a payment rail that restricts the category's usual images and a platform policy that undercuts the customer's goal. Revisit only with a distinct, workflow-led angle (customer pays for the workflow, not the AI output; this is the reviewer test freemius describes for Paddle) and evidence that a niche is underserved.
