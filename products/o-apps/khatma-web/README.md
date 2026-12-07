# ختمتنا معًا: group khatma, web prototype

Demand-test prototype for O Apps candidate 2 (`ventures/o-apps/plan.md`, bar in `ventures/o-apps/quality/khatma-app.md`).
Open `app/index.html`. Create a khatma, share the link on WhatsApp, members claim a juz', mark it done, and a completion card is generated when all 30 are done. An honest "notify me" option for organiser Premium measures willingness to pay.
Storage: `app/store.js` LocalStore (this browser only). Before the public test it is swapped for a Supabase store in a separate products project (never the company database), with atomic claims.
No Quran text is bundled; reading opens Quran.com at the juz'.
