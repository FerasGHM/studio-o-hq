# O Apps: brief

Type: Studio. Mobile subscription apps, iOS and Android. Approved by Feras on 2026-12-07.
Owner: GM. Reviewed at 90 days (about 7 March 2027) against the studio marker below.

## Why this venture
- Payable from Jordan: Google Play merchant accounts are open to Jordan; Apple very likely (confirm in App Store Connect banking). See `research/2026-12-07-jordan-rails-and-mobile-apps.md`.
- Base rate is harsh (RevenueCat SOSA 2026: median ~$72/month one year in; 17.3% reach $1K/month within two years). Winners pair one sharp job with a repeatable content format.
- Our edges: (1) agents build fast, so we can test demand with real product and content BEFORE a store build; (2) Arabic/MENA, where a Jordan location helps on TikTok and Saudi solo developers already earn (see `research/2026-12-07-o-apps-idea-scan.md`).

## Team (roles are instruction sets, not standing agents)
| Role | Who runs it | Instructions | Writes to |
| --- | --- | --- | --- |
| Lead | GM (single writer of plans, decisions, tasks) | `roles/lead.md` | `ventures/o-apps/`, board report |
| Researcher | Short-lived read-only workers | `roles/researcher.md` + `skills/market-research` | `research/` |
| Builder | One builder agent per app, own repo | `roles/builder.md` | the app's repo only |
| Content and growth | GM-run skill; creators later via a tool case | `roles/content-growth.md` | `experiments/`, content queue |
| Auditor gate | Independent Auditor, clean context | `skills/auditor-review`, `skills/quality-bar` | `audits/` |

## Studio marker for the 90-day review
At least one app live in a store with paying subscribers and a content format that brings installs at $0. If nothing has reached a store with a passed demand test by then, the studio shrinks or closes as the charter says.

## Stack (default, changed only on evidence)
Expo (React Native) + TypeScript, RevenueCat for subscriptions, Supabase for backend where needed, Claude API for AI features (costs per user tracked), EAS builds. Arabic-first, RTL done properly, English second.

## Constraints
- Apple guideline 4.3(b): no clones. Each app needs a real, differentiated job.
- Google Play personal accounts: 12 testers for 14 consecutive days per new app before production.
- iOS Screen Time (FamilyControls) distribution entitlement: weeks of waiting reported in 2026; avoid it for first apps.
- Content is real product and truthful; no VPN or fake-location tactics, no AI spam formats.
