// Economy model: a skilled player (best of 60 target-aware strategies, square or sine pump) plays contracts in order once,
// earns cash with the results() formula in main.js, and buys upgrades greedily under main.js tierCap.
const G = process.env.G || '/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const SRC = process.env.SRC || (G + '/src');
const R = (await import(G + '/node_modules/@dimforge/rapier2d-compat/dist/rapier.mjs')).default;
const { createSim, gearFrom, STEP } = await import(SRC + '/sim.js');
const { LEVELS, prepLevel } = await import(SRC + '/levels.js');
await R.init();
const UP = [
  { id: 'ball', max: 5, cost: [300, 850, 1900, 3800, 7000] },
  { id: 'motor', max: 5, cost: [250, 700, 1500, 3000, 5600] },
  { id: 'payout', max: 4, cost: [500, 1400, 3000, 5800] },
  { id: 'time', max: 4, cost: [400, 1100, 2400, 4600] },
];
const prio = (process.env.PRIO || 'ball,motor,payout,time').split(',');
const up = { ball: 0, motor: 0, time: 0, payout: 0 };
let cash = 0, wall = 0;
const districtsOpen = (nextIdx) => { let n = 0; for (let w = 0; w < 4; w++) { const k = LEVELS.findIndex(L => L.w === w); if (k === 0 || k <= nextIdx) n++; } return n; };
const tierCap = (u, nextIdx) => Math.min(u.max, districtsOpen(nextIdx) + (u.max === 5 && districtsOpen(nextIdx) >= 4 ? 1 : 0));
function play(li) {
  const lv = prepLevel(LEVELS[li]); const T = lv.time + up.time * 5; let best = null;
  for (const wave of ['sq', 'sin']) for (const hf of [0.05, 0.15, 0.3, 0.55, 0.8]) for (const per of [1.6, 2.4, 3.2]) for (const amp of [4, 8]) {
    const S = createSim(R, lv, gearFrom(up)); let t = 0; const cx = (lv.targetMinX + lv.targetMaxX) / 2, half = (lv.targetMaxX - lv.targetMinX) / 2 + amp; let h = null;
    while (t < T) {
      const s = Math.sin(2 * Math.PI * t / per); S.ctl.tx = cx + half * (wave === 'sq' ? Math.sign(s) : s); S.ctl.tl = lv.jibY - lv.topY * hf;
      S.step(); S.events.length = 0; t += STEP;
      if (S.stats.protHits >= 3) break; if (lv.hits && S.hits >= lv.hits && h == null) h = t; if (h != null && t - h > 2.5) break;
      const ok = S.stats.targetsDone >= S.stats.targets; if (ok && S.pct() * 100 >= lv.stars[2]) break;
    }
    const ok = S.stats.targetsDone >= S.stats.targets && S.stats.protHits < 3; const pct = Math.floor(S.pct() * 100); const st = ok ? lv.stars.filter(s => pct >= s).length : 0;
    const total = st ? S.stats.cash + st * (20 + lv.w * 20) + (S.pct() >= 1 ? Math.round((T - t) * 2) : 0) : Math.round(S.stats.cash * 0.5);
    S.free(); const sc = st * 1e6 - t * 1000 + total / 1e3; if (!best || sc > best.sc) best = { st, t, total, sc, wave, hf, per };
  }
  return best;
}
const log = [];
for (let li = 0; li < 40; li++) {
  if (li % 10 === 0) log.push(`ARRIVE D${li / 10 + 1}: gear ball ${up.ball} motor ${up.motor} payout ${up.payout} time ${up.time}, cash left $${cash}, cumulative in-contract time ${(wall / 60).toFixed(1)} min`);
  const r = play(li); cash += r.total; wall += r.t;
  log.push(`L${li + 1} stars ${r.st} ${r.t.toFixed(1)}s +$${r.total} gear b${up.ball}m${up.motor}p${up.payout}t${up.time} [${r.wave},${r.hf},${r.per}]`);
  let bought = true;
  while (bought) {
    bought = false;
    for (const id of prio) { const u = UP.find(x => x.id === id); const t = up[id]; if (t < u.max && t < tierCap(u, li + 1) && cash >= u.cost[t]) { cash -= u.cost[t]; up[id]++; bought = true; log.push(`   buy ${id} -> ${up[id]}`); break; } }
  }
}
log.push(`END: gear ${JSON.stringify(up)} cash $${cash} in-contract time ${(wall / 60).toFixed(1)} min`);
console.log(log.join('\n'));
