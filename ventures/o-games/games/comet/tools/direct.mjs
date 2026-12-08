// Reports levels where the goal can be reached straight from the start planet, and the shot's midpoint.
import { createState, step, tap, orbitPeriod, DT } from '../src/sim.js';
import { LEVELS } from '../src/levels.js';
const want = process.argv.slice(2).map(Number);
LEVELS.forEach((lv, i) => {
  if (want.length && !want.includes(i + 1)) return;
  const s0 = createState(lv); const per = Math.ceil(orbitPeriod(lv, s0) / DT) * 3; const hits = [];
  for (let w = 0; w < per; w++) {
    const s = structuredClone(s0); for (let k = 0; k < w; k++) step(lv, s); if (s.dead) break;
    tap(lv, s); const tr = []; let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) { step(lv, s); tr.push([s.x, s.y]); }
    if (s.done) hits.push(tr[Math.floor(tr.length / 2)]);
  }
  if (hits.length && lv.planets.length > 2) console.log(i + 1, lv.name, 'direct shots', hits.length, 'mid', JSON.stringify(hits[Math.floor(hits.length / 2)].map(Math.round)));
});
