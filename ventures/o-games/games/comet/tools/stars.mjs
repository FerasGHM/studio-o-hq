// Suggest star positions for levels whose stars are not all reachable.
// Replays the longest-hop clear path found by search and places missing stars on its flight segments.
import { createState, step, tap, orbitPeriod, DT, posAt, sweeperPos } from '../src/sim.js';
import { LEVELS } from '../src/levels.js';
const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
function fly(lv, s, trace) { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) { step(lv, s); if (trace && s.mode === 'fly') trace.push([s.x, s.y, s.t]); } return s; }
function paths(lv, maxNodes = 1500) {
  const done = []; let nodes = 0; const seen = new Set();
  const dyn = lv.planets.some(p => p.path || p.pulse) || (lv.sweepers || []).length || (lv.mines || []).some(m => m.path);
  (function rec(st, waits) {
    if (++nodes > maxNodes || waits.length > 12) return;
    const per = Math.ceil(orbitPeriod(lv, st) / DT); let wait = clone(st);
    const outs = new Map();
    for (let w = 0; w < per; w += 2) { if (w) { step(lv, wait); step(lv, wait); } if (wait.dead) break;
      const s = clone(wait); tap(lv, s); fly(lv, s); if (s.dead) continue;
      const key = s.done ? 'D' + s.k : s.k + (dyn ? ':' + Math.round(s.t * 3) : '');
      if (!outs.has(key)) outs.set(key, { s, w }); }
    for (const [key, { s, w }] of outs) { const nw = [...waits, w]; if (s.done) { done.push(nw); continue; } if (seen.has(key)) continue; seen.add(key); rec(s, nw); }
  })(createState(lv), []);
  return done;
}
function replay(lv, waits) { const s = createState(lv); const tr = []; for (const w of waits) { for (let i = 0; i < w; i++) step(lv, s); tap(lv, s); fly(lv, s, tr); } return { s, tr }; }
const want = process.argv.slice(2).map(Number);
for (const i of want) {
  const lv = LEVELS[i - 1]; const all = paths(lv);
  all.sort((a, b) => b.length - a.length);
  const waits = all[0]; const { s, tr } = replay(lv, waits);
  const keep = (lv.stars || []).filter((_, j) => s.stars[j]);
  const hazardFree = ([x, y, t]) => (lv.mines || []).every(m => { const [mx, my] = posAt(m, t); return Math.hypot(x - mx, y - my) > m.r + 30; }) && (lv.sweepers || []).every(sw => { const [mx, my] = sweeperPos(lv, sw, t); return Math.hypot(x - mx, y - my) > sw.r + 30; }) && lv.planets.every(p => { const [px, py] = posAt(p, t); const d = Math.hypot(x - px, y - py); return d > p.o + 12; });
  const cands = tr.filter(hazardFree);
  const out = keep.map(k => [...k]);
  while (out.length < 3 && cands.length) {
    let best = null, bd = -1;
    for (const c of cands) { const d = Math.min(...out.map(o => Math.hypot(o[0] - c[0], o[1] - c[1])), 1e9); if (d > bd) { bd = d; best = c; } }
    out.push([Math.round(best[0]), Math.round(best[1])]);
  }
  console.log(i, lv.name, 'hops', waits.length, 'paths', all.length, 'stars:', JSON.stringify(out));
}
