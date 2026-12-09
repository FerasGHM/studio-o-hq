// quick check of one call-out: skill 0.6 / 1.0 win rate and saved %, plus an idle run.  node tools/firstcall.mjs [idx] [N]
import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
import { createRequire } from 'module';
const think = createRequire(import.meta.url)('./brain.cjs');
const li = +(process.argv[2] || 0), N = +(process.argv[3] || 8);
const L = LEVELS[li], w = L.w;
function run(skill, seed) {
  let s = seed; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const lv = prepLevel(L, li), S = createSim(lv, gearFrom({ pressure: w, tank: w, pump: w, ladder: Math.min(3, w) }));
  const mem = {}; let t = 0;
  while (!S.done && t < 240) { if (skill > 0 && t >= 2.4) think(S, lv, mem, skill, rnd); S.step(); t += STEP; S.events.length = 0; }
  return { saved: Math.round(S.saved() * 100), win: S.done && !S.lost, t: Math.round(t), stars: lv.stars };
}
for (const sk of [0, 0.4, 0.6, 1]) {
  const rs = Array.from({ length: sk ? N : 1 }, (_, i) => run(sk, 11 + i * 7919));
  const sv = rs.map(r => r.saved).sort((a, b) => a - b);
  console.log(`skill ${sk}: win ${rs.filter(r => r.win).length}/${rs.length} saved med ${sv[sv.length >> 1]} t med ${rs.map(r => r.t).sort((a, b) => a - b)[rs.length >> 1]} stars ${rs[0].stars}`);
}
