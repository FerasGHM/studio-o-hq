# Complete game plan (26 Dec 2026)

Status: proposal for Feras. Revised 26 Dec after his first reply: sets switch mid-fight, story ships at launch, animation is done in-house. Nothing here is built yet unless README.md says so. Builders: read README.md first, then this. Where this file and README disagree, this file is the target.

## 1. The game in one paragraph
A fighting game with four elements where the arena reacts (fire burns grass, water douses, earth walls, air spreads). You fight with **sets**: each is 3 skills and 1 ultimate, taken from any elements you own, and you switch between your sets mid-fight. Your strikes take the element of the last skill you used. Unlocks add choice, never power, so a first-day player and a veteran fight on equal terms. You join in a temple lobby, play a story or battle other players, earn Essence, and spend it on what you want next.

## 2. Rules that never bend
1. **Unlocks add options, not strength.** No stat upgrades, no cooldown purchases, no skill levels that raise damage. Basic skills must be tournament-viable.
2. **Robux never buys an advantage in a fight.**
3. **Mild maturity.** No blood, no gore, no fear content, no paid random items, no free-text input. A KO is a knock-out: the fighter dissolves into light and respawns.
4. **Phone first.** 30 fps minimum on a mid phone in the heaviest moment, 60 target. Every screen works with thumbs.
5. **Rules stay pure.** `src/shared` has no Roblox APIs and is tested headlessly. All numbers live in data tables.
6. Original world. Nothing from Avatar: The Last Airbender or One Punch Man (names, looks, moves).

## 3. Fight system
- **Buttons:** strike, guard, dash, jump, skill 1-3, ultimate, and the set tabs (the old element tabs).
- **Set:** 3 skills + 1 ultimate from any owned elements, plus a lead element (must match one of its skills). Up to 4 sets, switched mid-fight exactly like elements were (Feras, 26 Dec). Switching after a landed hit cancels its recovery and costs energy; a switch has a short cooldown.
- **Keeping set switching fair.** (1) Energy is the throttle: every skill costs energy from one shared pool, so more sets give more answers, not more damage per second. (2) A skill that sits in two sets shares one cooldown, and there is one ultimate meter for all sets. (3) Duel parity: in 1v1 both players fight with the lower of their two set counts, each choosing which sets. (4) The second set slot comes early (end of Story Act 1, or 25 fights), and slots cannot be bought. (5) Players in their first hours are matched with each other and with bots.
- **Attunement:** strikes use the set's lead element at the start and after a switch, then the element of the last skill used. Aura and hands show it, so opponents can read it. The four strike chains keep their different finishers (README), so skill order decides your finisher.
- **Cancels:** a landed strike cancels into a skill or a set switch. Combo limits, damage scaling and the escape dash stay.
- **Defence:** guard (hold), perfect guard (tap on time), dash. One defensive skill per element with a generous window (about 0.8 s active, 0.1 s startup): Earth Bulwark (wall that stays in the arena), Water Tide Shell (absorbs one hit), Air Deflect (returns projectiles), Fire Flash Counter (struck while active, it answers). Every skill over 10 damage has at least 0.35 s visible windup with its own sound.
- **Triangle:** strike beats guard-break windup, guard beats strike, guard-break beats guard, dash escapes all three at a cost. Ultimate meter fills faster for the fighter who is behind.
- **Style (one per player, 5 at launch; called Path in the first draft):** a trade-off that changes how you win, not how hard you hit. Striker (a full strike chain refunds skill cooldown), Guardian (perfect guards fill the ultimate), Drifter (second dash charge, slower recharge), Shaper (your arena reactions are larger and last longer), Skydancer (one more air hit before the forced slam).
- **Forms (after launch):** each skill gains two side-grade forms through mastery, for example Firebomb as one big blast or two small ones.
- **Teams:** soft target lock, no friendly fire, reactions hurt everyone. Rules must hold for 1v1 up to 5v5 and free for all.

## 4. First five minutes
1. Join straight into the choice room, not the lobby. Four fighters demonstrate the elements; walk to one to try it on a dummy.
2. Pick the element, 2 of its 3 basic skills, 1 of its 2 basic ultimates.
3. Guided first fight against the gentle bot (existing `Lesson`), ending on the ultimate.
4. Reward screen pays enough Essence for the third basic skill. The player buys it in their temple. Then the lobby opens.
Target: first hit landed within 60 seconds of joining.

## 5. Progression
- **Essence (one earned currency).** Every fight pays: about 60 for a loss, 120 for a win, plus bonuses for variety (reactions, perfect guards, combos), first win of the day, and 3 daily quests. Target 2,000 an hour. Story chapters pay a lump on first clear.
- **Spend (player's choice), starting prices:** third basic skill 150; second basic ultimate 400; advanced skills 600 rising to 2,500; advanced ultimates 3,000; elements 3,000 / 9,000 / 18,000 (each comes with its strikes and 2 basic skills, no ultimate); Styles 1,500 each after the first. **Set slots are never bought**, with Essence or Robux, because Essence can be bought and more sets are a real advantage: they are earned only by playing, through the story (Acts 1, 3 and 4) or through battle milestones (25, 150 and 400 fights played).
- **Pace target:** something new every session in week one. Second element in about 1.5 to 2 hours, third around 7 hours, fourth around 15, everything around 50. Tune with the headless economy simulation, then with live data.
- **Mastery (per element and per skill).** Earned only by using it. Pays looks and names only: aura stages, effect colours (earned colours are never sold), titles, later Forms.
- **Play-style titles.** The game names how you fight from your own stats, for example Skybreaker for air-combo damage or Stonewall for perfect guards. Shown over your head and on the result screen.
- **Rank.** Rating per ranked queue, seasons of 6 to 8 weeks, soft reset.

## 6. Money
Evidence: The Strongest Battlegrounds sells private servers, early access, VIP, kill sounds, emotes and cosmetics, and all its regular characters are free. Forsaken sells its earnable currency, boosts, VIP and skins. RIVALS unlocks weapons with keys and sells skins, wraps and bundles.
- Sell: effect skins for skills (shape and timing stay readable), auras, KO finishers, win poses, emotes, KO sounds, lobby items, a season pass with a free and a paid track, VIP, Private Server Plus (custom rules, all modes, any team size), Essence packs and a 2x Essence boost.
- Never sell: skills or elements directly for Robux, exclusive skills, stats, mastery, rank, random boxes.
- Essence packs are fair only because of rule 1. If a paid player ever wins more at the same skill rating, that is a bug to fix.

## 7. Modes
- **Story (at launch).** Chapters of 5 to 8 minutes built on the fight engine. One friend can join.
  - **Premise.** Each temple had a Guardian who taught its element. Something called the Hush has silenced all four, and the elements are fading from the world. Your element chose you; you wake the Guardians one by one.
  - **Shape.** Prologue (the first guided fight), then four acts, one per temple. Each act is 3 chapters with a twist (waves, protect the shrine, a chase through a reacting arena, a rival duel) and ends on that temple's Guardian as a boss with readable patterns. Act 1 is always your home temple with your own mentor; you choose the order of the other three. Finale: the Hush takes your shape and fights with your own most-used sets, read from your stats. About 17 chapters, roughly 2 hours first time.
  - **Tailoring.** Home element changes the mentor, the first act, dialogue through the whole story, and the look of the final reward. After finishing, the story can be replayed from another element for that mentor's reward.
  - **Why finish it: what each stage gives.**
    - Every chapter, first clear: an Essence lump (a chapter pays like 4 to 5 wins). Three stars per chapter for challenges (no knock-outs, time, use reactions) pay cosmetics, which is the reason to replay.
    - End of Act 1: a free second element of your choice and your second set slot. This is the fastest way to both.
    - Each Guardian beaten: you learn that Guardian's ultimate, the move it just used on you. These are each element's third ultimate. They can also be bought with Essence at the top price, so battle-only players are not locked out, but story is free and first.
    - Acts 3 and 4: third and fourth set slots.
    - Finale: the Harmony aura (all four elements orbiting you, in your home element's style), a title, your temple in the lobby restored for you to see, and the Guardian Trials: hard versions and a weekly boss rush with a leaderboard.
  - **Link to battle.** One currency everywhere. Nothing that affects a fight is story-only; only looks and titles are. Story is the generous route, battle the flexible one.
- **Battle, public queues at launch:** Training (1 v bot, any level, instant), Duel 1v1 (casual and ranked), Teams 2v2 and 3v3 (bots fill empty seats after 20 s, labelled as bots), Brawl (free for all, 12 players, join any time), and the special mode.
- **4v4 and 5v5** are built and available in private servers from day one, and become public queues by a config flag once player counts keep waits under 30 s.
- **Free for all size.** Roblox allows 200 per server. 100 fighters with effects will not hold 30 fps on phones and is chaos rather than a fight. Start at 12, raise only after measured tests; a 30 to 50 player Elemental Storm event (shrinking arena) is the stretch goal.
- **Special mode 1: Crown of Elements.** One player holds the Crown: all four elements, full kit, glowing. Everyone else has strikes and dash only. Land the last hit on the holder and you take the Crown. Most seconds held in 3 minutes wins. 8 to 12 players.
- **Special mode 2: Hidden Elements.** Hide and seek using the reactions. Hiders become a flame, a puddle, a rock or a breeze in the arena; seekers reveal them with the opposite element (water douses the flame, fire boils the puddle). Prototype after launch, keep the one players choose.

## 8. Lobby
- A hub of 30 players: central plaza with four temples around it. Roblox runs the servers; we set sizes.
- Plaza: Story gate, Battle gate with queue pads, shop, set table, daily quest board, statues of the top-ranked players, and an open sparring ring so waiting is playing.
- Temples: that element's unlocks, mastery trials, skins and story entrance.
- Everything is also in a menu reachable from anywhere, plus a Quick Play button. Walking is optional.

## 9. Animation and feel
Looked at frame by frame (TSB update showcase, 26 Dec, three sequences) against our 25 Dec capture. Our effects and camera cuts are comparable in scale. The gaps:
1. Bodies. Their poses are hand-keyed and extreme (twists, crouches, held recovery poses). Ours are code-posed and stiffer.
2. Impact hold. Their big hit freezes on the contact pose (about 0.9 s on a counter) and then releases with a screen-filling burst. Normal hits flash a white burst.
3. Victims. Theirs ragdoll, bounce and get slammed again, and rubble stays on the ground.
4. Inserts. Extreme close-ups of faces, full-screen colour frames, a world that darkens during the move.
Plan (Feras, 26 Dec: done in-house, an animator only if nothing works): a blind test on three moves (one strike chain, one skill, one ultimate), each made two ways: code poses rebuilt on animation principles (anticipation, overshoot, held key poses, twist through hips and shoulders, eased timing), and Studio's video-to-animation from reference clips, cleaned up in code. The Auditor compares both with the TSB reference without knowing which is which; the winner becomes the pipeline. In parallel, build impact hold, victim ragdoll and bounce, lasting rubble, close-up inserts and screen grading into the engine, since those are code. Only if neither way passes the Auditor does a paid animator come back to Feras as a costed request.

## 10. Architecture
- **Places:** Lobby, Match, Story, in one experience. Shared code as packages from one repo (Rojo, Wally). Matches run on reserved servers; queues use MemoryStore across servers; rating is a simple Glicko.
- **Authority:** the server decides every hit. Clients predict their own moves (`Guess`). Remotes are validated and rate-limited.
- **Data:** ProfileStore-style session locking, versioned schema with migrations, idempotent purchase receipts, per-player budget under DataStore limits.
- **Content as data:** moves, prices, rewards, modes, cosmetics, quests and story chapters are tables. Live tuning and feature flags without republishing.
- **Scale:** every server is small and independent, so a million players is about 50,000 servers that never talk except through queues. No global single point. Queue partitions by mode, region and rating.
- **Quality:** headless rule, balance and economy tests in CI; bot load tests per mode with a frame-time budget; a staging experience; telemetry for the funnel, pick and win rate per skill and Style, economy sources and sinks.
- **Text:** all strings in one table for Roblox translation. No free-text anywhere.

## 11. All ages
Target rating: Mild (the same as The Strongest Battlegrounds, RIVALS and Forsaken). Mild is allowed for ages 5 and up. A new game is first shown only to age-checked players of 16 and over, and opens to younger players after 100 plays from highly engaged players in 60 days, plus owner ID, 2FA and a fee or subscription. So launch has to win teenagers and adults first.

## 12. Build order
- **Stage 0, one agent:** restructure into three places and packages, data schema v3, written interfaces between systems. Nothing else starts before this lands.
- **Stage 1, in parallel:** (A) fight system changes in section 3; (B) Essence, unlocks, mastery, quests, saves; (C) lobby and menus; (D) queues, reserved servers, bots, Duel, Teams, Brawl, Crown; (E) shop, cosmetics framework, passes; (H) story: chapter and boss-pattern framework as data, then the 17 chapters; (F) animation pipeline and feel; (G) telemetry, flags, load tests, CI.
- **Stage 2:** integration, Auditor gate, private test with real players, tuning.
- **Launch 1:** everything above, including the full story. **Update 1:** Hidden Elements, Forms, season 1.
- Each agent owns one folder, works from the interfaces, and ships with headless tests. The Auditor gates each stage with a clean context.

## Sources
- Passes and prices in TSB: roonby.com/2026/05/26/the-strongest-battlegrounds-all-game-pass-tier-list-and-best-ones-to-buy
- TSB roster and access: allthings.how/the-strongest-battlegrounds-character-roster-movesets-and-access-rules
- TSB kill-count accessories: allthings.how/the-strongest-battlegrounds-accessories-and-kill-requirements-2026
- Forsaken shop: allthings.how/forsaken-how-to-buy-with-robux-in-the-in-game-shop
- RIVALS loadouts, keys, modes: games.gg/roblox/guides/roblox-rivals-guide-modes-loadouts-keys-ranks
- Maturity labels: create.roblox.com/docs/production/promotion/content-maturity
- Kids and Select gate: create.roblox.com/docs/production/publishing/kids-and-select
- Server size 200: devforum.roblox.com/t/experience-join-improvements-server-size-join-queues-and-social-slots-reservations/2294621 (a 2025 post about 700 could not be opened)
- Animation reference: youtube.com/watch?v=fQ1_-vW-YzI
