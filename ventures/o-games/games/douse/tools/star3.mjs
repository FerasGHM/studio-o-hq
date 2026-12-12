// 3-star reachability per call-out on varied fires (probe-3star's configs: s1 dist, s1 max gear; bot from 2.4 s).
// Prints each run's saved% and cats lost, and the s3 line that would give >=2/20 three-star runs. node tools/star3.mjs <idx,...>
import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
import { createRequire } from 'module';
const think = createRequire(import.meta.url)('./brain.cjs');
for (const li of process.argv[2].split(',').map(Number)) {
  const w = LEVELS[li].w, lv0 = prepLevel(LEVELS[li], li), ok = [];
  const runs = [];
  for (const up of [{ pressure: w, tank: w, pump: w, ladder: Math.min(3, w) }, { pressure: 3, tank: 3, pump: 3, ladder: 3 }]) for (let i = 0; i < 10; i++) {
    let s = 3 + i * 104729; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const lv = prepLevel(LEVELS[li], li), S = createSim(lv, gearFrom(up), { seed: 777 + i * 7919 }); let t = 0; const mem = {};
    while (!S.done && t < 300) { if (t >= 2.4) think(S, lv, mem, 1, rnd); S.step(); t += STEP; S.events.length = 0; }
    const saved = Math.round(S.saved() * 100), lost = S.cats.length - S.stats.saved, win = S.done && !S.lost;
    runs.push(`${win ? 'W' : 'L'}${saved}${lost ? 'c-' + lost : ''}`); if (win && !lost) ok.push(saved);
  }
  ok.sort((a, b) => b - a);
  console.log(`${li} ${LEVELS[li].name.padEnd(15)} stars ${lv0.stars.join('/')}  clean wins ${ok.length}/20 best ${ok.slice(0, 4).join(',')}  s3 for 2/20: ${ok[1] ?? '-'}   runs ${runs.join(' ')}`);
}
