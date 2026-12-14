// Auditor probe (gate 2): like probe-forced.mjs, but explores catches on EVERY planet reachable by any launch (BFS, all hops),
// not only the first hop, and on every level (not only those with sweepers/moving mines).
// For each catch: idle until death (max 10 s); if it dies, is there a launch before death that leaves the planet alive?
// Usage: GAME=/path node probe-forced-deep.mjs
const G = process.env.GAME;
const { createState, step, tap, orbitPeriod, DT } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js');
const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
function fly(lv, s) { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); return s; }
const PER_PLANET = +(process.env.PER || 6);
const only = process.argv.slice(2).map(Number);
LEVELS.forEach((lv, i) => {
  if (only.length && !only.includes(i + 1)) return;
  const seen = new Map(); // planet -> count of expanded states
  const queue = [createState(lv)]; let catches = 0, forced = 0, noEsc = 0; const idle = []; const bad = [];
  while (queue.length) {
    const st0 = queue.shift(); const per = Math.ceil(orbitPeriod(lv, st0) / DT) * 2;
    const s = clone(st0);
    for (let w = 0; w < per; w += 3) {
      for (let k = 0; k < 3 && w; k++) step(lv, s);
      if (s.dead || s.mode !== 'orbit') break;
      const c = clone(s); tap(lv, c); fly(lv, c);
      if (c.dead || c.done || c.k === st0.k) continue;
      catches++;
      const d = clone(c); let n = 0; while (!d.dead && n++ < 10 / DT) step(lv, d);
      if (d.dead) {
        forced++; idle.push(+(n * DT).toFixed(2));
        let ok = false; const e = clone(c);
        for (let m = 0; m < n; m++) { if (m % 2 === 0) { const f = clone(e); tap(lv, f); fly(lv, f); if (!f.dead && (f.done || f.k !== c.k)) { ok = true; break; } } step(lv, e); if (e.dead) break; }
        if (!ok) { noEsc++; bad.push({ planet: c.k, t: +c.t.toFixed(2), die: +(n * DT).toFixed(2) }); }
      }
      const cnt = seen.get(c.k) || 0;
      if (cnt < PER_PLANET && (w % 12 === 0 || cnt === 0)) { seen.set(c.k, cnt + 1); queue.push(c); }
    }
  }
  idle.sort((a, b) => a - b);
  console.log(JSON.stringify({ level: i + 1, name: lv.name, planetsReached: seen.size, catchesSampled: catches, killedIfIdle: forced, idleSecondsToDeath: idle.length ? { min: idle[0], median: idle[idle.length >> 1] } : null, catchesWithNoEscapeBeforeDeath: noEsc, bad: bad.slice(0, 3) }));
});
