# Preview checks, 12 Dec

The page is served to headless Chromium through Playwright `context.route`. It loads with 0 page errors and 0 console errors at 390x844 (portrait) and 1280x720.

- **Solvable:** with `lag 0.9, lead 1.4`, the wind-reading bot (`balloon-bot.js`, using `window.__hap.step`) delivers every letter. Town 1 took 51.6 s, town 2 took 98.9 s and town 3 took 74.4 s.
- **Dominant-strategy check** (games playbook): none of these wins a town.
  - Hold all the time: runs out of fuel.
  - Pulse at 1 Hz: runs out of fuel.
  - No input: stays on the start roof.
- **Portrait first:** the logical height is 960 and the width adapts from 420 to 1500. At 390x844, the balloon, the wind arrows, the fuel bar and the mail counter are all on screen.
- **Fixes found by testing:**
  - Scraping along a wall drained fuel every frame. There's now a 0.6 s bump cooldown.
  - Roofs were too narrow to land on in a crosswind. They're now 170-200 px wide, and gusts are ±30%.
