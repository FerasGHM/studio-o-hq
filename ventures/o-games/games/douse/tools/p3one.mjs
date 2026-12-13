// Auditor probe (gate 2, pass line 2c): can 3 stars be reached on every call-out by some strategy in >=1 of 10 runs?
// Builder's brain unmodified, bot starts at 2.4 s (control), configs: skill 1 / 0.8 with district gear, skill 1 with max gear.
// Stars use the game's rule (max(1, thresholds met - cats lost) on a win; see scoreOf). Usage: node probe-3star.mjs <gameDir> [N]
import { createRequire } from 'module';
const dir = process.argv[2], N = +(process.argv[3] || 10);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
function play(li, up, skill, seed) {
  let s = seed; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const lv = prepLevel(LEVELS[li]), S = createSim(lv, gearFrom(up)); let t = 0; const mem = {};
  while (!S.done && t < 300) { if (t >= 2.4) think(S, lv, mem, skill, rnd); S.step(); t += STEP; S.events.length = 0; }
  const saved = Math.round(S.saved() * 100), lost = S.cats.length - S.stats.saved;
  return S.lost || !S.done ? 0 : Math.max(1, lv.stars.filter(x => saved >= x).length - lost);
}
const cfgs = [['s1 dist', 1, 'd'], ['s0.8 dist', 0.8, 'd'], ['s1 max', 1, 'm']];
let none = [];
for (const li of (process.env.LI||"15").split(",").map(Number)) {
  const w = LEVELS[li].w, out = [];
  let any = false;
  for (const [nm, sk, g] of cfgs) {
    const up = g === 'd' ? { pressure: w, tank: w, pump: w, ladder: Math.min(3, w) } : { pressure: 3, tank: 3, pump: 3, ladder: 3 };
    let c3 = 0; for (let i = 0; i < N; i++) if (play(li, up, sk, 3 + i * 104729) === 3) c3++;
    if (c3) any = true; out.push(`${nm} ${c3}/${N}`);
  }
  if (!any) none.push(`${Math.floor(li / 10) + 1}-${li % 10 + 1}`);
  console.log(`${Math.floor(li / 10) + 1}-${li % 10 + 1}`.padEnd(6) + LEVELS[li].name.padEnd(16) + out.join('  '));
}
console.log(`\ncall-outs with no 3-star run in any config: ${none.length ? none.join(', ') : 'none'}`);
