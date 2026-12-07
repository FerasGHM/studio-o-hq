# Backing data: payouts from Jordan, and mobile subscription apps sold through organic TikTok/UGC

Date: 2026-12-07. Author: GM (Chief Researcher job). Status: raw research for the board discussion, not yet Auditor-checked.
Supersedes the Qatar payout table in `2026-12-07-first-market-scan.md`: Feras is based in Jordan.

## Payouts from Jordan (checked 2026-12-07)

| Rail | Jordan? | Source |
| --- | --- | --- |
| Google Play merchant account | **Yes** (USD) | [Google Play Console Help](https://support.google.com/googleplay/android-developer/answer/9306917) |
| Apple App Store | Very likely (Jordan is a storefront); confirm in App Store Connect banking | [Apple banking info](https://developer.apple.com/help/app-store-connect/reference/banking-information) (country list not readable) |
| Gumroad | **Yes**, bank payouts in JOD | [Gumroad Help](https://gumroad.com/help/article/13-getting-paid) |
| Paddle (software only) | **Yes**, Jordan not on its unsupported list | [Paddle](https://www.paddle.com/help/legal/sanctions/which-countries-are-supported-by-paddle) |
| Lemon Squeezy | Jordan bank payouts listed, but no new sign-ups, shuts 31 Mar 2027 | [Lemon Squeezy docs](https://docs.lemonsqueezy.com/help/getting-started/supported-countries) |
| CrazyGames | Yes (wire or PayPal, €100 minimum) | [CrazyGames FAQ](https://docs.crazygames.com/faq/) |
| Fiverr | PayPal / Payoneer payouts; country limits per provider | [Fiverr Help](https://help.fiverr.com/hc/en-us/articles/360010530058-Withdrawing-your-earnings-managing-payout-methods) |
| Payhip + PayTabs | **Yes**: Payhip connects PayTabs, which lists Jordan (also KSA, UAE, Egypt, Kuwait, Oman, Iraq); PayTabs fee about 2.25% per transaction, regional setup/monthly fees possible. Useful for Arabic/MENA card buyers | [Payhip Help](https://help.payhip.com/article/372-connect-your-paytabs-account) |
| Etsy | **No**, Jordan not on Etsy Payments list | [Etsy Help](https://help.etsy.com/hc/articles/115015710408) |
| Stripe | **No** ("Stripe is not supported in Jordan", doola, an interested source) | [doola](https://www.doola.com/stripe-guide/how-to-open-a-stripe-account-in-jordan) |
| Shopify Payments | No; local gateways such as PayTabs exist as Shopify apps | [PayTabs Jordan app](https://apps.shopify.com/paytabs-jordan) |
| Amazon Associates / KDP | Not confirmed for Jordan bank deposit; cheque fallback | [Associates](https://affiliate-program.amazon.com/gp/associates/help/t3/a2), [KDP](https://kdp.amazon.com/help/topic/GJD7DFFX6X88AK46) |

Implication: app stores (Google Play confirmed), Gumroad, Paddle and game portals are open. Etsy and Stripe are not, unless Feras later sets up an entity abroad (a board question only when a winner needs it).

## Mobile subscription apps: the base rates

From [RevenueCat State of Subscription Apps 2026](https://www.revenuecat.com/state-of-subscription-apps-2026/) (2025 data):
- 17.3% of new apps reach $1K monthly revenue within two years; 4.6% reach $10K. Median time: 58 days to $1K, 109 days to $10K (for those that get there).
- Median monthly revenue one year after launch: about $72.
- Median download-to-paid within 35 days: 2.0%. Hard paywall 10.7% vs freemium 2.1%.
- AI apps: 41% more revenue per payer, 30% faster churn.
- Photo & Video has the highest category median one year in ($124).

Store flood and crackdown:
- New App Store apps grew 30% in 2025 to nearly 600,000; Apple reviews 200,000+ submissions a week ([9to5Mac, Apr 2026](https://9to5mac.com/2026/04/08/app-store-sees-84-surge-in-new-apps-as-ai-coding-tools-take-off/)).
- Apple tightened guideline 4.3(b) in June 2026: no apps "indistinguishable from what's already widely available"; repeat low-effort submissions can mean removal from the developer program ([MacRumors](https://macrumors.com/2026/06/09/app-store-guidelines-low-quality-apps/)).
- Google Play: new personal developer accounts need a closed test with 12 testers for 14 consecutive days before production ([Play Console Help](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)). Organisation accounts: not confirmed.

## Indie examples of the organic TikTok / UGC model (all self-reported)

| App | What | Reported revenue | Channel | Source and reliability |
| --- | --- | --- | --- | --- |
| Unnamed interior-design app (@SebasEstra) | AI home aesthetics | $2.8K → $8K MRR in about a month (Aug 2026) | Organic TikTok carousels and short videos, ~30K followers, no paid ads | [toptrending.now](https://toptrending.now/revenue-cases/originals/sebasestra-interior-design-app-crossed-8-000-mrr); author-reported, RevenueCat screenshots cited |
| ChartDetector AI (Timo Köhler, solo) | Photo a chart, get AI analysis (OpenAI wrapper) | $43K revenue on $20K ad spend in Apr 2026, ~$11K net | UGC at ~$15/video, tested organically, winners pushed with TikTok ads | [onbo-hub, Sep 2026](https://onbo-hub.com/newsletter/this-23-year-old-spends-5-hours-a-week-on-his-app-it-just-cleared-56000-in-a-month); self-reported P&L image |
| Stronger | AI workout tracker | "$100K MRR", ~80K downloads/month | Faceless TikTok slideshows, one format near 300M views | [Social Growth Engineers, Nov 2025](https://www.socialgrowthengineers.com/100k-mrr-with-faceless-slideshows); claimed, unverified |
| POV Camera | Disposable-camera app for events | "$100K+ MRR", 200K downloads/month | 4 faceless TikTok accounts + 1 Instagram | [Social Growth Engineers, Dec 2024](https://www.socialgrowthengineers.com/pov-camera-app-faceless-tiktok-strategy-to-100k-mrr-200k-dl); claimed, unverified |

Survivorship bias is heavy: these are the visible winners against a base rate where the median app makes about $72 a month after a year.

UGC costs: offshore creators $40-150 per video, entry-level from $75, typical $100-400 ([Hirevire](https://hirevire.com/blog/cost-to-hire-tiktok-creators)); the ChartDetector case reports about $15 per video via direct sourcing.

## Risks specific to us

- **Reaching US/Tier-1 feeds from Jordan.** Industry sellers say TikTok's first test audience follows the account's apparent location (SIM, device region, IP, early engagers) ([TokPortal](https://www.tokportal.com/post/why-your-tiktok-videos-dont-reach-the-us-audience-and-how-to-fix-it), a vendor; not TikTok documentation). Options: target MENA/Arabic-speaking users first (where Jordan is an advantage), or use creators who live in the target market (UGC). VPN and fake-location setups are out (policy risk, and they don't work reliably).
- **AI content rules on TikTok.** TikTok labels AI-generated content and in July 2026 began testing account-level detection of AI spam, focused on politics, finance and medical topics ([SEJ](https://searchenginejournal.com/tiktok-targets-ai-generated-spam-accounts-in-high-risk-topics/582256)). Faceless slideshow networks are a volume game that sits close to this line; our version must be real product footage and genuine content.
- **Store review.** Apple 4.3(b) rejects clones; an app needs a real, differentiated job.

## What this means (GM judgment, for discussion)

- Mobile apps are payable from Jordan and are where the indie upside is, but the base rate is harsh: most apps earn almost nothing, and winners come from a strong single-purpose job plus a repeatable content format.
- Our edge would be: (1) Claude builds apps fast, so we can test many app ideas with content BEFORE building (landing page or TestFlight + TikTok format test), and (2) Arabic/MENA, where Jordan location helps on TikTok and competition from US indie studios is thinner.
- Cost to start: Apple $99/yr, Google $25 once (Google Play needs 12 testers × 14 days for a personal account). UGC creators optional ($15-150 per video).
