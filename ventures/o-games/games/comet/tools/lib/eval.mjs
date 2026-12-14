// Level metrics shared by the campaign builder. The logic mirrors the Auditor's 13 Dec probes
// (audits/2026-12-13-comet-kip-gate/probes): launch windows, maximin route, forced deaths, dead ends, and the human-like bot.
import { createState, step, tap, orbitPeriod, DT, posAt, sweeperPos } from '../../src/sim.js';
// fast clone: the sim only mutates top-level fields and the stars array (lim is replaced, never mutated)
export const clone = s => Object.assign({}, s, { stars: s.stars.slice(), ev: [] });
export const dynamic = lv => (lv.planets.some(p => p.path || p.pulse) || (lv.sweepers || []).length || (lv.mines || []).some(m => m.path));
export function fly(lv, s) { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); return s; }
export function outcome(lv, st, w) { const s = clone(st); for (let i = 0; i < w; i++) { step(lv, s); if (s.dead || s.mode !== 'orbit') return s; } tap(lv, s); return fly(lv, s); }
const keyOf = (s, dyn) => s.dead ? 'X' : s.done ? 'D' : s.k + ':' + s.dir + (dyn ? ':' + Math.round((s.t % 60) * 2) : '');
export function windows(lv, st) {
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
export function maximin(lv, st = createState(lv), depth = 0, budget = { n: 400 }) {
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
export function forced(lv) {
  if (!(lv.sweepers || []).length && !(lv.mines || []).some(m => m.path)) return { minIdle: Infinity, noEscape: 0 };
  // stricter than the Auditor's probe: sample catches on every planet the bot route can reach, not only from the start
  let minIdle = Infinity, noEscape = 0;
  const starts = [createState(lv)];
  const seen = new Set();
  while (starts.length && seen.size < 40) {
    const st0 = starts.shift(); const per = Math.ceil(orbitPeriod(lv, st0) / DT) * 2; const s = clone(st0);
    for (let w = 0; w < per; w += 3) {
      for (let k = 0; k < 3 && w; k++) step(lv, s);
      if (s.dead || s.mode !== 'orbit') break;
      const c = clone(s); tap(lv, c); fly(lv, c);
      if (c.dead || c.done || c.k === st0.k) continue;
      const key = c.k + ':' + Math.round(c.t * 4); if (seen.has(key)) continue; seen.add(key);
      if (seen.size < 40) starts.push(c);
      const d = clone(c); let n = 0; while (!d.dead && n++ < 10 / DT) step(lv, d);
      if (d.dead) {
        minIdle = Math.min(minIdle, n * DT);
        let ok = false; const e = clone(c);
        for (let m = 0; m < n; m++) { if (m % 2 === 0) { const f = clone(e); tap(lv, f); fly(lv, f); if (!f.dead && (f.done || f.k !== c.k)) { ok = true; break; } } step(lv, e); if (e.dead) break; }
        if (!ok) noEscape++;
      }
    }
  }
  return { minIdle, noEscape };
}
// Bot: same decision rule as tests/probes/bot.mjs and the Auditor's bot-audit.mjs; QUANT=2 rounds taps to 60 Hz.
export function makeBot(sigmaMs, seed, quant = 2, fast = false) {
  const SIGMA = sigmaMs / 1000 / DT; let sd = seed >>> 0;
  const rnd = () => ((sd = (sd * 1664525 + 1013904223) >>> 0) / 4294967296);
  const gauss = () => Math.sqrt(-2 * Math.log(rnd() + 1e-12)) * Math.cos(2 * Math.PI * rnd());
  const erf = x => { const t = 1 / (1 + 0.3275911 * Math.abs(x)), y = 1 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * Math.exp(-x * x); return x >= 0 ? y : -y; };
  const shared = new Map(); // fast === 'memo': reuse reachability answers across attempts (screening approximation)
  return function attempt(lv) {
    let st = createState(lv), hops = 0;
    while (!st.done && hops++ < 25) {
      const memo = fast === 'memo' ? shared : new Map();
      const g = lv.planets[st.goal], dist = k => Math.hypot(lv.planets[k].x - g.x, lv.planets[k].y - g.y), here = dist(st.k);
      // fast screening mode: assume any catch on a planet nearer the goal can still finish (exact mode = Auditor's rule)
      let good = windows(lv, st);
      if (fast === true) { const fwd = good.filter(win => win.key === 'D' || dist(+win.key) < here); good = fwd.length ? fwd : good; }
      else good = good.filter(win => win.key === 'D' || reachable(lv, outcome(lv, st, (win.w0 + win.w1) >> 1), 1, memo, { n: 120 }));
      if (!good.length) return { ok: false, t: st.t };
      const pHit = w => erf(((w.w1 - w.w0 + 1) / 2) / (Math.max(SIGMA, 0.5) * Math.SQRT2));
      const value = w => pHit(w) * (w.key === 'D' ? 1.5 : dist(+w.key) < here ? 1 : 0.6);
      good.sort((a, b) => value(b) - value(a));
      const win = good[0];
      let w = Math.max(0, Math.round((win.w0 + win.w1) / 2 + gauss() * SIGMA)); w = Math.round(w / quant) * quant;
      st = outcome(lv, st, w);
      if (st.dead) return { ok: false, t: st.t };
    }
    return { ok: st.done, t: st.t };
  };
}
export function botStats(lv, sigmaMs, n, seed, cap = 40, fast = false) {
  const att = makeBot(sigmaMs, seed, 2, fast); const tries = []; let first = 0, simT = 0;
  for (let r = 0; r < n; r++) { let a = 0, ok = false; while (!ok && a < cap) { a++; const o = att(lv); ok = o.ok; simT += o.t; } tries.push(a); if (a === 1) first++; }
  const b = [...tries].sort((x, y) => x - y);
  return { median: b.length % 2 ? b[b.length >> 1] : (b[b.length / 2 - 1] + b[b.length / 2]) / 2, mean: tries.reduce((x, y) => x + y, 0) / n, first: first / n, capped: tries.filter(t => t >= cap).length, simSec: simT / n };
}

// Narrowest window along the exact-aim (sigma 0) fast-bot route. maximin >= this, so it is a safe screening bound.
export function routeMinWindow(lv) {
  let st = createState(lv), hops = 0, minW = Infinity;
  const g = lv.planets[st.goal], dist = k => Math.hypot(lv.planets[k].x - g.x, lv.planets[k].y - g.y);
  while (!st.done && hops++ < 12) {
    const here = dist(st.k); let good = windows(lv, st);
    const fwd = good.filter(win => win.key === 'D' || dist(+win.key) < here); good = fwd.length ? fwd : good;
    if (!good.length) return 0;
    good.sort((a, b) => (b.w1 - b.w0) * (b.key === 'D' ? 1.5 : 1) - (a.w1 - a.w0) * (a.key === 'D' ? 1.5 : 1));
    const win = good[0]; minW = Math.min(minW, ms(win));
    st = outcome(lv, st, (win.w0 + win.w1) >> 1); if (st.dead) return 0;
  }
  return st.done ? minW : 0;
}

// Stars along the exact-aim route (the widest forward windows), so all 3 are collectable in one clean run.
export function placeStars(lv) {
  let st = createState(lv), hops = 0; const pts = [], route = [];
  const g = lv.planets[st.goal], dist = k => Math.hypot(lv.planets[k].x - g.x, lv.planets[k].y - g.y);
  while (!st.done && hops++ < 12) {
    const here = dist(st.k); let good = windows(lv, st);
    const fwd = good.filter(win => win.key === 'D' || dist(+win.key) < here); good = fwd.length ? fwd : good;
    if (!good.length) return null;
    good.sort((a, b) => (b.w1 - b.w0) * (b.key === 'D' ? 1.5 : 1) - (a.w1 - a.w0) * (a.key === 'D' ? 1.5 : 1));
    const win = good[0], w = (win.w0 + win.w1) >> 1; route.push(w);
    for (let i = 0; i < w; i++) step(lv, st);
    tap(lv, st); const hop = []; let n = 0;
    while (st.mode === 'fly' && !st.dead && n++ < 1200) { step(lv, st); if (st.mode === 'fly' && st.ft > 0.15) hop.push([st.x, st.y, st.t, hops]); }
    if (st.dead) return null;
    pts.push(...hop.slice(0, Math.max(0, hop.length - 8)));
  }
  if (!st.done) return null;
  const safe = ([x, y, t]) => (lv.mines || []).every(m => { const [mx, my] = posAt(m, t); return Math.hypot(x - mx, y - my) > m.r + 26; })
    && (lv.sweepers || []).every(sw => { const [mx, my] = sweeperPos(lv, sw, t); return Math.hypot(x - mx, y - my) > sw.r + 26; })
    && lv.planets.every(p => { const [px, py] = posAt(p, t); return Math.hypot(x - px, y - py) > p.o + 22; })
    && (lv.holes || []).every(h => Math.hypot(x - h.x, y - h.y) > h.r + 30);
  const cand = pts.filter(safe); if (cand.length < 3) return null;
  // one star early, the others spread out (farthest-point sampling)
  const stars = [cand[Math.floor(cand.length * 0.12)]];
  while (stars.length < 3) { let best = null, bd = -1; for (const c of cand) { const d = Math.min(...stars.map(o => Math.hypot(o[0] - c[0], o[1] - c[1]))); if (d > bd) { bd = d; best = c; } } stars.push(best); }
  return { stars: stars.map(p => [Math.round(p[0]), Math.round(p[1])]).sort((a, b) => a[0] - b[0]), route };
}

// Replays a recorded route (waits in sim steps before each tap). Returns the end state.
export function replayRoute(lv, route) {
  const st = createState(lv);
  for (const w of route) { for (let i = 0; i < w; i++) step(lv, st); if (st.dead || st.mode !== 'orbit') return st; tap(lv, st); fly(lv, st); if (st.dead) return st; }
  return st;
}
