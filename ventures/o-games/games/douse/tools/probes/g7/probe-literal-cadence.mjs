// Auditor gate 6: sensitivity of the 1-1 hint-literal run (policy D of probe-literal.mjs) to the player's re-aim cadence and lag.
// Same policy as probe-literal D (hold, re-aim onto the arc-on-fire point nearest the biggest fire, tap a waiting cat after 1 s),
// but the re-aim period is PER sim seconds and the new aim takes effect LAG s after it was chosen (a human/pointer delay);
// tapping the cat releases the spray for GAP s (the mouse is lifted to click the cat). node probe-literal-cadence.mjs <gameDir> N
const [dir, N0] = process.argv.slice(2); const N = +N0;
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
function aimD(S) { let c = null; for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0 && (!c || S.burn[k] > c.b)) c = { b: S.burn[k], x: S.x0 + (k % S.NX + 0.5) * 0.5, y: ((k / S.NX | 0) + 0.5) * 0.5 };
  if (!c) return null; let best = null; for (let dx = -2.5; dx <= 2.5; dx += 0.5) for (let dy = -2.5; dy <= 2.5; dy += 0.5) { const p = S.preview(c.x + dx, c.y + dy, 'jet'); if (p && p.fire) { const d = Math.hypot(dx, dy); if (!best || d < best.d) best = { d, a: [c.x + dx, c.y + dy] }; } }
  return best ? best.a : [c.x, c.y]; }
for (const [PER, LAG, GAP] of (process.env.GRID ? JSON.parse(process.env.GRID) : [[0.5, 0, 0], [0.5, 0, 0.5], [0.5, 0.3, 0.5], [1, 0.3, 0.5], [1, 0.6, 1], [1.5, 0.6, 1], [2, 1, 1]])) {
  let wins = 0; const sv = [];
  for (let i = 0; i < N; i++) {
    const lv = prepLevel(LEVELS[0], 0), S = createSim(lv, gearFrom({})); let t = 0, next = 0, waitT = null, pend = [], gapUntil = -1;
    while (!S.done && t < 300) {
      if (t >= 3.7) {
        const w = S.cats.find(c => c.st === 'wait'); if (w) { waitT ??= t; if (t - waitT > 1 && S.ctl.goto == null) { S.callTo(w); gapUntil = t + GAP; waitT = null; } } else waitT = null;
        if (t >= next) { next = t + PER; const a = aimD(S); if (a) pend.push([t + LAG, a]); }
        while (pend.length && pend[0][0] <= t) { const [, a] = pend.shift(); S.ctl.ax = a[0]; S.ctl.ay = a[1]; }
        S.ctl.spray = t >= gapUntil;
      }
      S.step(); t += STEP; S.events.length = 0;
    }
    const s = Math.round(S.saved() * 100); sv.push(s); if (S.done && !S.lost) wins++;
  }
  sv.sort((a, b) => a - b);
  console.log(`1-1 re-aim every ${PER}s, lag ${LAG}s, spray gap at cat tap ${GAP}s: win ${wins}/${N}, saved min ${sv[0]}% median ${sv[N >> 1]}%`);
}
