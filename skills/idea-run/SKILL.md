# Skill: daily idea run (O Games + O Apps)

Asked for by Feras on 8 Dec 2026: every day, 50 new game ideas and 20 new app ideas. Filter them with a reason for every cut, build something previewable for the survivors, and share the full list. The goal is to submit a new web game every few days, but only when a concept is genuinely catchy.

## Inputs to read first
- `ideas/*/ideas.json` from all earlier runs. Never repeat an idea already listed. A "re-score tomorrow" or backlog idea may come back only with a new angle, and the run must say so. Check themes as well as names: before scoring, search every earlier name and pitch for each idea's key nouns (e.g. tetherball, laundry, caravan), and swap any idea whose core verb and theme were already scored. On 16 Dec, 10 of the first 70 drafts repeated earlier concepts under new names.
- `ventures/o-games/quality/game.md`, `ventures/o-games/research/` (latest portal scan), `audits/2026-12-07-o-games-concept-pick.md`.
- `ventures/o-apps/plan.md`, `playbooks/apps/README.md`, `playbooks/games/README.md`, `playbooks/business-plan-template.md`.
- The day's `research/<date>-scan.md` if it exists.

## Steps
1. **Trend check (15 min):** web searches for what's rising on CrazyGames/Poki and in app grossing charts. crazygames.com and poki.com are blocked from cloud Bash, so use WebFetch or WebSearch.
2. **Generate:** 50 original game concepts, each one sentence. **Apps are paused** while Feras's games-only focus holds (GM, 26 Dec): no app ideas, filter or app previews until the GM lifts it. Seed every idea verb-first: start from a core verb or rule not yet in ideas/, then pick an unused theme (GM filter review, 2 Jan: board/decisions/2027-01-02-idea-filter-review.md). Before scoring, check each draft against every past name and core mechanic (the key-noun check plus a read of the matching pitches). Drop a repeat and replace it; never score it. The full list's trend note states how many repeats were replaced (on 2 Jan it was about 35 of 73 drafts). The GM reviews again on 9 Jan. No clones: name, mechanic and look must pass "is this a clone?" against the benchmarks.
3. **Score games** 1-5 on Hook, Originality, Depth, Clip, Build feasibility and Trend. Pass = total >= 22, Originality >= 3 and Build >= 3. **New-mechanic pass (GM, board/decisions/2026-12-31-idea-filter.md):** a 21 with Originality >= 4 (and Build >= 3) also passes to a preview if it passes the taste test below. Trend keeps full weight. Every cut gets a one-line reason.
   - **Taste test on every pass (GM filter review, board/decisions/2026-12-26-gm-planning.md):** add a line saying whether Feras would pick it over a game he already likes. He likes two so far:
     - *Echo Pip* (sonar bat web game): a cute creature, an atmospheric world, one-touch control, acting on what you can't see.
     - *The four-element Roblox fighter* (his own idea): epic, godly combat spectacle; a power fantasy; a choice of skills and ultimates (1 ultimate and 3 skills); elemental powers.
     A pass that fails the test is listed as "craft pass, taste doubt" and stays off the build shortlist. Add a reference only when Feras says he likes a game. The 22/30 bar is unchanged.
   - Score with the games playbook in mind. Depth means a 10+ minute session, which is CrazyGames' playtime benchmark. Clip includes how the cover thumbnail would do, since click-through is now scored. Build includes whether the game works in portrait 390x844.
4. **Filter apps** on four tests, all of which must hold:
   - paying demand proven with a source;
   - we can build it to the bar;
   - the money reaches us (Gumroad/Paddle on the web; the store path isn't open yet);
   - a marketing route we can run;
   - **not app-store spam** (Apple 4.3(b), Jun 2026): not in a saturated category Apple names (dating, flashlight, sound effects, wallpaper, simple timers, fortune telling, drinking games, fart/burp) and not indistinguishable from a widely available app, unless the case states a meaningfully different experience. Never plan near-duplicate apps for bulk submission to one developer account: Apple says repeated submissions can get the account removed. Source: research/2026-12-09-scan.md.
5. **Previews:** a playable 1-hour prototype for each game survivor (canvas, mouse/touch/keys, sound, 2-3 levels). For each app survivor, a clickable core-screen preview. Test each headless with Playwright:
   - no page errors;
   - screenshots at 390x844 and in landscape;
   - a bot proves every level can be won;
   - idle, hold-all-the-time and button-mashing runs show there's no dominant strategy;
   - the on-screen hint, played literally, works.

   Run physics on a fixed 1/60 s step so play matches the bot.
6. **App business case** for each app survivor, per the template. A clean-context Auditor subagent checks the sources and facts before it goes to Feras. Apply the fixes.
7. **Publish** `ideas/<date>/` (ideas.json, index.html, previews/) as one artifact ("Idea run <d Mon>"). Commit to the repo on a branch and open a PR.
8. **Brief Feras in chat**, short, games only: the survivors with one line each on why, the board link, and the GM's pick of which (if any) is catchy enough to build. Lead with the outcome. No docs.

## Bar for "build it"
A survivor is promoted to a real build only when the GM judges it truly catchy: the preview is fun in the first 10 seconds, and the thumbnail and clip would stop a scroll. It also must not overlap a game in build or in test. Promotion follows the O Games plan (quality bar, Auditor gate). Nothing gets promoted just to fill the cadence. Build slots are capped at 2 (GM planning, 11 Dec 2026). Survivors join a ranked queue, and the top scorer is promoted when a slot frees. A promoted game's design file must cite the games playbook lessons it applies, which the Auditor checks at gate 1.
