import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
import { createRequire } from 'module';
const think = createRequire(import.meta.url)('./brain.cjs');
const lis = process.argv[2].split(',').map(Number), heat = +(process.argv[3] || 1), skill = +(process.argv[4] || 1);
for (const li of lis) for (let k = 0; k < 3; k++) {
  let s = 5 + k * 104729; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const L = Object.assign({}, LEVELS[li], { heat }), lv = prepLevel(L, li), w = L.w;
  const S = createSim(lv, gearFrom({ pressure: w, tank: w, pump: w, ladder: Math.min(3, w) }));
  const mem = {}; let t = 0; const lostAt = [];
  while (!S.done && t < 240) { if (t >= 2.4) think(S, lv, mem, skill, rnd); S.step(); t += STEP; for (const e of S.events) if (e.type === 'catLost') lostAt.push(t.toFixed(0)); S.events.length = 0; }
  const saved = Math.round(S.saved() * 100);
  console.log(li, LEVELS[li].name, 'done', S.done, 'lost', !!S.lost, 't', t.toFixed(0), 'saved%', saved, 'stars', lv.stars.join('/'), 'limit', lv.limit, 'cats', S.cats.map(c => c.st).join(','), 'lostAt', lostAt.join(','), 'burning', S.burning);
}
