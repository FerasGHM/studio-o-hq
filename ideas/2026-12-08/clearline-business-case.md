# Business case: Clearline, FAA Part 107 drone exam coach (8 Dec 2026)

Survivor of the 8 Dec idea run (1 of 20 app ideas). Preview: `previews/clearline.html`. Backing data only; Feras is briefed in chat.

## 1. Idea
A web coach for the US FAA Part 107 remote pilot knowledge test. Its core is interactive sectional-chart drills (airspace, chart symbols, obstacle heights), the area candidates find hardest. It adds an adaptive question bank and an explanation for every wrong choice.

## 2. Why it's good (evidence)
- **Volume is real and rising.** UAG knowledge tests taken: 63,935 in 2023, 67,576 in 2024 and 73,914 in 2025. These count tests, not people, so retakes are included ([The Drone U, from FAA data](https://www.thedroneu.com/blog/part-107-pass-rate/)).
- **The pass rate is falling:** 87.07% in 2023, 84.20% in 2024 and 82.96% in 2025 (same source). More people are failing a paid test.
- **A fail costs money.** Testing centres charge about $175 per attempt ([FAA FAQ](https://faa.gov/faq/how-much-does-it-cost-get-remote-pilot-certificate)).
- **People already pay a lot, and on the web.** Drone Pilot Ground School charges $299 ([site](https://dronepilotgroundschool.com/faa-drone-test-prep)), Pilot Institute $249 and Drone Launch Academy $199 ([The Drone Girl, Nov 2025](https://www.thedronegirl.com/2025/11/12/best-part-107-test-prep-courses-money-back-guarantee/)). Most of the money in this category is on the web, not in the app stores, which is the check our Life in the UK lesson asks for.
- **Store apps sell too, but cheaply.** Part 107 Exam Center is rated 4.6 from 636 ratings and sells a $9.99 "All Exams Subscription" plus $2.99-4.99 topic packs ([App Store](https://apps.apple.com/app/id1527940259)).
- **The content source is free to use.** FAA test-supplement figures and FAA regulations are US government works. Our quant-key verification approach from Durba carries over: every answer cites its 14 CFR 107 section or chart legend item.

## 3. Target market
US aspiring commercial drone pilots: real-estate photographers, roofers, inspectors and agriculture operators. About 61K candidates a year. This is an assumption: 73,914 tests in 2025 less about 12.6K failed attempts (17% fail rate), treating each fail as one retake. English only. A secondary market is the recurrent online training every 24 months, which is free from the FAA, so it isn't counted.

## 4. How it makes money
- **Free:** 10 drills a day, including chart drills, with full explanations. This is the hook and the SEO surface.
- **Paid:** one-time "until you pass" access at $39 for the full bank (400+ items), 3 full mock exams and a weak-area tracker. It sits between the ~$10 store-app subscriptions and the $149-299 video courses. A $59 tier with a pass guarantee (refund if you fail) gets tested after launch, once there is data.
- **Checkout:** Gumroad, which pays out to Jordan and acts as merchant of record. About $33 net per $39 sale after Gumroad's fees (~10% + $0.50 plus card ~2.9% + $0.30).
- **Revenue at 12 months** (assumptions, not forecasts; capture rate of ~61K candidates a year):
  - low: 0.3%, about 183 sales, about $6.1K net;
  - base: 1%, about 610 sales, about $20K net;
  - high: 2%, about 1,220 sales, about $40K net.
- **Revenue at 3 months:** SEO is slow to start, so expect about 15, 60 or 150 sales at ~$33 net: about $0.5K (low), $2K (base) or $5K (high). That is a quarter or less of the 12-month pace, because organic search takes months to rank.

## 5. Plan and gates
- **Version 1 (7-10 days, reusing Durba's engine):**
  - 400+ items across the ACS areas (regulations, airspace and charts, weather, loading and performance, operations);
  - 60+ chart drills on FAA supplement figures;
  - per-choice explanations with citations;
  - adaptive daily set, 3 timed 60-question mocks (the real test is 60 scored questions, 120 minutes, 70% to pass; confirmed by the Auditor from Drone Launch Academy's guide, see `audits/2026-12-08-idea-run-clearline.md`).
- **Setup:** own domain, Cloudflare hosting, Gumroad product, Supabase for progress and licence checks.
- **Gate at launch + 30 days** (30, not 14, because SEO is the main channel):
  - keep and scale if there are 30 or more sales, or at least 3% of 500+ free users pay;
  - kill if there are fewer than 150 users and no post passes 5K views, or 500+ users and nobody pays;
  - otherwise run one more 30-day round on the weakest link.

## 6. Marketing (truthful, native)
- **SEO pages:** "part 107 sectional chart practice", "part 107 practice test free" and one page per airspace class. Each page is a live drill, not an article.
- **Short video (YouTube Shorts and TikTok):** "Can you read this chart in 10 seconds?", recorded from the real product. This format suits the content: a chart, a question, then the reveal.
- **Communities:** r/drones and Part 107 Facebook groups, giving help first, with a free chart drill link.
- **Affiliates:** 30% to drone YouTubers through Gumroad affiliates.
- **Claims we must not make:** no pass-rate claims until we have our own data, and no "AI" claims.

## 7. Cost (launch plus 3 months)
- Domain: about $12.
- Hosting: Cloudflare Pages free tier.
- Supabase: the existing products project.
- Gumroad: no upfront fee.
- Total: about $15 plus the build time. No paid tools needed.

## 8. Risks
- **Free alternatives exist.** Drone Pilot Ground School and FAA sample questions offer free practice tests. Our answer is interactive charts and per-trap explanations. If free users don't convert by day 30, that is the kill signal.
- **Incumbents rank well on SEO.** Short video is the faster channel, and the kill rule measures it.
- **Accuracy.** An aviation error would kill trust. Every item cites its source, and the Auditor samples 20% against the regulation text before launch.
- **Rule changes.** The FAA's BVLOS rule (Part 108) is in progress and could change the test content. We track the ACS version and date-stamp the bank.

## 9. Lessons used (playbooks/apps)
- No. 2: dedupe generated items.
- No. 4: a trap explanation for each distractor.
- No. 6: willingness-to-pay buttons show the price and log the contact.
- No. 7: no AI claims.
- No. 8: checked free web tools as well as store apps.
- The Life in the UK lesson: confirmed the money is on the web here.
