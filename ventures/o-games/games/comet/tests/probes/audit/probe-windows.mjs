// Auditor probe: launch-window widths along an exact-aim route, every level.
// For each hop the exact-aim player takes (bot logic, sigma 0), report: width of the window it uses (ms),
// widest useful window at that hop (ms), orbit period (ms), and the wait from arriving in orbit to the window opening (ms).
// Usage: GAME=/path/to/comet node probe-windows.mjs
const G = process.env.GAME;
const { createState, step, tap, orbitPeriod, DT } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js');
const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
const dynamic = lv => (lv.planets.some(p => p.path || p.pulse) || (lv.sweepers || []).length || (lv.mines || []).some(m => m.path));
function fly(lv, s) { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); return s; }
function outcome(lv, st, w) { const s = clone(st); for (let i = 0; i < w; i++) { step(lv, s); if (s.dead || s.mode !== 'orbit') return s; } tap(lv, s); return fly(lv, s); }
const keyOf = (s, dyn) => s.dead ? 'X' : s.done ? 'D' : s.k + ':' + s.dir + (dyn ? ':' + Math.round((s.t % 60) * 2) : '');
function windows(lv, st) {
  const dyn = dynamic(lv), per = Math.ceil(orbitPeriod(lv, st) / DT) * (dyn ? 2 : 1);
  const out = []; let cur = null; const s = clone(st);
  for (let w = 0; w < per; w++) {
    if (w) step(lv, s); if (s.dead) break;
    const o = fly(lv, (() => { const c = clone(s); tap(lv, c); return c; })());
    const k = (o.dead || (!o.done && o.k === st.k)) ? 'X' : o.done ? 'D' : String(o.k);
    if (cur && cur.key === k) cur.w1 = w; else { if (cur) out.push(cur); cur = { key: k, w0: w, w1: w }; }
  }
  if (cur) out.push(cur);
  return out.filter(x => x.key !== 'X');
}
function reachable(lv, st, depth, memo, budget) {
  if (budget.n-- <= 0 || depth > 9) return false;
  const k = keyOf(st, dynamic(lv)); if (memo.has(k)) return memo.get(k); memo.set(k, false);
  for (const win of windows(lv, st)) {
    if (win.key === 'D') { memo.set(k, true); return true; }
    const s = outcome(lv, st, (win.w0 + win.w1) >> 1);
    if (!s.dead && reachable(lv, s, depth + 1, memo, budget)) { memo.set(k, true); return true; }
  }
  return false;
}
const ms = w => Math.round((w.w1 - w.w0 + 1) * DT * 1000);
function maximin(lv, st, depth, budget) {
  if (st.done) return Infinity;
  if (depth > 7 || budget.n-- <= 0) return 0;
  let best = 0;
  for (const win of windows(lv, st)) {
    const w = ms(win); if (w <= best) continue;
    if (win.key === 'D') { best = Math.max(best, w); continue; }
    const s = outcome(lv, st, (win.w0 + win.w1) >> 1); if (s.dead) continue;
    if (s.k === st.k) continue;
    best = Math.max(best, Math.min(w, maximin(lv, s, depth + 1, budget)));
  }
  return best;
}
if (process.env.MAXIMIN) { LEVELS.forEach((lv, i) => console.log(JSON.stringify({ level: i + 1, name: lv.name, maximinWindowMs: maximin(lv, createState(lv), 0, { n: 400 }) }))); process.exit(0); }
const rows = [];
LEVELS.forEach((lv, i) => {
  let st = createState(lv), hops = 0; const hopRows = [];
  const g = lv.planets[st.goal], dist = k => Math.hypot(lv.planets[k].x - g.x, lv.planets[k].y - g.y);
  while (!st.done && hops++ < 25) {
    const memo = new Map();
    const good = windows(lv, st).filter(win => win.key === 'D' || reachable(lv, outcome(lv, st, (win.w0 + win.w1) >> 1), 1, memo, { n: 120 }));
    if (!good.length) { hopRows.push({ stuck: true }); break; }
    const here = dist(st.k);
    const value = w => ms(w) * (w.key === 'D' ? 1.5 : dist(+w.key) < here ? 1 : 0.6);
    good.sort((a, b) => value(b) - value(a));
    const win = good[0];
    hopRows.push({ from: st.k, to: win.key, usedMs: ms(win), widestMs: Math.max(...good.map(ms)), periodMs: Math.round(orbitPeriod(lv, st) * 1000), waitMs: Math.round(win.w0 * DT * 1000), dyn: dynamic(lv) });
    st = outcome(lv, st, (win.w0 + win.w1) >> 1);
    if (st.dead) { hopRows.push({ died: true }); break; }
  }
  const used = hopRows.filter(h => h.usedMs).map(h => h.usedMs);
  rows.push({ level: i + 1, world: Math.floor(i / 15) + 1, name: lv.name, cleared: st.done, hops: used.length, minUsedMs: Math.min(...used), sumOfHops: hopRows });
  console.log(JSON.stringify({ level: i + 1, name: lv.name, cleared: st.done, minWindowMs: Math.min(...used), windowsMs: used, periodsMs: hopRows.map(h => h.periodMs), waitsMs: hopRows.map(h => h.waitMs) }));
});
