# GM planning 2026-12-10

1. **Game quality bar aligned with CrazyGames' real requirements** (ventures/o-games/quality/game.md, Tech row). Chrome and Edge are required. Firefox is dropped. Safari/iOS moves from ship blocker to a first-week check on a free real-device tier, because CrazyGames only disables a game on Safari and does not reject it. Added the portal's iOS audio-resume and `user-select` rules and the 20 MB mobile-homepage limit. Why: the old row blocked Douse and Wrecking Crane on tests the portal doesn't require (research/2026-12-10-scan.md).
2. **Device test path:** use TestingBot's free 100 minutes (no card) for the real-device frame-time and iOS check. If sign-up ever needs a card or ID in Feras's name, it goes on his list; otherwise the O Games thread does it.
3. **Submission order** once the CrazyGames account exists: (1) Douse, Feras's pick, if its gate reaches SHIP by 17 Dec; (2) Comet Kip (gate 16 Dec); (3) Wrecking Crane after the render-cache re-gate. If Douse misses 17 Dec, Comet Kip goes first. About 3 days between submissions so each gets its own read of the numbers. Echo follows when it passes its gate.
4. Idea run 3 merged (2 game previews, no app passed). The Monday deep scan has a brief to find web-rail repeat-purchase app categories (research/briefs/monday-deep-scan.md).
5. Feras's queue today: CrazyGames developer account, $0, needed by 17 Dec. The Ramadan accounts stay open from yesterday until he answers.

## Auditor override (20:00)
The Auditor overruled item 1's Safari change. One real-device iOS Safari pass (load, play, audio resume, 0 console errors) is a pre-submission blocker. On iOS every browser and the CrazyGames app run WebKit, so a Safari failure would likely switch the game off for all iOS players during the one Basic Launch read. The check is free and takes minutes. Dropping Firefox stands.
