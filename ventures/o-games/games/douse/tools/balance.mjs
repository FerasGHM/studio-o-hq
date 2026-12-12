// Balance check matching the Auditor's probe-curve "skill0.6 dist-gear" row (seeds 1 + i*7919, brain from t 1.5).
// node tools/balance.mjs <from-to> [N] [skill] [gear: dist|none]  -> per-level win%, stars, median saved
import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
import { createRequire } from 'module';
const think = createRequire(import.meta.url)('./brain.cjs');
const [a, b] = (process.argv[2] || '0-39').split('-').map(Number), N = +(process.argv[3] || 30), skill = +(process.argv[4] || 0.6), gear = process.argv[5] || 'dist';
const med = x => { const s = [...x].sort((p, q) => p - q); return s[s.length >> 1]; };
for (let li = a; li <= b; li++) {
  const w = LEVELS[li].w, up = gear === 'dist' ? { pressure: w, tank: w, pump: w, ladder: Math.min(3, w) } : {};
  const R = [];
  for (let i = 0; i < N; i++) {
    let s = 1 + i * 7919; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const lv = prepLevel(LEVELS[li], li), S = createSim(lv, gearFrom(up), { seed: 20261212 + 7919 * (i + 1000) }); /* the same 30 fires for every heat tried */ let t = 0; const mem = {};
    while (!S.done && t < 300) { if (t >= 1.5) think(S, lv, mem, skill, rnd); S.step(); t += STEP; S.events.length = 0; }
    const saved = Math.round(S.saved() * 100), lost = S.cats.length - S.stats.saved;
    const st = S.lost || !S.done ? 0 : Math.max(1, lv.stars.filter(x => saved >= x).length - lost);
    R.push({ win: S.done && !S.lost, st, saved, t });
  }
  const sd = [0, 0, 0, 0]; R.forEach(r => sd[r.st]++);
  console.log(`${li} ${LEVELS[li].name.padEnd(16)} win ${Math.round(100 * R.filter(r => r.win).length / N)} stars ${sd.join('/')} saved ${med(R.map(r => r.saved))} t ${med(R.map(r => r.t)).toFixed(0)}`);
}
