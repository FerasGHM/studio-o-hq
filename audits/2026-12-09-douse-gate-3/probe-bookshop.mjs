// Auditor probe (gate 3): why 2-3 Bookshop dropped in probe-curve. Skill 1, no gear vs district gear, bot from 1.5 s
// (probe-curve) vs 2.4 s (control), N seeds; reports wins and the share of losses with a backdraft.
// node probe-bookshop.mjs <gameDir> <N> <1-based call-out>
import { createRequire } from 'module';
const [dir, N0, n0] = process.argv.slice(2); const N = +N0, li = +n0 - 1;
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
const dg = LEVELS[li].w + 1;
for (const [gn, up] of [['nogear', {}], ['dist', { pressure: dg, tank: dg, pump: dg, ladder: Math.min(3, dg) }]]) for (const t0 of [1.5, 2.4]) {
  let wins = 0, bdLoss = 0, bdAll = 0;
  for (let i = 0; i < N; i++) { let s = 1 + i * 104729; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const lv = prepLevel(LEVELS[li]), S = createSim(lv, gearFrom(up)); let t = 0, bd = 0; const mem = {};
    while (!S.done && t < 300) { if (t >= t0) think(S, lv, mem, 1, rnd); S.step(); t += STEP; for (const e of S.events) if (e.type === 'backdraft') bd++; S.events.length = 0; }
    if (S.done && !S.lost) wins++; else if (bd) bdLoss++; if (bd) bdAll++; }
  console.log(`${n0} ${LEVELS[li].name} skill 1 ${gn} bot from ${t0}s: wins ${wins}/${N}, runs with a backdraft ${bdAll}/${N}, losses with a backdraft ${bdLoss}/${N - wins}`); }
