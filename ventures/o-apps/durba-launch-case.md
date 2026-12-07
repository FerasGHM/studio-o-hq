# Board case: launch Durba (دُربة) web, Qudurat coach (pipeline stage 3)

Written 2026-12-07 by the GM for the 9:00 report. One decision: approve the launch setup and ~$170.

## Why (summary; full case in plan.md)
Saudi students pay for Qudurat prep (4 individual-developer apps in SA top-40 grossing Education; competitors $9.99/month, $39.99/year). Our product: daily adaptive practice, every mistake explained. Prototype built, 138 items (all 118 maths keys verified by code and re-solved by the Auditor), Auditor findings fixed.

## Launch setup
| Item | Choice | Cost | Status |
| --- | --- | --- | --- |
| Name | دُربة / Durba (no app with this name found in a store search) | - | Chosen |
| Domain | durba.app (fallback getdurba.com). Availability not yet verified: the cloud sandbox can't query registries | ~$8.20 first year at Cloudflare, $14.20 renewal ([costgoat, 1 Dec 2026](https://costgoat.com/compare/domains/app)); .com ~$10.46 | Needs Feras: Cloudflare account + purchase |
| Hosting | Cloudflare Pages on the domain, free plan, SSL included | $0 | Needs the Cloudflare account above |
| Payments | Gumroad membership: 39 SAR/month, 99 SAR/3 months, license key verified server-side | $0 upfront; ~13% + $0.80 per charge | Needs Feras's Gumroad account (being opened for O Digital) |
| Backend | Separate free Supabase project "studio-o-products" (never the company DB) | $0 | Needs Feras's explicit yes (permission system blocks the agent) |
| Email | Cloudflare Email Routing (support@ on the domain) | $0 | With the domain |
| Content QA | Native Saudi reviewer for verbal items before public test (~5 hours, estimate) | ~$150 (estimate, freelancer rates) | GM hires once approved |
| Marketing | Organic TikTok/Snapchat from the real app | $0 | Needs the O Apps TikTok account |

**Total launch cost: about $160-170, then ~$15/year for the domain.** Revenue gate on 26 Dec: ≥ 20 paying subscribers or ≥ 3% of weekly users paying, plus ≥ 300 users with D7 ≥ 15%; kill rules in plan.md.

## Asks for Feras (identity/money only)
1. Cloudflare account; buy durba.app (or getdurba.com).
2. Gumroad: create the Durba membership product (GM sends exact settings).
3. Yes to the free Supabase products project (or create it).
4. TikTok account for O Apps.
5. Approve ~$150 for the native reviewer.
