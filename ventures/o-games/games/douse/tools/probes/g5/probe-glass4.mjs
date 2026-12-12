// Auditor probe (gate 4): checks the gate-4 glass rules in bot play (builder's brain, district gear, bot from 2.4 s).
// For every glowing (winRisk>0) window that gives from heat: was its building parked in front of for >=8 s, was sim t >10.4,
// was it >=2 s after the previous glowing heat break, and did it show the 'failing' flag first (and for how long)?
// Also counts 'failing' frames on intact glass that is no longer losing heat (stale warning), backdrafts by cause,
// and pairs of backdrafts within 2 s. Usage: node probe-glass4.mjs <gameDir> <N> <skill>
import { createRequire } from 'module';
const [dir, N0, sk] = process.argv.slice(2); const N = +N0, skill = +sk;
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
const R = { heatRisky: 0, beforeWatch8: 0, before104: 0, within2: 0, noWarn: 0, leads: [], heatPlain: 0, bdHeat: 0, bdPlayer: 0, bdPair: 0, staleFrames: 0, failFrames: 0, staleRuns: 0, runs: 0, wins: 0 };
const per = [];
for (let li = 0; li < 40; li++) { const dg = LEVELS[li].w + 1; let rowBd = 0, rowStale = 0;
  for (let i = 0; i < N; i++) { let s = 11 + i * 7919 + li * 31; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const lv = prepLevel(LEVELS[li], li), S = createSim(lv, gearFrom({ pressure: dg, tank: dg, pump: dg, ladder: Math.min(3, dg) }));
    let t = 0, lastRisky = -99, lastBd = -99, stale = 0; const mem = {}, failSince = new Map(), coolSince = new Map();
    while (!S.done && t < 300) {
      if (t >= 2.4) think(S, lv, mem, skill, rnd);
      const risk = new Map(S.windows.map(w => [w, S.winRisk(w)]));
      S.step(); t += STEP;
      for (const e of S.events) {
        if (e.type === 'glass' && e.by === 'heat') { const w = S.windows.find(w => Math.abs(w.x - e.x) < 1e-6 && Math.abs(w.y - e.y) < 1e-6);
          if (w && risk.get(w) > 0) { R.heatRisky++; const wa = S.watch[w.b];
            if (wa == null || S.t < wa + 8 - 1e-6) R.beforeWatch8++; if (S.t < 10.4 - 1e-6) R.before104++; if (S.t - lastRisky < 2 - 1e-6) R.within2++; lastRisky = S.t;
            if (failSince.has(w)) R.leads.push(S.t - failSince.get(w)); else R.noWarn++; } else R.heatPlain++; }
        if (e.type === 'backdraft') { rowBd++; const g = S.events.find(x => x.type === 'glass' && Math.abs(x.x - e.x) < 1e-6 && Math.abs(x.y - e.y) < 1e-6); if (g && g.by === 'heat') R.bdHeat++; else R.bdPlayer++; if (S.t - lastBd < 2) R.bdPair++; lastBd = S.t; }
      }
      S.events.length = 0;
      for (const w of S.windows) { if (w.open) { failSince.delete(w); continue; }
        if (w.failing) { R.failFrames++; if (!failSince.has(w)) failSince.set(w, S.t);
          // stale: flag on, glass intact, room no longer hot enough to damage it (h<=0.85) for >1 s
          if (w.hot <= 0.85) { if (!coolSince.has(w)) coolSince.set(w, S.t); if (S.t - coolSince.get(w) > 1) { R.staleFrames++; stale++; } } else coolSince.delete(w); } }
    }
    R.runs++; if (S.done && !S.lost) R.wins++; if (stale) { R.staleRuns++; rowStale++; } }
  per.push(`${Math.floor(li / 10) + 1}-${li % 10 + 1}:bd${(rowBd / N).toFixed(1)}${rowStale ? `/stale${rowStale}` : ''}`); }
const L = R.leads.sort((a, b) => a - b), q = p => L.length ? L[Math.floor(p * (L.length - 1))].toFixed(2) : '-';
console.log(`warning lead under 1 s: ${L.filter(x => x < 1).length}/${L.length}, under 2 s: ${L.filter(x => x < 2).length}/${L.length}`); console.log(per.join(' '));
console.log(`skill ${skill}, district gear, N=${N} x 40 = ${R.runs} runs, wins ${R.wins}`);
console.log(`glowing windows that gave from heat: ${R.heatRisky}; before building watched 8 s: ${R.beforeWatch8}; before t 10.4: ${R.before104}; within 2 s of the previous: ${R.within2}`);
console.log(`  warned first ('failing' frame shown): ${R.heatRisky - R.noWarn}/${R.heatRisky}; warning lead s: min ${q(0)} p10 ${q(0.1)} median ${q(0.5)} p90 ${q(0.9)}`);
console.log(`non-glowing windows that gave from heat: ${R.heatPlain}`);
console.log(`backdrafts: ${R.bdHeat + R.bdPlayer} (${((R.bdHeat + R.bdPlayer) / R.runs).toFixed(2)}/run): from heat-failed glass ${R.bdHeat}, from glass the crew broke ${R.bdPlayer}; second backdraft within 2 s of another: ${R.bdPair}`);
console.log(`stale 'failing' warnings (flag on intact glass whose room has been below the damage line >1 s): ${R.staleFrames} frames, in ${R.staleRuns}/${R.runs} runs; all failing frames ${R.failFrames}`);
