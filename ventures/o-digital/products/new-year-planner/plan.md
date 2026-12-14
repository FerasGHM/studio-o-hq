# Business plan: "Fresh Start" planner and habit-tracker pack (O Digital product 2)

Written 14 Dec 2026 to `playbooks/business-plan-template.md`. Market data was checked on 14 Dec unless a source says otherwise. Our estimates are labelled.

## 1. Idea
A printable PDF planner for the new year: goals, a dated 2027 calendar, budget and savings trackers, and a habit tracker built around the finding that a new habit takes about 66 days to become automatic. It comes in US Letter (Sunday-start weeks) and A4 (Monday-start). It is sold on Gumroad next to the Ramadan pack.

## 2. Why it's good, and why it might not be
**Evidence of demand**
- **Etsy planner demand.**
  - A search for "2027 planner printable" returns 5,000+ listings.
  - Top listings show 6k and 1.4k ratings for digital (iPad) planner bundles at $20-$25, and 1.5k and 1.3k ratings for printables at $1.40 (a calendar) and $7.49 (a 120-page planner) ([Etsy](https://www.etsy.com/market/2027_planner_printable), page cached 20 Oct 2026).
  - "Habit tracker printable" also returns 5,000+ listings ([Etsy](https://www.etsy.com/market/habit_tracker_printable)).
- **Savings trackers sell.** A $2 "100 envelope" savings tracker printable has 87 reviews (4.8 stars), from a shop with 37.5k sales ([Etsy listing](https://www.etsy.com/listing/1467849904)).
- **January lift.** "Planner" ranked about #30-32 in eRank's January 2026 roundup of high click-through Etsy searches ([eRank](https://help.erank.com/blog/top-keywords-on-etsy-january-2026/)). We have no search-volume figure.
- **Correction to the 14 Dec deep scan.** The Jungle Scout figures it quotes come from a different period and product than the scan says:
  - Budget-planner searches were up 163% and planner sales up 53%. Both cover Nov 2023 to Jan 2024, for **physical** products on Amazon, in an article published 24 Jan 2024 ([Jungle Scout](https://www.junglescout.com/blog/amazon-market-watch-new-years-resolution-product-trends/)).
  - So these figures show that January demand exists. They are not 2026 data, and not data for printables.

**Why it might not work.** This is the most crowded printable category there is.
- Etsy has 5,000+ listings for each search, at $1.40 to $25.
- Gumroad Discover's "habit tracker" search has 36 results, including printable planners such as a "2027 Daily Planner" and several life planners. These are direct competitors ([Gumroad Discover](https://gumroad.com/discover?query=habit%20tracker)).
- Etsy is closed to Jordan: Etsy Payments doesn't support Jordanian sellers (checked 7 Dec, `ventures/o-digital/README.md`; [Etsy](https://help.etsy.com/hc/articles/115015710408)). So we cannot reach the marketplace where printable planner buyers actually search. Every buyer has to come from our own marketing.
- **This is the plan's main risk.** The deep scan scored distribution 2 of 5, and we agree.

**Why build it anyway**
- **Cheap to make.** The page engine, fonts, layout checks and the Auditor process from the Ramadan pack are reused. We estimate up to 4 build days (15-18 Dec) and $0.
- **It gives the store two products,** so the Ramadan launch traffic has something else to buy.
- **It doesn't expire after January.** Everything except the 2027 calendar is undated, so it keeps selling all year. Budget pages and habit trackers should sell outside January too (our assumption; not measured).

## 3. Target market
- **Who pays (our assumption from the Etsy listings' styling and wording, not measured):** adults, mostly women aged 20-45, making New Year plans, budgets and habit changes. Most are English-speaking: US, UK, Canada and Australia first. We have no Middle East focus for this product.
- **How big:** we have no reliable count of buyers of printable planners. The evidence above shows the category is large. Our share depends entirely on traffic we bring ourselves, so we size this product by our marketing capacity, not by the market (section 4).

## 4. How it makes money
- **Model:** one-off PDF sale on Gumroad.
- **Price:** $6, with $4 until 10 Jan. Etsy prices run from $1.40 to $25; well-reviewed full planners sit at $7.49-$12.97, iPad bundles at $20-$25.
- **Why $6 when $2 trackers exist:** it is one complete, matching system rather than single sheets: calendar, goals, money and habits in one file. It comes in two sizes, each with the right week start and spelling for its market, and every date is checked by software. This is a craft difference, not a unique feature. The Auditor's blind comparison tests whether buyers would see it.
- **Net per sale:** $6 − 10% − $0.50 − card fees of about 2.9% + $0.30 = **$4.43**. At $4 the net is **$2.68**. A Discover sale costs 30%: $4.20 net.
- **Bundle:** Ramadan pack + planner for $10, net about $7.91. It is aimed at Ramadan pack buyers (our assumption that some want both).

**Revenue estimates (assumptions, not forecasts).** The basis is Pinterest outbound clicks. We assume 2% of clicks buy (our estimate; not sourced). Net uses an average of about $3.60 a sale for 3 months (half at $4, half at $6) and about $4.25 for 12 months (mostly at $6). 12-month clicks are roughly 2.7× the 3-month figure (our assumption: lower but steady demand after January).

| Scenario | Basis | Sales by 3 months (mid-Mar) | Net | Sales by 12 months | Net |
| --- | --- | --- | --- | --- | --- |
| Low | about 250 clicks | 5 | about $20 | 15 | about $60 |
| Base | about 1,500 clicks over 3 months | 30 | about $110 | 80 | about $330 |
| High | one pin takes off, about 7,500 clicks | 150 | about $600 | 400 | about $1,700 |

All three are small. The product is worth building because it costs about 2 days and $0, and it fills the store. It is not a big bet.

## 5. Plan
**Version 1 scope:** about 40 pages, each size in colour and in ink-saver.
- **Cover and setup:** cover; how to use it; "why 66 days".
- **Calendars:** 2027 year at a glance; 12 dated monthly calendars. Generated in code: Sunday-start on Letter, Monday-start on A4.
- **Goals:**
  - Year goals and word of the year.
  - A goal broken into steps (×2).
  - Quarterly review.
- **Habits:**
  - Monthly habit tracker (31 days × 10 habits).
  - 66-day habit builder.
  - Year in pixels (mood).
- **Money:**
  - Monthly budget.
  - Bills tracker.
  - 100-envelope savings tracker.
  - 52-week savings tracker.
  - No-spend month.
- **Planning pages (undated):** weekly planner, daily page.
- **Personal trackers:** reading log, water and sleep tracker.
- **Year review.**

**Steps**
| When | Step |
| --- | --- |
| 15-18 Dec | Build. Software checks: calendar dates match Python's `calendar` module, and nothing spills off a page |
| 19 Dec | Auditor gate: blind comparison against the top 3 Etsy planners |
| 20-21 Dec | Listing, 10 pins, Reel clips |
| 22 Dec | Ready to list. Goes live the day the Gumroad account exists. If there is no account by 22 Dec, it goes live with the Ramadan launch |

**Gates**
- **31 Jan (about two-fifths of the base case's 3 months):**
  - 12 or more paid sales: keep promoting, and plan a 2028 refresh in October.
  - 5-11 sales: keep it listed. Pinterest stays on the shared Ramadan schedule only, so it needs no separate effort, and the decision moves to the 31 Mar gate.
  - Under 5 sales: stop all promotion, leave it listed, and record the lesson.
- **31 Mar:** 30 or more sales (the base case) means it stays a standing product. Under 15 means it is never refreshed.
- **If live after 10 Jan:** the January window is mostly gone. The 31 Jan gate moves to 31 Mar.

## 6. Marketing (first 30 days)
- **Pinterest is the main channel:** 3 pins a day showing real pages, linking to the listing.
  - **Hooks:**
    - "One study found a new habit took 66 days on average, not 21. Here's a tracker built for that."
    - "100-envelope challenge tracker".
    - "2027 at a glance, Sunday or Monday start".
- **Short video:** a daily Reel or TikTok flip-through of real pages.
- **Free sample:** the 66-day habit tracker alone. It brings people onto the email list and leads to the full pack.
- **Cross-sell:** the Ramadan pack's emails and listing link to the planner and the bundle.
- **Honest claims only.** The 66-day figure is an average from a single UCL study ([UCL, 2009](https://www.ucl.ac.uk/news/2009/aug/how-long-does-it-take-form-habit)), and the page says so. We make no promise of results.

## 7. Cost (launch plus 3 months)
| Item | Cost |
| --- | --- |
| Build, fonts (OFL), Auditor | $0 |
| Gumroad | $0 fixed; 10% + $0.50 per sale |
| Pinterest, TikTok | $0 (organic; accounts are on the action list) |
| **Total** | **$0** |

## 8. Risks
| Risk | How we'd know early | Response |
| --- | --- | --- |
| No traffic without Etsy | Under 200 pin clicks by 10 Jan | Move effort to the Ramadan launch; leave this listed |
| Launch slips past January (no Gumroad) | Account still missing on 22 Dec | Fold into the Ramadan launch; the undated pages still sell |
| Looks like the cheap AI planners | Auditor's blind comparison | No release below the bar |
| Calendar error (wrong weekday) | Software date check | Build fails on any mismatch |

## 9. Lessons used
- **Commerce playbook:**
  - Every instruction must work as printed: the ink-saver pages cannot point to colour.
  - Use the target market's spelling: US "color"/"favorite" on the Letter file, UK spelling on A4.
  - Grep each output for wrong-format words.
- **Ramadan pack:**
  - The ink-saver and size variants come from one source.
  - `check.js` overflow check.
  - The free sample is built from real pages.
- **Distribution (no lesson recorded yet):** we lead with Pinterest because planners are a visual, search-driven category there. This is our inference, not yet a verified lesson.
