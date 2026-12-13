# Preview checks, 13 Dec

The page is served to headless Chromium through Playwright `context.route`. It loads with 0 page errors and 0 console errors at 390x844 (portrait) and 1280x720.

Bout win rates at N=40 per cell (`spin-bot.js`, using `window.__spin.step`, smart bot with `K=70, V=60, P=0.3`):

| Strategy | Bout 1 | Bout 2 | Bout 3 |
|---|---|---|---|
| Idle (launch, then no input) | 0/40 | 1/40 | 0/40 |
| Hold toward a rival the whole time | 0/40 | 7/40 | 4/40 |
| Smart (ram rivals, brake near the rim) | 15/40 | 6/40 | 5/40 |

Every bout can be won, and no input-free or button-held strategy wins. The bot is crude, so these rates set a floor, not a human estimate. Before a real build, bouts 2 and 3 need a person to play them, and a calibrated curve.

How the balance changed, version by version:
1. Launch knockouts won bout 1 in under 1 s. Rivals now launch along the rim, and the knockout threshold is a radial speed of 260.
2. Rivals burned their own spin and lost to an idle player. Rival steering now costs less, and base spin decay is the same for everyone.
3. A spin exchange tied to spin share made results a coin flip. Now the top that rams loses less.
4. The on-screen hint said "steer less", which was wrong. It now says "ram first: the top that hits loses less".
