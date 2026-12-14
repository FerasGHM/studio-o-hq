// Auditor helper: replay the deep-forced BFS on one level and print the death cause and geometry for each no-escape catch.
const G = process.env.GAME;
const { createState, step, tap, orbitPeriod, DT, sweeperPos, posAt } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js');
const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
function fly(lv, s) { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); return s; }
const L = +process.argv[2], lv = LEVELS[L - 1];
const seen = new Map(); const queue = [createState(lv)]; let shown = 0;
while (queue.length && shown < 4) {
  const st0 = queue.shift(); const per = Math.ceil(orbitPeriod(lv, st0) / DT) * 2; const s = clone(st0);
  for (let w = 0; w < per; w += 3) {
    for (let k = 0; k < 3 && w; k++) step(lv, s);
    if (s.dead || s.mode !== 'orbit') break;
    const c = clone(s); tap(lv, c); fly(lv, c);
    if (c.dead || c.done || c.k === st0.k) continue;
    const d = clone(c); let n = 0; while (!d.dead && n++ < 10 / DT) step(lv, d);
    if (d.dead && n * DT < 0.5) {
      let ok = false; const e = clone(c);
      for (let m = 0; m < n; m++) { const f = clone(e); tap(lv, f); fly(lv, f); if (!f.dead && (f.done || f.k !== c.k)) { ok = true; break; } step(lv, e); if (e.dead) break; }
      if (!ok && shown++ < 4) console.log(JSON.stringify({ from: st0.k, launchAtT: +s.t.toFixed(2), caughtPlanet: c.k, catchT: +c.t.toFixed(2), dieAfter: +(n * DT).toFixed(2), cause: d.dead, pos: [Math.round(d.x), Math.round(d.y)], sweepers: (lv.sweepers || []).map(sw => ({ p: sw.p, rad: sw.rad, at: sweeperPos(lv, sw, d.t).map(Math.round) })), mines: (lv.mines || []).map(m => posAt(m, d.t).map(Math.round)), planet: lv.planets[c.k] }));
    }
    const cnt = seen.get(c.k) || 0;
    if (cnt < 6 && (w % 12 === 0 || cnt === 0)) { seen.set(c.k, cnt + 1); queue.push(c); }
  }
}
