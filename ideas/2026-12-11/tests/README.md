# Preview checks, 11 Dec

The pages are served to headless Chromium through Playwright `context.route`. Each test checks for 0 page errors and 0 console errors.

- **Tugboat** (`tug-bot.js`): a push-only bot steers the tug through `window.__tug.step`. It docked all three harbours:
  - Harbour 1 in 47 s with 0 scrapes, using the default gains.
  - Harbour 2 in 46 s with 2 scrapes, using one staging waypoint.
  - Harbour 3 in 55 s with 0 scrapes, using gains `[2,8,40]` and one staging waypoint.
  - Fixes found by testing:
    - Currents were too strong, so the tug couldn't hold a ship side-on.
    - Ships could overshoot into the end of a dead-end slip. The slip now ends in a quay.
    - The hold check measured speed relative to the current. It now uses ground speed.
- **Marble Works** (`marble-solve.js`, `window.__mw.run`): grid searches over plank placements, with planks clamped to 230 px as in play.
  - Level 1: 39 of 60 two-plank layouts win, and no one-plank layout does.
  - Level 2: a range of three-plank layouts get 10 of 12 marbles in.
  - Level 3: every two-plank layout tested wins with 7/7, which earns 3 stars.
  - The real-time loop uses a fixed 1/60 s step, so play matches the solver. A real mouse-drag run of level 1 won.
