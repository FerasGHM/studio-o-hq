# Borrowed Eyes preview tests (1 Jan 2027)

Borrowed Eyes comes from the 31 Dec run (21/30, Originality 4). The GM's 31 Dec rule sends it to a preview because it passes the taste test against Echo Pip.

- `ebot.js` is injected into `previews/borrowed-eyes.html`. It drives the pure sim through `window.__eyes` on a fixed 1/60 s step.
  - `idle`: never moves.
  - `random`: taps a random cell every second.
  - `planner`: beam search over wait/step moves every 0.25 s. It proves that each room can be won.
  - `reactive`: a player-like bot. It follows the shortest route, but before each move it checks that the next few cells stay out of the cats' light (the cones are on screen) for a short look-ahead. It waits or dodges if not, and sometimes misjudges.
- `shots.js` takes screenshots at 390x844 and 1280x720 (title, memorise view, dark play, room 3, result) and fails on any page error.

Results (40 runs per room for the random and reactive bots):

| Room | idle | random | planner | sharp (0.2 s, 1.2 s look, 3 cells) | average (0.35 s, 1.0 s, 3) | slow (0.5 s, 0.8 s, 2, 12% misjudge) |
|---|---|---|---|---|---|---|
| 1 The hallway | time out | caught 40/40 | wins in 8.9 s | 40 | 40 | 39 |
| 2 The kitchen | time out | caught 40/40 | wins in 9.9 s | 40 | 32 | 21 |
| 3 The living room | time out | caught 40/40 | wins in 11.9 s | 39 | 31 | 26 |

Page errors: 0 at both sizes.

Tuning notes:
- A 0.3 s sighting limit made slow players lose every run of room 1, so it is now 0.5 s.
- Room 1 uses one slow cat with a shorter gaze (3.6 cells).
- The kitchen comes before the living room because it tested easier.
- A 7% ghost of the room stays visible, so phone players don't get lost.
