// Win rate at N seeds for one call-out across candidate heats (skill 0.6, district gear, Auditor seeds).
// node tools/heatscan.mjs <idx> <h1[:catK],h2[:catK],...> [N]
import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
import { createRequire } from 'module';
const think = createRequire(import.meta.url)('./brain.cjs');
const li = +process.argv[2], hs = process.argv[3].split(','), N = +(process.argv[4] || 30);
for (const hc of hs) {
  const [h, ck] = hc.split(':').map(Number);
  const w = LEVELS[li].w, up = { pressure: w, tank: w, pump: w, ladder: Math.min(3, w) }; let win = 0, s3 = 0;
  for (let i = 0; i < N; i++) {
    let s = 1 + i * 7919; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const L = Object.assign({}, LEVELS[li], ck ? { heat: h, catK: ck } : { heat: h }), lv = prepLevel(L, li), S = createSim(lv, gearFrom(up)); let t = 0; const mem = {};
    while (!S.done && t < 300) { if (t >= 1.5) think(S, lv, mem, 0.6, rnd); S.step(); t += STEP; S.events.length = 0; }
    if (S.done && !S.lost) win++;
  }
  console.log(`${li} heat ${hc} win ${Math.round(100 * win / N)}`);
}
