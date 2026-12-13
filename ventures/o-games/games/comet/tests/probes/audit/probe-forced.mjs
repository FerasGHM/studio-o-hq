// Auditor probe: after each catch on the routes the bot uses, how long can the player wait before a hazard kills them in orbit
// (sweepers on the ring), and does a window to progress open before that? Samples every launch time from the start planet over
// 2 periods; for each resulting catch (not goal), idles until death (max 10 s).
// Usage: GAME=/path node probe-forced.mjs
const G = process.env.GAME;
const { createState, step, tap, orbitPeriod, DT } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js');
const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
function fly(lv, s) { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); return s; }
LEVELS.forEach((lv, i) => {
  if (!(lv.sweepers || []).length && !(lv.mines || []).some(m => m.path)) return;
  const st0 = createState(lv); const per = Math.ceil(orbitPeriod(lv, st0) / DT) * 2;
  const idle = []; let catches = 0, forced = 0, noWindowBefore = 0;
  const s = clone(st0);
  for (let w = 0; w < per; w += 3) {
    for (let k = 0; k < 3 && w; k++) step(lv, s);
    if (s.dead || s.mode !== 'orbit') break;
    const c = clone(s); tap(lv, c); fly(lv, c);
    if (c.dead || c.done || c.k === st0.k) continue;
    catches++;
    // idle until death
    const d = clone(c); let n = 0; while (!d.dead && n++ < 10 / DT) step(lv, d);
    if (d.dead) {
      forced++; const tDie = n * DT; idle.push(+tDie.toFixed(2));
      // is there any launch before tDie that is not immediately fatal and leaves this planet (any progress)?
      let ok = false; const e = clone(c);
      for (let m = 0; m < n; m++) { if (m % 2 === 0) { const f = clone(e); tap(lv, f); fly(lv, f); if (!f.dead && (f.done || f.k !== c.k)) { ok = true; break; } } step(lv, e); if (e.dead) break; }
      if (!ok) noWindowBefore++;
    }
  }
  idle.sort((a, b) => a - b);
  console.log(JSON.stringify({ level: i + 1, name: lv.name, catchesSampled: catches, killedIfIdle: forced, idleSecondsToDeath: idle.length ? { min: idle[0], median: idle[idle.length >> 1], max: idle[idle.length - 1] } : null, catchesWithNoEscapeBeforeDeath: noWindowBefore }));
});
