// Level solver: proves every level can be cleared and all 3 stars collected, and reports how tight the timing is.
// Usage: node tools/solve.mjs [levelNumber...]
import { createState, step, tap, orbitPeriod, DT } from '../src/sim.js';
import { LEVELS } from '../src/levels.js';
import { replayRoute } from './lib/eval.mjs';

const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
const dynamic = lv => (lv.planets.some(p => p.path || p.pulse) || (lv.sweepers || []).length || (lv.mines || []).some(m => m.path));

function fly(lv, s) { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); return s; }

export function solve(lv, { stride = 2, maxDepth = 14, maxNodes = 4000 } = {}) {
  const dyn = dynamic(lv);
  const seen = new Set();
  let best = null, nodes = 0;
  const hopStats = []; // success ratio for each hop on the best path
  const target = (lv.stars || []).length;
  function rec(st, depth, path) {
    if (++nodes > maxNodes || depth > maxDepth || (best && best.stars === target)) return;
    const per = Math.ceil(orbitPeriod(lv, st) / DT) * (dyn ? 3 : 1);
    const outs = new Map();
    let tries = 0, okTries = 0;
    const base = clone(st);
    let wait = clone(base);
    for (let w = 0; w < per; w += stride) {
      if (w > 0) { for (let i = 0; i < stride; i++) step(lv, wait); }
      if (wait.dead) break;
      tries++;
      const s = clone(wait); tap(lv, s); fly(lv, s);
      if (s.dead) continue;
      okTries++;
      const mask = s.stars.map(b => (b ? 1 : 0)).join('');
      const key = s.done ? 'D' + mask : s.k + ':' + s.dir + ':' + mask + (dyn ? ':' + Math.round((s.t % 60) * 3) : '');
      if (!outs.has(key)) outs.set(key, { s, w });
    }
    for (const [key, { s, w }] of outs) {
      const np = [...path, { from: st.k, to: s.k, wait: +(w * DT).toFixed(2), ratio: +(okTries / Math.max(1, tries)).toFixed(2) }];
      const nStars = s.stars.filter(Boolean).length;
      if (s.done) {
        if (!best || nStars > best.stars || (nStars === best.stars && np.length < best.path.length)) best = { stars: nStars, path: np };
        continue;
      }
      const gk = key + (dyn ? '' : '');
      if (seen.has(gk)) continue;
      seen.add(gk);
      rec(s, depth + 1, np);
    }
  }
  rec(createState(lv), 0, []);
  // easiest clear (any stars): ratio of the first hop on the 3-star path tells the opening difficulty
  return { best, nodes };
}

if (process.env.DEADENDS) {
  // every planet a player can stand on must still lead to the goal
  const ids = process.argv.slice(2).map(Number);
  LEVELS.forEach((lv, i) => {
    if (ids.length && !ids.includes(i + 1)) return;
    lv.planets.forEach((p, k) => {
      if (p.goal) return;
      const r = solve({ ...lv, start: k, stars: [] }, { maxNodes: 600 });
      if (!r.best) console.log(i + 1, lv.name, 'DEAD END at planet', k);
    });
  });
  process.exit(0);
}
const want = process.argv.slice(2).map(Number);
let fail = 0;
LEVELS.forEach((lv, i) => {
  if (want.length && !want.includes(i + 1)) return;
  const nStars = (lv.stars || []).length;
  let r = solve(lv);
  // long levels: retry with every tap time (stride 1) and a bigger budget before calling a level bad
  if (!(r.best && r.best.stars === nStars)) r = solve(lv, { stride: 1, maxNodes: 20000, maxDepth: 16 });
  let ok = r.best && r.best.stars === nStars;
  // recorded 3-star route (written by tools/assemble.mjs): replay it in the real sim
  if (!ok && lv.route) { const e = replayRoute(lv, lv.route); if (e.done && e.stars.every(Boolean)) { ok = true; r = { best: { stars: nStars, path: lv.route.map(w => ({ wait: +(w * DT).toFixed(2), ratio: 0 })) }, nodes: r.nodes, viaRoute: true }; } }
  if (!ok) fail++;
  const tight = r.best ? Math.min(...r.best.path.map(p => p.ratio)) : 0;
  console.log(`${String(i + 1).padStart(2)} ${(lv.name || '').padEnd(18)} ${ok ? 'OK ' : 'BAD'} stars ${r.best ? r.best.stars : '-'}/${nStars} hops ${r.best ? r.best.path.length : '-'} tightest ${tight} nodes ${r.nodes}` + (r.viaRoute ? ' (recorded route)' : '') + (process.env.V && r.best ? '\n   ' + JSON.stringify(r.best.path) : ''));
});
if (fail) { console.error(fail + ' level(s) failed'); process.exit(1); }
