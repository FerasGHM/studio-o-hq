// Auditor probe: 30 consecutive daily call-outs from 2026-12-08. Bot (skill 0.6, gear 2) result, cats lost before
// the player can act (arrival + 1 s), and the idle (no input) result.
import { createRequire } from 'module';
const dir = process.argv[2];
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { prepLevel, dailyLevel, LEVELS } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
const names = {}; let early = 0, idleWin = 0;
for (let d = 0; d < 30; d++) {
  const date = new Date(Date.UTC(2026, 11, 8 + d)).toISOString().slice(0, 10);
  const L = dailyLevel(date), base = LEVELS.find(x => JSON.stringify(x.buildings) === JSON.stringify(L.buildings));
  names[base.name] = (names[base.name] || 0) + 1;
  const up = { pressure: 2, tank: 2, pump: 2, ladder: 2 };
  let S = createSim(prepLevel(L), gearFrom(up)); S.truck.to = 0; S.truck.x -= 11; for (let i = 0; i < 204; i++) S.step();
  const lostEarly = S.cats.filter(c => c.st === 'lost').length; if (lostEarly) early++;
  let s = 3; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const lv = prepLevel(L); S = createSim(lv, gearFrom(up)); let t = 0; const mem = {};
  while (!S.done && t < 300) { if (t >= 1.5) think(S, lv, mem, 0.6, rnd); S.step(); t += STEP; S.events.length = 0; }
  const saved = Math.round(S.saved() * 100), lost = S.cats.length - S.stats.saved;
  const st = S.lost || !S.done ? 0 : Math.max(1, lv.stars.filter(x => saved >= x).length - lost);
  const I = createSim(prepLevel(L), gearFrom(up)); let ti = 0; while (!I.done && ti < 300) { I.step(); ti += STEP; I.events.length = 0; }
  if (I.done && !I.lost) idleWin++;
  console.log(`${date} base=${base.name.padEnd(15)} w${L.w} bot: ${S.done ? (S.lost ? 'LOST' : 'OUT') : 'TIME'} ${t.toFixed(0)}s ${saved}% stars ${st} cats ${S.stats.saved}/${S.cats.length} | lost before control ${lostEarly} | idle ${I.done ? (I.lost ? 'LOST' : 'OUT') : 'running'} ${ti.toFixed(0)}s`);
}
console.log('\nbase levels used:', JSON.stringify(names), `\ndailies with a cat lost before the player can act: ${early}/30; dailies won with no input: ${idleWin}/30`);
