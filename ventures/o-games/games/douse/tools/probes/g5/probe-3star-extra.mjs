// Auditor probe (gate 2): 3-9 and 4-7 at skill 1, max gear, bot from 2.4 s, 10 seeds. node probe-3star-extra.mjs <gameDir>
import { createRequire } from 'module';
const dir = process.argv[2];
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
for (const li of [28, 36]) for (const sk of [1]) { const r=[];
 for (let i = 0; i < 10; i++) { let s = 5 + i * 7919; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const lv = prepLevel(LEVELS[li]), S = createSim(lv, gearFrom({pressure:3,tank:3,pump:3,ladder:3})); let t = 0; const mem = {};
  while (!S.done && t < 300) { if (t >= 2.4) think(S, lv, mem, sk, rnd); S.step(); t += STEP; S.events.length = 0; }
  r.push(`${S.lost?'L':'W'}${Math.round(S.saved()*100)}% c${S.stats.saved}/${S.cats.length}@${t.toFixed(0)}`); }
 const lv=prepLevel(LEVELS[li]); console.log(li+1, LEVELS[li].name, 'stars', lv.stars, 'limit', lv.limit, r.join(' ')); }
