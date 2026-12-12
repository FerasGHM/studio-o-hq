// N=30 retune of fire heat toward a target skill-0.6 win rate (district gear, Auditor seeds).
// target(li) = 0.98 - 0.25 * li / 39. Bisects heat on a log scale; prints "li heat win%" with the closest result.
// node tools/tune30.mjs <from-to> [N] [target win rate]
import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel, CALIB_OF } from '../src/levels.js';
import { createRequire } from 'module';
const think = createRequire(import.meta.url)('./brain.cjs');
const [a, b] = process.argv[2].split('-').map(Number), N = +(process.argv[3] || 30);
function win(li, h) {
  const w = LEVELS[li].w + (+process.env.GEARUP || 0), up = { pressure: w, tank: w, pump: w, ladder: Math.min(3, w) }; let n = 0; /* GEARUP=1: the gear a campaign player can own in that district */
  for (let i = 0; i < N; i++) {
    let s = 1 + i * 7919; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const lv = prepLevel(Object.assign({}, LEVELS[li], { heat: h }), li), S = createSim(lv, gearFrom(up), { seed: 20261212 + 7919 * (i + 1000) }); /* the same 30 fires for every heat tried */ let t = 0; const mem = {};
    while (!S.done && t < 300) { if (t >= 1.5) think(S, lv, mem, 0.6, rnd); S.step(); t += STEP; S.events.length = 0; }
    if (S.done && !S.lost) n++;
  }
  return n / N;
}
for (let li = a; li <= b; li++) {
  const tg = process.argv[4] ? +process.argv[4] : 0.98 - 0.25 * li / 39, h0 = CALIB_OF(li)[0];
  let lo = h0, hi = h0 * 2.5, best = [h0, win(li, h0)];
  const log = [`${best[0].toFixed(3)}:${Math.round(best[1] * 100)}`];
  if (best[1] < tg - 0.05) { hi = h0; lo = h0 / 2.5; }
  if (Math.abs(best[1] - tg) > 0.05) for (let k = 0; k < 6; k++) {
    const m = Math.sqrt(lo * hi), r = win(li, m); log.push(`${m.toFixed(3)}:${Math.round(r * 100)}`);
    if (Math.abs(r - tg) < Math.abs(best[1] - tg)) best = [m, r];
    if (Math.abs(r - tg) <= 0.04) break;
    if (r > tg) lo = m; else hi = m;
  }
  console.log(`${li} target ${Math.round(tg * 100)} pick ${best[0].toFixed(3)} win ${Math.round(best[1] * 100)}  [${log.join(' ')}]`);
}
