// Auditor probe (gate 5, gate-hygiene line "a run that follows the on-screen hint literally must succeed"):
// a player who only does what the 1-1 hint says ("Hold on the fire to spray" / "Hold the mouse button to spray"), never lets
// go of the button, never drives, never moves the ladder on purpose (it follows the aim as in the game). Taps a waiting cat
// after 1 s (the HUD cat prompt). No gear, default sim seeds. Re-aims every 0.5 s, from 1 s after control (t 3.4). Policies:
//  A  cursor on the most-burning cell;   B  cursor on the burning cell nearest the nozzle (the front of the fire);
//  C  the game's own title-demo aim (main.js demoInput) but holding the button;
//  D  like A, but the player watches the arc preview and nudges the cursor (within 2.5 m) until the arc lands on fire.
//  F  D, but lets go when the tank is empty and holds again once it shows 20 (tank management, not literal).
//  E  D, plus the second hint ("Glowing window: spray to cool"): while a closed window glows (winRisk > 0.6), cursor on that window.
// node probe-literal.mjs <gameDir> N <1-based list> [policies]
const [dir, N0, list, pols = 'ABCD'] = process.argv.slice(2); const N = +N0;
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const cells = S => { const o = []; for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) o.push({ k, b: S.burn[k], x: S.x0 + (k % S.NX + 0.5) * 0.5, y: ((k / S.NX | 0) + 0.5) * 0.5 }); return o; };
function aimFor(P, S) {
  if (P === 'E') { const g = S.windows.filter(w => S.winRisk(w) > 0.6); if (g.length) { const N0 = S.nozzle(); const w = g.reduce((a, b) => Math.abs(b.x - N0.x) < Math.abs(a.x - N0.x) ? b : a); return [w.x, w.y]; } P = 'D'; }
  const C = cells(S); if (!C.length) return null; const N0 = S.nozzle();
  if (P === 'F') P = 'D';
  if (P === 'A' || P === 'D') { let c = C.reduce((a, b) => b.b > a.b ? b : a);
    if (P === 'A') return [c.x, c.y];
    let best = null; for (let dx = -2.5; dx <= 2.5; dx += 0.5) for (let dy = -2.5; dy <= 2.5; dy += 0.5) { const p = S.preview(c.x + dx, c.y + dy, 'jet'); if (p && p.fire) { const d = Math.hypot(dx, dy); if (!best || d < best.d) best = { d, a: [c.x + dx, c.y + dy] }; } }
    return best ? best.a : [c.x, c.y]; }
  if (P === 'B') { const c = C.reduce((a, b) => Math.hypot(b.x - N0.x, b.y - N0.y) < Math.hypot(a.x - N0.x, a.y - N0.y) ? b : a); return [c.x, c.y]; }
  if (P === 'C') { const c = C.reduce((a, b) => (b.b - Math.abs(b.y - N0.y) * 0.3 - (b.x - N0.x) * 0.05) > (a.b - Math.abs(a.y - N0.y) * 0.3 - (a.x - N0.x) * 0.05) ? b : a); return [c.x, c.y + 0.6]; }
}
for (const n of list.split(',').map(Number)) for (const P of pols) {
  const li = n - 1; let wins = 0; const stars = [0, 0, 0, 0]; const saved = [];
  for (let i = 0; i < N; i++) {
    const lv = prepLevel(LEVELS[li], li), S = createSim(lv, gearFrom({})); let t = 0, nextAim = 0, waitT = null;
    while (!S.done && t < 300) {
      if (t >= 3.4) {
        const w = S.cats.find(c => c.st === 'wait'); if (w) { waitT ??= t; if (t - waitT > 1 && S.ctl.goto == null) S.callTo(w); } else waitT = null;
        if (t >= nextAim) { nextAim = t + 0.5; const a = aimFor(P, S); if (a) { S.ctl.ax = a[0]; S.ctl.ay = a[1]; } }
        S.ctl.spray = P !== 'F' ? true : (S.tank > 20 || (S.spraying && S.tank > 1));
      }
      S.step(); t += STEP; S.events.length = 0;
    }
    const sv = Math.round(S.saved() * 100), lost = S.cats.length - S.stats.saved;
    const st = S.lost || !S.done ? 0 : Math.max(1, lv.stars.filter(x => sv >= x).length - lost);
    if (st) wins++; stars[st]++; saved.push(sv);
  }
  saved.sort((a, b) => a - b);
  console.log(`${Math.floor(li / 10) + 1}-${li % 10 + 1} ${LEVELS[li].name.padEnd(16)} policy ${P}  win ${wins}/${N}  stars(0/1/2/3) ${stars.join('/')}  median saved ${saved[N >> 1]}%`);
}
