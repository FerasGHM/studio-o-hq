// Auditor probe (gate 3): 3-star rate on chosen call-outs over N seeds, three configs (skill 1 district gear,
// skill 0.8 district gear, skill 1 max gear). Bot from 2.4 s. Usage: node probe-3star-wide.mjs <gameDir> <N> <1-based list>
import { createRequire } from 'module';
const [dir, N0, list] = process.argv.slice(2); const N = +N0;
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
for (const n of list.split(',').map(Number)) { const li = n - 1, w = LEVELS[li].w, dg = w + 1; const out = [];
  for (const [nm, sk, up] of [['s1 dist', 1, { pressure: dg, tank: dg, pump: dg, ladder: Math.min(3, dg) }], ['s0.8 dist', 0.8, { pressure: dg, tank: dg, pump: dg, ladder: Math.min(3, dg) }], ['s1 max', 1, { pressure: 5, tank: 4, pump: 4, ladder: 3 }]]) {
    let three = 0, wins = 0, best = 0;
    for (let i = 0; i < N; i++) { let s = 11 + i * 7919; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
      const lv = prepLevel(LEVELS[li], li), S = createSim(lv, gearFrom(up)); let t = 0; const mem = {};
      while (!S.done && t < 300) { if (t >= 2.4) think(S, lv, mem, sk, rnd); S.step(); t += STEP; S.events.length = 0; }
      const saved = Math.round(S.saved() * 100), lost = S.cats.length - S.stats.saved;
      const st = S.lost || !S.done ? 0 : Math.max(1, lv.stars.filter(x => saved >= x).length - lost);
      if (st === 3) three++; if (st > 0) wins++; best = Math.max(best, saved); }
    out.push(`${nm} 3star ${three}/${N} win ${wins}/${N} best ${best}%`); }
  const lv = prepLevel(LEVELS[li], li); console.log(`${Math.floor(li / 10) + 1}-${li % 10 + 1} ${LEVELS[li].name} stars ${lv.stars.join('/')}: ` + out.join(' | ')); }
