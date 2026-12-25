# Pounce preview tests (25 Dec 2026)

- `fbot.js` is injected into `previews/pounce.html` and drives the pure sim through `window.__pounce` (fixed 1/60 step, 60 seeded runs a level).
  - `idle`: never leaps. `spam`: leaps at a random spot every 0.8 s.
  - `ear`: sees only the ripples (no mouse ids or positions), notices each one after a delay, pairs a mouse's squeaks to estimate its speed, and leaps at the predicted spot with aim noise.
- `shots.js` takes screenshots at 390x844 and 1280x720 (title, play, mid-leap, result) and fails on any page error.

Results (wins out of 60):

| Field | idle | spam | ear sharp (0.2 s, ±4) | ear average (0.4 s, ±12) | ear sloppy (0.6 s, ±20) |
|---|---|---|---|---|---|
| 1 First snow | 0 | 8 | 57 | 58 | 51 |
| 2 Deep crust | 0 | 0 | 39 | 37 | 15 |
| 3 Owl hour | 0 | 3 | 42 | 41 | 25 |

Page errors: 0 at both sizes.
