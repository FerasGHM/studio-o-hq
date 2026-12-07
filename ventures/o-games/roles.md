# O Games: roles

Per the charter, a venture is a workstream, not an agent org. Each role below is an instruction set that an agent session runs, not a standing employee. One person (the GM) decides; everyone else produces evidence or work for review.

| Role | Who runs it | Owns | Writes to | Does not |
| --- | --- | --- | --- | --- |
| **Studio lead** | GM (the O Games thread) | Which games we make, scope, dates, kill/scale calls, the weekly studio read | `ventures/o-games/plan.md`, `decisions`, tasks | Ship anything the Auditor has not passed |
| **Market researcher** | Read-only research worker, run on demand (`skills/market-research`) | Portal scans, benchmark picks, genre and trend evidence | `ventures/o-games/research/` | Decide or recommend a final pick (that is the lead's) |
| **Game builder** | One builder session per game, own folder (later own repo) | Code, art, audio, levels, SDK integration, tests, build | `ventures/o-games/games/<game>/` | Change the plan or the quality bar |
| **Playtester** | Clean-context session per build, no knowledge of how it was made | Plays the build in a real browser, logs bugs, timing to first fun, confusion points | `ventures/o-games/experiments/<game>/playtests/` | Fix anything |
| **Auditor** | Studio O's independent Auditor (`skills/auditor-review`) | Concept pick (blind vs benchmarks), release gate SHIP/REWORK/KILL | `audits/` | Take instructions from the GM |
| **Growth** | Lead, once a game is live | Store page (thumbnail, title, description), A/B thumbnails for CTR, later TikTok clips of real gameplay | `ventures/o-games/games/<game>/store/` | Show anything that is not in the game |
| **Board (Feras)** | Feras | CrazyGames developer account and payouts (in his name), plays the first game before release | - | - |

## Hand-offs for each game

1. Researcher: benchmarks and genre evidence. Lead writes the quality bar (`quality/game.md`).
2. Builder: three 1-hour prototypes. Auditor picks blind against benchmarks. Lead records the pick.
3. Builder: feature list (`games/<game>/features.json`), builds to the bar, keeps progress notes, end-to-end tests.
4. Playtester: clean play sessions each milestone; builder fixes.
5. Auditor: release gate. Feras plays it (first game of this type). Lead submits.
6. Lead: reads Basic Launch metrics against the gate in `plan.md`; kill, retry or scale. Lessons go to `playbooks/games/`.

## Cadence

- Daily: builder progress notes; the lead's line in the 9 AM board report (Doha time; Feras reads it in Jordan, same clock).
- Each milestone: a playtest.
- After launch: weekly metrics read until the gate decision.
