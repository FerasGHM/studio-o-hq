// Auditor trace (gate 3): event log and controls for 2-3 Bookshop, skill 1 no gear, bot from 1.5 s, seed 1.
import { createRequire } from 'module';
const [dir, t0s] = process.argv.slice(2); const t0 = +(t0s || 1.5);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
let s = 1; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
const lv = prepLevel(LEVELS[12]), S = createSim(lv, gearFrom({})); let t = 0; const mem = {}; let lastC = '';
while (!S.done && t < 40) { if (t >= t0) think(S, lv, mem, 1, rnd);
  const c = `drive=${S.ctl.drive} goto=${S.ctl.goto == null ? '-' : S.ctl.goto.toFixed(1)} spray=${S.ctl.spray} truck.to=${S.truck.to} spot=${S.truck.spot}`; if (c !== lastC && t < 15) { console.log(`t${S.t.toFixed(2)} ctl ${c}`); lastC = c; }
  S.step(); t += STEP;
  for (const e of S.events) if (!/splash|steam|spatter|drip/.test(e.type)) console.log(`t${S.t.toFixed(2)} ${e.type}${e.by ? ' by ' + e.by : ''}${e.x != null ? ' x' + e.x.toFixed(1) + ' y' + (e.y || 0).toFixed(1) : ''}`);
  S.events.length = 0; }
console.log('end', S.done ? (S.lost ? 'LOST' : 'OUT') : 'running', S.t.toFixed(1), Math.round(S.saved() * 100) + '%');
