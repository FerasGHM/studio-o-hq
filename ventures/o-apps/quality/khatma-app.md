# Quality bar: Ramadan group khatma (draft 1, 2026-12-07)

## Benchmarks
1. Hateam (Wisdomland): group khatm circles, invite link, automatic page assignment, Ramadan planning, AR/EN/TR; donation tiers ([App Store](https://apps.apple.com/us/app/hateam/id6756115835))
2. Khitmitna ختمتنا: groups, part distribution, member progress, chat, prayer times ([MWM](https://mwm.ai/apps/khitmitna/1541461263))
3. Khitmah الختمة الجماعية: reserve juz'/hizb, mark done; no text; unmaintained since 2020 ([App Store](https://apps.apple.com/app/id1509779816))
4. ختمة Khatmah (large mushaf app, individual khatma plans) ([App Store](https://apps.apple.com/sa/app/id543090051))
5. The WhatsApp-group status quo: an admin posts a numbered list of 30 ajza' and members reply with their name. This is what we must beat on speed.

## What good means here
- Join to claimed juz' in under 15 seconds from a WhatsApp link, no account or download required for members (web link first).
- Creating a khatma takes under 30 seconds: name, intention (optional, e.g. for a deceased relative), deadline (e.g. end of Ramadan), unit (juz', hizb or page ranges).
- Live board of 30 ajza': free / claimed / done, names visible, no double-claiming (server-side lock).
- Gentle reminders before the deadline; the organiser can release stale claims.
- A completion card worth sharing (beautiful Arabic typography, dua of khatm text sourced and checked), the product's main growth loop.
- Respectful design: no ads, no gamification that trivialises worship (no leaderboards of who read most), correct Arabic terms.
- No Quran text bundled: "read" opens the user's own mushaf app or Quran.com at that juz'. Avoids licence and text-accuracy risk.

## Minimum a user accepts
Faster and clearer than the WhatsApp list, and works for a 70-year-old relative who taps the link.

## Paid tier hypothesis (to test, not assume)
Free for the group. Premium for organisers: multiple concurrent khatmas, family branding on cards, memorial khatma pages, recurring monthly khatma. Test with an honest "notify me when Premium launches" option (gate in plan.md).

## How we reach it
Web app (mobile-first, RTL) with a small backend for shared state: a separate Supabase project for products, never the company database. Hosting needed (see Feras's actions in plan.md). Native app only if the gate passes.
