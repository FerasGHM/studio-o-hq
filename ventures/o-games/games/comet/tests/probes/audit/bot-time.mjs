// Auditor bot (copy of builder bot.mjs) + simSecPerClear: total simulated seconds of all attempts per clear (orbit waits + flights, excludes restarts and menus). GAME, QUANT, SIGMA, SEED, N env.
// Gate probe: difficulty curve from a human-like bot, N runs per level.
// The bot sees every launch window, picks the widest one that still leads to the goal, and aims for its centre.
// Its tap lands with Gaussian timing error (SIGMA ms, default 45, about a casual player's anticipatory timing error).
// It retries the level until it clears (cap 40 attempts) and reports attempts-to-clear and first-try clear rate.
// Usage: node tests/probes/bot.mjs [levelNumber...]   env N=30 SIGMA=45 SEED=1
const G = process.env.GAME; const { createState, step, tap, orbitPeriod, DT } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js'); const Q = +(process.env.QUANT || 1);
const N = +(process.env.N || 30), SIGMA = +(process.env.SIGMA || 45) / 1000 / DT, CAP = 40;
let seed = +(process.env.SEED || 1);
const rnd = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);
const gauss = () => Math.sqrt(-2 * Math.log(rnd() + 1e-12)) * Math.cos(2 * Math.PI * rnd());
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
    const k = (o.dead || (!o.done && o.k === st.k)) ? 'X' : o.done ? 'D' : String(o.k); // a player aims at a planet, not a catch direction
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
let simT = 0, attT = 0;
export function attempt(lv, dbg) {
  let st = createState(lv), hops = 0;
  while (!st.done && hops++ < 25) {
    const memo = new Map();
    const good = windows(lv, st).filter(win => win.key === 'D' || reachable(lv, outcome(lv, st, (win.w0 + win.w1) >> 1), 1, memo, { n: 120 }));
    if (dbg) console.log("hop", hops, "at", st.k, "windows", JSON.stringify(windows(lv, st)), "good", good.length);
    if (!good.length) return false;
    // like a player: weigh how likely each window is to be hit (width vs timing error) by what it gains:
    // finishing > hopping closer to the goal > any other safe hop
    const g = lv.planets[st.goal], dist = k => Math.hypot(lv.planets[k].x - g.x, lv.planets[k].y - g.y), here = dist(st.k);
    const erf = x => { const t = 1 / (1 + 0.3275911 * Math.abs(x)), y = 1 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * Math.exp(-x * x); return x >= 0 ? y : -y; };
    const pHit = w => erf(((w.w1 - w.w0 + 1) / 2) / (Math.max(SIGMA, 0.5) * Math.SQRT2));
    const value = w => pHit(w) * (w.key === 'D' ? 1.5 : dist(+w.key) < here ? 1 : 0.6);
    good.sort((a, b) => value(b) - value(a));
    const win = good[0];
    let w = Math.max(0, Math.round((win.w0 + win.w1) / 2 + gauss() * SIGMA)); w = Math.round(w / Q) * Q; simT += (w + 1) * DT;
    st = outcome(lv, st, w);
    if (st.dead) { attT += st.t; return false; }
  }
  attT += st.t; return st.done;
}
const median = a => { const b = [...a].sort((x, y) => x - y); return b.length % 2 ? b[b.length >> 1] : (b[b.length / 2 - 1] + b[b.length / 2]) / 2; };
if (process.env.DBG) { console.log(attempt(LEVELS[+process.env.DBG - 1], true)); process.exit(0); }
const ids = process.argv.slice(2).map(Number);
LEVELS.forEach((lv, i) => {
  if (ids.length && !ids.includes(i + 1)) return;
  const tries = []; let first = 0; simT = 0; attT = 0;
  for (let r = 0; r < N; r++) { let a = 1; while (!attempt(lv) && a < CAP) a++; tries.push(a); if (a === 1) first++; }
  console.log(JSON.stringify({ level: i + 1, name: lv.name, medianAttempts: median(tries), firstTry: +(first / N).toFixed(2), capped: tries.filter(t => t >= CAP).length, meanAttempts: +(tries.reduce((a, b) => a + b, 0) / N).toFixed(2), p90: [...tries].sort((a, b) => a - b)[Math.floor(N * 0.9)], orbitWaitSecPerClear: +(simT / N).toFixed(1), simSecPerClear: +(attT / N).toFixed(1) }));
});
