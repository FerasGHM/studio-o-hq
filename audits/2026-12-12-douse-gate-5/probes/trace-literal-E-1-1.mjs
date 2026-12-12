// Auditor trace (gate 5): one policy-E literal run (D plus: cursor on the nearest glowing window while one glows) on 1-1 (see probe-literal.mjs), events and state every 2 s. node trace-literal-1-1.mjs <gameDir> [runIndex]
const [dir, RI = '0'] = process.argv.slice(2);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
for (let r = 0; r <= +RI; r++) {
const lv = prepLevel(LEVELS[0], 0), S = createSim(lv, gearFrom({})); let t = 0, nextAim = 0, last = 0, hits = { fire: 0, glass: 0, other: 0 }; const evs = [];
while (!S.done && t < 300) {
  if (t >= 3.4) { if (t >= nextAim) { nextAim = t + 0.5; const C = []; for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) C.push({ b: S.burn[k], x: S.x0 + (k % S.NX + 0.5) * 0.5, y: ((k / S.NX | 0) + 0.5) * 0.5 });
      if (C.length) { const g = S.windows.filter(w => S.winRisk(w) > 0.6); if (g.length) { const N0 = S.nozzle(); const w = g.reduce((a, b) => Math.abs(b.x - N0.x) < Math.abs(a.x - N0.x) ? b : a); S.ctl.ax = w.x; S.ctl.ay = w.y; hits.glass++; } else { const c = C.reduce((a, b) => b.b > a.b ? b : a); let best = null; for (let dx = -2.5; dx <= 2.5; dx += 0.5) for (let dy = -2.5; dy <= 2.5; dy += 0.5) { const p = S.preview(c.x + dx, c.y + dy, 'jet'); if (p && p.fire) { const d = Math.hypot(dx, dy); if (!best || d < best.d) best = { d, a: [c.x + dx, c.y + dy] }; } }
        const a = best ? best.a : [c.x, c.y]; S.ctl.ax = a[0]; S.ctl.ay = a[1]; const p = S.preview(a[0], a[1], 'jet'); if (p?.fire) hits.fire++; else if (p?.glass) hits.glass++; else hits.other++; } } }
    S.ctl.spray = true; }
  S.step(); t += STEP; for (const e of S.events) if (!['steam', 'splash', 'spatter'].includes(e.type)) evs.push(`${t.toFixed(1)} ${e.type}${e.by ? ' by ' + e.by : ''}`); S.events.length = 0;
  if (r == RI && t - last >= 2) { last = t; console.log(`t ${t.toFixed(1)} tank ${S.tank.toFixed(0)} burning ${S.burning} saved ${(S.saved() * 100).toFixed(0)}% basketY ${S.basket.y.toFixed(1)} aim ${S.ctl.ax.toFixed(1)},${S.ctl.ay.toFixed(1)}`); }
}
if (r == RI) console.log(`result ${S.lost ? 'LOST' : 'WON'} at ${t.toFixed(1)} saved ${(S.saved() * 100).toFixed(0)}% limit keep>${100 - lv.limit}% stars ${lv.stars} aims: ${JSON.stringify(hits)}\n` + evs.join('\n'));
}
