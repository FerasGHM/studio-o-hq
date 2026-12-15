# Floe preview tests

- `fsolve.js` adds `window.__fsolve(level, trials, maxCuts, timed)`: random cuts, plus an idle run (no input).
- `l3grid.js` grid-tests level 3 (two vertical cuts plus an optional horizontal one) and runs the random solver.

Results on 15 Dec (fixed 1/60 s step):
- L1: vertical cuts at x 165 and 275 win in 15.8 s; one cut or no cut gets stuck.
- L2: 2-cut layouts win 0/16; 3-cut layouts win 37/48 (needs all its cuts).
- L3: 29/80 grid layouts win, including a 2-cut one (spare-cut star reachable).
- Idle loses on every level. 0 console errors at 390x844 and 1280x720, including real swipe input.
