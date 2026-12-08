// Headless bot: runs a level in Node with a simple sweeping strategy and reports demolition %.
// Used to tune damage and to check that every level can reach its stars with the expected gear.
import R from '@dimforge/rapier2d-compat';
import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
await R.init();
const args = process.argv.slice(2);
const tiers = +(args.find(a => a.startsWith('--gear='))?.slice(7) ?? 0);
const only = args.find(a => /^\d+(-\d+)?$/.test(a));
let [a, b] = only ? only.split('-').map(Number) : [1, LEVELS.length];
if (!b) b = a;
const seeds = +(args.find(a => a.startsWith('--runs='))?.slice(7) ?? 3);
for (let li = a; li <= b; li++) {
  const lv = prepLevel(LEVELS[li - 1]);
  const res = [];
  for (let run = 0; run < seeds; run++) {
    const g = gearFrom({ ball: tiers, motor: tiers, payout: 0 });
    const S = createSim(R, lv, g);
    const T = lv.time + tiers * 0 ;
    let t = 0, phase = run * 1.3;
    const t0 = Date.now();
    let maxBodies = 0;
    // strategy: sweep across the building span at varying heights, mimicking a decent player
    const x0 = lv.targetMinX, x1 = lv.targetMaxX;
    while (t < T) {
      const k = (t * 0.55 + phase) % 2; const u = k < 1 ? k : 2 - k;
      S.ctl.tx = x0 - 4 + (x1 - x0 + 8) * u;
      const hh = lv.topY * (0.35 + 0.55 * (0.5 + 0.5 * Math.sin(t * 0.37 + run)));
      S.ctl.tl = lv.jibY - hh;
      S.step(); S.events.length = 0; t += STEP;
      maxBodies = Math.max(maxBodies, S.world.bodies.len());
      if (S.pct() >= 1) break;
    }
    res.push({ pct: S.pct(), prot: S.stats.protHits, ms: Date.now() - t0, maxBodies, t: t.toFixed(0) });
    S.free();
  }
  const pcts = res.map(r => Math.round(r.pct * 100));
  const st = lv.stars;
  const avg = pcts.reduce((s, x) => s + x, 0) / pcts.length;
  const stars = avg >= st[2] ? 3 : avg >= st[1] ? 2 : avg >= st[0] ? 1 : 0;
  console.log(`L${li} ${lv.name.padEnd(18)} gear${tiers} pct=${pcts.join('/')} stars=${stars} [${st}] prot=${res.map(r => r.prot).join('/')} bodies=${Math.max(...res.map(r => r.maxBodies))} cpu=${Math.round(res.reduce((s, r) => s + r.ms, 0) / res.length / (lv.time * 60) * 1000) / 1000}ms/step`);
}
