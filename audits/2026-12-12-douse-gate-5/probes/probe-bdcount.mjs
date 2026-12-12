// Auditor probe (gate 3): backdraft events per call-out when the builder's brain plays (skill 0.6, district gear),
// N seeds per call-out, split into before and after sim t 10.4 s. Usage: node probe-bdcount.mjs <gameDir> <N>
import { createRequire } from 'module';
const [dir, N0] = process.argv.slice(2); const N = +N0;
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
let tot = 0, early = 0, runsWith = 0, runs = 0; const per = [];
for (let li = 0; li < 40; li++) { const dg = LEVELS[li].w + 1; let n = 0;
  for (let i = 0; i < N; i++) { let s = 3 + i * 7919 + li; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const lv = prepLevel(LEVELS[li], li), S = createSim(lv, gearFrom({ pressure: dg, tank: dg, pump: dg, ladder: Math.min(3, dg) })); let t = 0, k = 0; const mem = {};
    while (!S.done && t < 300) { if (t >= 1.5) think(S, lv, mem, 0.6, rnd); S.step(); t += STEP; for (const e of S.events) if (e.type === 'backdraft') { k++; if (S.t < 10.4) early++; } S.events.length = 0; }
    n += k; tot += k; runs++; if (k) runsWith++; }
  per.push(`${Math.floor(li / 10) + 1}-${li % 10 + 1}:${(n / N).toFixed(1)}`); }
console.log(per.join(' ')); console.log(`backdrafts per run ${(tot / runs).toFixed(2)}; runs with ≥1 backdraft ${runsWith}/${runs}; before t 10.4 s: ${early}`);
