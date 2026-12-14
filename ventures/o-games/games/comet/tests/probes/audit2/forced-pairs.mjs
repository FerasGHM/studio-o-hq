// Auditor helper: for one level, per (from planet -> caught planet) hop, how many sampled catches are dead-on-arrival
// (die idle within 10 s AND no launch before death leaves the planet alive). Same BFS sampling as probe-forced-deep.mjs.
const G = process.env.GAME;
const { createState, step, tap, orbitPeriod, DT } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js');
const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
function fly(lv, s) { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); return s; }
const L = +process.argv[2], lv = LEVELS[L - 1];
const seen = new Map(); const queue = [createState(lv)]; const pairs = {};
while (queue.length) {
  const st0 = queue.shift(); const per = Math.ceil(orbitPeriod(lv, st0) / DT) * 2; const s = clone(st0);
  for (let w = 0; w < per; w += 3) {
    for (let k = 0; k < 3 && w; k++) step(lv, s);
    if (s.dead || s.mode !== 'orbit') break;
    const c = clone(s); tap(lv, c); fly(lv, c);
    if (c.dead || c.done || c.k === st0.k) continue;
    const key = st0.k + '->' + c.k; pairs[key] ??= { catches: 0, doa: 0 }; pairs[key].catches++;
    const d = clone(c); let n = 0; while (!d.dead && n++ < 10 / DT) step(lv, d);
    if (d.dead) { let ok = false; const e = clone(c);
      for (let m = 0; m < n; m++) { if (m % 2 === 0) { const f = clone(e); tap(lv, f); fly(lv, f); if (!f.dead && (f.done || f.k !== c.k)) { ok = true; break; } } step(lv, e); if (e.dead) break; }
      if (!ok) pairs[key].doa++; }
    const cnt = seen.get(c.k) || 0;
    if (cnt < 6 && (w % 12 === 0 || cnt === 0)) { seen.set(c.k, cnt + 1); queue.push(c); }
  }
}
console.log(L, lv.name, JSON.stringify(Object.fromEntries(Object.entries(pairs).filter(([k, v]) => v.doa))), 'route', JSON.stringify(lv.route));
