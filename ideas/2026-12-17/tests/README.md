# Puff preview tests

The preview exposes `window.__puff` with a pure `sim(state, level, dt, hold)` and `clone`, so bots can search it (fixed 1/60 s step).

- `pbot.js`: `__pbot(level, beamWidth, wantPearls)` runs a beam search over hold/release every 6 frames, plus idle, hold-only and 2 Hz mash runs.
- `hbot.js`: `__hbot(level, N, delayFrames, noisePx)` is a reactive player with reaction delay and aim noise.

Results on 17 Dec:
- Beam search wins L1, L2 and L3 with all 3 pearls (L2 needed a beam of 800).
- Idle, hold-only and mash lose on every level.
- Reactive bot (12-frame delay, 80 px noise, N=40): 40/40, 29/40, 18/40.
- 0 console errors at 390x844 and 1280x720, driven by real mouse input.
