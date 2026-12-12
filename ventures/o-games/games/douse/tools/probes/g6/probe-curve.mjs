// Auditor probe: run the builder's bot brain N times per level at several skills and gear levels,
// report median time, win rate, star distribution, cats. Usage: node probe-curve.mjs <gameDir> N
import { createRequire } from 'module';
const dir = process.argv[2], N = +(process.argv[3] || 5);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
function play(li, up, skill, seed) {
  let s = seed; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const lv = prepLevel(LEVELS[li]), S = createSim(lv, gearFrom(up)); let t = 0; const mem = {};
  let peakBurn = 0, firstOut = null;
  while (!S.done && t < 300) { if (t >= 1.5) think(S, lv, mem, skill, rnd); S.step(); t += STEP; S.events.length = 0; peakBurn = Math.max(peakBurn, S.burning); }
  const saved = Math.round(S.saved() * 100), lost = S.cats.length - S.stats.saved;
  const st = S.lost || !S.done ? 0 : Math.max(1, lv.stars.filter(x => saved >= x).length - lost);
  return { t, saved, st, res: S.done ? (S.lost ? 'L' : 'W') : 'T', cats: S.stats.saved + '/' + S.cats.length, peakBurn };
}
const configs = [
  ['skill1 nogear', 1, {}], ['skill0.6 nogear', 0.6, {}], ['skill0.4 nogear', 0.4, {}],
  ['skill0.6 dist-gear', 0.6, null],
];
const med = a => { const b = [...a].sort((x, y) => x - y); return b[b.length >> 1]; };
for (const [name, skill, up0] of configs) {
  console.log('\n== ' + name + ` (N=${N})`);
  console.log('lvl name             medT  minT  maxT  win%  stars(0/1/2/3)  medSaved  catsAll%');
  for (let li = 0; li < LEVELS.length; li++) {
    const w = LEVELS[li].w, up = up0 || { pressure: w, tank: w, pump: w, ladder: Math.min(3, w) };
    const R = []; for (let i = 0; i < N; i++) R.push(play(li, up, skill, 1 + i * 7919));
    const sd = [0, 0, 0, 0]; R.forEach(r => sd[r.st]++);
    const allCats = R.filter(r => { const [a, b] = r.cats.split('/'); return a === b; }).length;
    console.log(`L${String(li + 1).padEnd(3)}${LEVELS[li].name.padEnd(16)} ${med(R.map(r => r.t)).toFixed(0).padStart(5)} ${Math.min(...R.map(r => r.t)).toFixed(0).padStart(5)} ${Math.max(...R.map(r => r.t)).toFixed(0).padStart(5)} ${(100 * R.filter(r => r.res === 'W').length / N).toFixed(0).padStart(5)}   ${sd.join('/').padEnd(14)} ${String(med(R.map(r => r.saved))).padStart(6)}   ${(100 * allCats / N).toFixed(0).padStart(5)}`);
  }
}
