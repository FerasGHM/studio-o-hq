// Re-place stars on levels whose stars are not all collectable in one run.
// Takes the longest-hop clear path found by search and puts one star mid-flight on three different hops.
// Usage: node tools/stars.mjs [--write] levelNumbers...
import { readFileSync, writeFileSync } from 'fs';
import { createState, step, tap, orbitPeriod, DT, posAt, sweeperPos } from '../src/sim.js';
import { LEVELS } from '../src/levels.js';
const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
const dynamic = lv => lv.planets.some(p => p.path || p.pulse) || (lv.sweepers || []).length || (lv.mines || []).some(m => m.path);
function paths(lv, maxNodes = 2500) {
  const done = []; let nodes = 0; const seen = new Set(); const dyn = dynamic(lv);
  (function rec(st, waits, visited) {
    if (++nodes > maxNodes || waits.length > 10) return;
    const per = Math.ceil(orbitPeriod(lv, st) / DT) * (dyn ? 3 : 1); let wait = clone(st); const outs = new Map();
    for (let w = 0; w < per; w += 2) { if (w) { step(lv, wait); step(lv, wait); } if (wait.dead) break;
      const s = clone(wait); tap(lv, s); let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); if (s.dead) continue;
      const key = s.done ? 'D' : s.k + '/' + s.dir + (dyn ? ':' + Math.round(s.t * 3) : '');
      if (!outs.has(key)) outs.set(key, { s, w, ws: [] }); outs.get(key).ws.push(w); }
    for (const [key, o] of outs) {
      // use the middle of the window of taps that lead to the same planet: most forgiving line
      const ws = o.ws, mid = ws[Math.floor(ws.length / 2)];
      const s = clone(st); for (let i = 0; i < mid; i++) step(lv, s); tap(lv, s); { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); }
      if (s.dead || (s.done ? 'D' : s.k + '/' + s.dir) !== key.split(':')[0]) continue;
      const nw = [...waits, { w: mid, win: ws.length }];
      if (s.done) { done.push(nw); continue; }
      if (visited.includes(s.k) && !dyn) continue;
      if (seen.has(key + ':' + waits.length)) continue; seen.add(key + ':' + waits.length);
      rec(s, nw, [...visited, s.k]);
    }
  })(createState(lv), [], [lv.start || 0]);
  return done;
}
function replay(lv, waits) { const s = createState(lv); const hops = []; for (const { w } of waits) { for (let i = 0; i < w; i++) step(lv, s); tap(lv, s); const tr = []; let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) { step(lv, s); if (s.mode === 'fly') tr.push([s.x, s.y, s.t]); } hops.push(tr); } return { s, hops }; }
const args = process.argv.slice(2); const write = args.includes('--write');
let src = readFileSync('src/levels.js', 'utf8');
for (const i of args.filter(a => a !== '--write').map(Number)) {
  const lv = LEVELS[i - 1]; const all = paths(lv); if (process.env.D) console.log(all.map(a => a.length).join(","));
  if (!all.length) { console.log(i, lv.name, 'NO PATH'); continue; }
  // prefer most hops, then widest windows
  const ideal = lv.planets.length - 1;
  all.sort((a, b) => Math.abs(a.length - ideal) - Math.abs(b.length - ideal) || Math.min(...b.map(x => x.win)) - Math.min(...a.map(x => x.win)));
  // feature the level's mechanic: prefer routes that warp or bend close to a black hole
  const feat = w => { const { s, hops } = replay(lv, w); if (!s.done) return -1e9; let sc = 0;
    if ((lv.worms || []).length) sc += hops.some(tr => tr.some((pt, k) => k && Math.hypot(pt[0] - tr[k - 1][0], pt[1] - tr[k - 1][1]) > 40)) ? 100 : 0;
    for (const h of lv.holes || []) { const md = Math.min(...hops.flat().map(pt => Math.hypot(pt[0] - h.x, pt[1] - h.y))); sc += Math.max(0, 100 - md / 2); }
    return sc - Math.abs(w.length - (lv.planets.length - 1)) * 10; };
  if ((lv.worms || []).length || (lv.holes || []).length) { const top = all.slice(0, 40).map(w => [feat(w), w]).sort((a, b) => b[0] - a[0]); all[0] = top[0][1]; }
  const waits = all[0]; const { s, hops } = replay(lv, waits);
  if (process.env.ROUTE) { console.log(JSON.stringify({ level: i, waits: waits.map(x => x.w), stars: s.stars })); continue; }
  if (!s.done) { console.log(i, lv.name, 'replay failed'); continue; }
  const safe = ([x, y, t]) => (lv.mines || []).every(m => { const [mx, my] = posAt(m, t); return Math.hypot(x - mx, y - my) > m.r + 26; })
    && (lv.sweepers || []).every(sw => { const [mx, my] = sweeperPos(lv, sw, t); return Math.hypot(x - mx, y - my) > sw.r + 26; })
    && lv.planets.every(p => { const [px, py] = posAt(p, t); return Math.hypot(x - px, y - py) > p.o + 22; });
  // spread stars along the route: start mid first hop, then farthest-point sampling over safe route points
  const pts = hops.flat().filter(safe);
  const h0 = hops[0].filter(safe);
  let stars = [h0.length ? h0[Math.floor(h0.length / 2)] : pts[Math.floor(pts.length / 3)]];
  while (stars.length < 3 && pts.length) {
    let best = null, bd = -1;
    for (const c of pts) { const d = Math.min(...stars.map(o => Math.hypot(o[0] - c[0], o[1] - c[1]))); if (d > bd) { bd = d; best = c; } }
    stars.push(best);
  }
  stars = stars.map(p => [Math.round(p[0]), Math.round(p[1])]);
  console.log(i, lv.name, 'hops', waits.length, 'windows', waits.map(x => x.win).join(','), 'stars', JSON.stringify(stars));
  if (write) {
    const re = new RegExp(`(\\{ name: '${lv.name.replace(/'/g, "\\'")}'[^\\n]*?stars: )\\[\\[[^\\n]*?\\]\\]`);
    if (!re.test(src)) console.log('  could not patch'); else src = src.replace(re, `$1${JSON.stringify(stars).replace(/,/g, ', ')}`);
  }
}
if (write) writeFileSync('src/levels.js', src);
