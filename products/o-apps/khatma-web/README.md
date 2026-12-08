# ختمتنا معًا: group khatma, web prototype

Demand-test prototype for O Apps candidate 2 (`ventures/o-apps/plan.md`, bar in `ventures/o-apps/quality/khatma-app.md`).
Open `app/index.html`. Create a khatma, share the link on WhatsApp, members claim a juz', mark it done, and a completion card is generated when all 30 are done. An honest "notify me" option for organiser Premium measures willingness to pay.
Storage: `app/store.js` LocalStore (this browser only). Before the public test it is swapped for a Supabase store in a separate products project (never the company database), with atomic claims.
No Quran text is bundled; reading opens Quran.com at the juz'.

## Shared backend (built, not yet deployed)
- `db/001_khatma.sql`: tables closed to API roles; all access through SECURITY DEFINER functions; atomic claims; member ids are browser secrets never shown to others. Tested on local Postgres 16: second claim on a held juz' fails, others can't mark your juz' done, the owner can release, direct table reads are denied.
- `app/store.js` SupabaseStore: used when `app/config.js` (see `config.example.js`) holds the products project's URL and publishable key. Tested end to end with two separate browsers against the real SQL (Playwright routes the RPC calls to local Postgres).
- Deploy needs a separate Supabase products project (blocked: creating it needs Feras's go-ahead). Before a public test, add a rate limit on `khatma_create`.
