# Studio O daily pipeline

All runs are scheduled tasks bound to the GM session. Times are Amman/Doha (UTC+3).

| Time | Run | Produces |
|---|---|---|
| 06:07 daily | Research scan | research/<date>-scan.md, idea + threat tasks |
| 07:13 daily | GM planning | decisions, today's tasks for builder/growth/auditor |
| 09:00 daily | Report to Feras | yesterday, in production + numbers, today's plan, anything needed from him |
| 10:11 daily | Build run 1 | product work, tasks -> ready_to_ship / blocked |
| 13:09 daily | Growth run | content for live products, posts only after Auditor SHIP |
| 15:17 daily | Build run 2 | as build run 1 |
| 20:07 daily | Auditor | audits/<date>.md, SHIP / REWORK / KILL gate, claim + cost checks |
| 23:11 daily | Metrics collector | metrics + ledger rows from real sources |
| Mon 05:23 | Deep market scan | research/<date>-weekly-scan.md, ranked shortlist |
| Thu 16:13 | Big decisions | start/kill/scale/replicate decisions with dissent |
| Fri 17:07 | Playbook distillation | playbooks/ and skills/ updated from lessons |
| Sun 10:03 | Weekly summary | board/reports/<date>-weekly.md + short post |

## Daily ideation (since 2026-12-08)
A dedicated thread produces 50 game ideas and 20 app ideas a day, each with something previewable, filtered with reasons, and sends Feras the full list. The 07:13 planning run reads its shortlist and turns the winners into build tasks. Focus is games and apps; Durba is parked.

## Scan briefs
Before a research run, read research/briefs/ for any brief addressed to that run (e.g. monday-deep-scan.md) and answer it in the run's output; then mark the brief done.

## Pipeline rules (every run)
1. Pull FerasGHM/studio-o-hq. Read charter.md and the relevant skill.
2. Read control.kill_switch in Supabase (project agfgiypyauefdpynvuab, via connector). If true, stop.
3. Insert an agent_runs row; close it with outcome and cost at the end.
4. If there is nothing to do, stop at once (no busywork). Log it as outcome 'ok' with a summary starting "No-op:" (allowed outcomes: ok, failed, stopped_by_cap, stopped_by_kill_switch).
5. Respect the time cap in the run prompt.
6. GM is the only writer of decisions, plans and tasks. Builders write product code and task status. Auditor writes audits and gate verdicts.
7. Nothing is published, posted or sent outside without an Auditor SHIP.
8. No secrets in the repo or chat. No agent holds payment credentials.
9. Feras is asked only for money and identity items, via board/action-list.md, surfaced in the 09:00 report. Emergencies (legal, security, suspended account) are posted immediately.
10. Commit and push all outputs. Don't post to the thread unless the run is a report or an emergency.
11. Events (ready_to_ship, blocked) are handled at the next scheduled run.
12. No product idea goes to Feras without a complete business plan (playbooks/business-plan-template.md), Auditor-checked. Global market by default.
13. Build experience: every product starts from the relevant playbooks; every launch, win and failure adds concrete lessons (numbers, what worked, mistakes). Friday run checks this for every product.
