# O Apps: first idea scan (Arabic/MENA focus)

Date: 2026-12-07. Author: GM. Status: first pass, not yet Auditor-checked. Chart data via AppBrain snapshots (retrieved 18 Nov to 1 Dec 2026), App Store top grossing, Saudi Arabia.

## Answer
Saudi App Store top-grossing charts show several Arabic apps by individual or tiny developers earning alongside global brands. The clearest cluster is Saudi university-entrance exam prep (Qudurat / Tahsili): four such apps sit in the SA top-40 grossing Education chart. Islamic daily-practice apps (Quran, athkar, prayer) also earn, including solo developers, but the space is crowded. AI-native Arabic versions of proven jobs look like our best opening.

## Evidence
SA top grossing, Education ([AppBrain](https://www.appbrain.com/stats/appstore-rankings/top_grossing/education/sa)):
- #9 الموجه (individual developer), #17 مجتهد (individual), #26 المعلم الذكي (individual), #32 دال للقدرات (individual): Qudurat/Tahsili prep or tutoring.
- #21 ميزان النبط (individual): Nabati poetry meter tool, a niche Arabic utility that grosses.
- #2 Learna (English speaking for Arabic speakers, small studio), #13 YayTalk, #22 Loora: English speaking practice sells in KSA.
SA top grossing, Reference ([AppBrain](https://www.appbrain.com/stats/appstore-rankings/top_grossing/reference/sa)):
- #1 Athkar أذكار, #3 Ayah Quran (individual), #9 Niyat (individual), #6 Qaf Islamic AI, #13 BAYIN بيّن (individual), #26 كتلة (individual).
SA top grossing, Productivity ([AppBrain](https://www.appbrain.com/stats/appstore-rankings/top_grossing/productivity/sa)): #23 Hilal Calendar تقويم هلال (individual). Rest is ChatGPT/Claude/Gemini, VPNs, Microsoft.
SA top grossing, Lifestyle ([AppBrain](https://www.appbrain.com/stats/appstore-rankings/top_grossing/lifestyle/sa)): Muslim marriage and Arabic chat apps; #19 Sukoon: Quran & Salah Lock (app blocker).
Market growth: GCC in-app revenue +41% from Q1 2024 to Q1 2026, Saudi +43%, UAE +46%, vs 21% global ([Sensor Tower x Bidease 2026](https://sensortower.com/blog/sensor-tower-bidease-2026-middle-east-app-growth-report)).
Qiyas-style prep: قياس القدرات (individual dev) has 1M+ downloads, 4.3 stars from 6.2K ratings, ad-supported ([MWM](https://mwm.ai/apps/qys-lqdrt/953441582)). Reviews average 3.5: room for a better product.
Ramadan 2027 expected to start about 8 February 2027 ([The National](https://www.thenationalnews.com/news/uae/2026/10/06/ramadan-2027-uae-dates-eid-al-fitr-holiday/)).
iOS Screen Time entitlement (needed for app blockers like Sukoon): many 2026 forum reports of 2+ weeks with no response ([Apple forums](https://developer.apple.com/forums/thread/806301)).
Google Play 12-tester rule applies per app for personal accounts created after 13 Nov 2023; organisation accounts exempt (secondary source, [dev.to](https://dev.to/tizoc_araujo_3cd9fb67191f/google-play-personal-account-vs-organization-account-does-the-12-tester-rule-apply-to-you-242n); official page [Play Console Help](https://support.google.com/googleplay/android-developer/answer/14151465)).

## Candidates (GM judgment)
| # | Idea | Paying demand | Our edge | Main risk |
| --- | --- | --- | --- | --- |
| 1 | Qudurat/Tahsili AI coach: adaptive daily practice, instant Arabic explanations of every wrong answer, score prediction | Strong: 4 solo apps in SA top-40 Education grossing | AI explanations and adaptivity; incumbents are static banks with ads | Question accuracy and Saudi-specific style; needs a Saudi student tester; question banks must be original |
| 2 | Ramadan group khatma: friends/family split and finish the Quran together, streaks and shareable progress cards | Islamic practice apps gross; Ramadan installs spike | Social and shareable (content-native); hard date gives focus | Crowded category; must launch by ~25 Jan; Islamic content accuracy needs care |
| 3 | English speaking coach for Arabic speakers (voice AI) | Strong: Learna #2, YayTalk, Loora | Gulf-dialect explanations, Arabic-first UX | Heavy competition, voice AI cost per user |
| Backlog | Arabic poetry meter (Fusha/Nabati) AI; Arabic app blocker (needs iOS entitlement) | Niche proof (ميزان النبط, Sukoon) | Language depth | Small market / entitlement wait |

## Open questions
- Revenue estimates per candidate competitor (paid tools like Appfigures/Sensor Tower would give these; not yet requested).
- Number of Qudurat test takers per year (official Etec figure not yet found).
- Group-khatma competitor check (Khatmah-style apps) and their ratings.

## Addendum (same day): group khatma competitors
- Khitmah الختمة الجماعية (Picasso Interactive): free, no Quran text, reserve juz'/hizb and mark done; last update April 2020; no ratings shown ([App Store](https://apps.apple.com/app/id1509779816)).
- Khitmitna ختمتنا (individual): free, groups, chat, prayer times; under 1K downloads, 4.4 from 13 ratings ([MWM](https://mwm.ai/apps/khitmitna/1541461263)).
- Hateam (Wisdomland): free, group khatm circles, auto page assignment, Ramadan planning; optional "support" purchases $4.99-$99.99; 5.0 from 4 ratings ([App Store](https://apps.apple.com/us/app/hateam/id6756115835)).
- Large mushaf apps (e.g. ختمة Khatmah, [App Store](https://apps.apple.com/sa/app/id543090051)) cover individual khatma.
- Quran text: Tanzil says its resources are for non-commercial purposes ([Tanzil FAQ](https://www.tanzil.net/docs/faq)). A khatma tracker can work without bundling the text (assign juz'/pages, open the user's own mushaf app), which avoids the licence question.

GM judgment: the job is real and the existing apps are weak, but none shows that people pay; all are free or donation-based. Candidate 2 is a reach and brand test with an unproven revenue model, so its gate must include a willingness-to-pay signal. Candidate 1 stays the lead bet.
