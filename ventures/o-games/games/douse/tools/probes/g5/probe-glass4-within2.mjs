// Auditor probe (gate 4, probe-glass4-within2.mjs): details of glowing heat breaks that came <2 s after the previous one (skill 0.6, district gear).
// Prints the gap, whether both panes are in the same smoke compartment (same room), the second pane's in-sim risk at the
// moment it broke, and whether a second backdraft fired. Usage: node dbg-within2.mjs <gameDir> <N>
import { createRequire } from 'module';
const [dir, N0] = process.argv.slice(2); const N = +N0;
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
let n = 0, same = 0, sameFrame = 0, bd2 = 0; const gaps = [];
for (let li = 0; li < 40; li++) { const dg = LEVELS[li].w + 1;
  for (let i = 0; i < N; i++) { let s = 11 + i * 7919 + li * 31; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const lv = prepLevel(LEVELS[li], li), S = createSim(lv, gearFrom({ pressure: dg, tank: dg, pump: dg, ladder: Math.min(3, dg) }));
    let t = 0, last = null; const mem = {};
    while (!S.done && t < 300) { if (t >= 2.4) think(S, lv, mem, 0.6, rnd);
      const risk = new Map(S.windows.map(w => [w, S.winRisk(w)])); const fl = new Map(S.windows.map(w => [w, w.f + w.side + w.b]));
      S.step(); t += STEP;
      for (const e of S.events) if (e.type === 'glass' && e.by === 'heat') { const w = S.windows.find(w => Math.abs(w.x - e.x) < 1e-6 && Math.abs(w.y - e.y) < 1e-6);
        if (!w || !(risk.get(w) > 0)) continue;
        if (last && S.t - last.t < 2 - 1e-6) { n++; const g = S.t - last.t; gaps.push(g.toFixed(2)); const sm = last.w.b === w.b && last.w.f === w.f; if (sm) same++; if (g < 1e-6) sameFrame++;
          const bd = S.events.some(x => x.type === 'backdraft' && Math.abs(x.x - w.x) < 1e-6 && Math.abs(x.y - w.y) < 1e-6); if (bd) bd2++;
          console.log(`${Math.floor(li / 10) + 1}-${li % 10 + 1} seed${i} t${S.t.toFixed(2)} gap ${g.toFixed(2)} prev b${last.w.b}f${last.w.f}${last.w.side} this b${w.b}f${w.f}${w.side} same floor ${sm} preRisk ${risk.get(w).toFixed(2)} flash ${bd}`); }
        last = { t: S.t, w }; }
      S.events.length = 0; } } }
console.log(`\n<2 s pairs ${n}: same frame ${sameFrame}, same building+floor ${same}, second pane flashed ${bd2}; gaps ${gaps.join(' ')}`);
