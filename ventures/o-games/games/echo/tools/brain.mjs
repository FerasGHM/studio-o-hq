// Shared bot brain: flies on what it has seen (lit within its memory), never on hidden geometry.
// skill 0..1 sets memory length, position noise, reaction and how cleverly it pings.
import { newRun, start, step, ping, collide, DT, VMAX, progress, ROCK_G, ROCK_VMAX } from '../src/sim.js';
import { STEP, idxOf, distPoly } from '../src/cave.js';

export function makeBrain(S, skill = 0.7, seed = 1, omni = false, human = false) {
  let s = seed >>> 0 || 1; const rnd = () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296);
  const mem = S.fade * (0.75 + 0.5 * skill), noise = (1 - skill) * 16, margin = 17 + (1 - skill) * 6;
  // per-seed temperament so runs with different seeds really differ
  for (let i = (seed % 17) + 3; i > 0; i--) rnd();
  const tj = 0.75 + rnd() * 0.5, pj = (rnd() - 0.5) * 0.1, rj = (rnd() - 0.5) * 0.08;
  const thinkEvery = Math.max(1, Math.round((0.05 + (1 - skill) * 0.08) * tj / DT));
  let target = S.bat.v, tick = 0, lastPing = -9;
  const off = new Map();
  const nz = (key) => { if (!off.has(key)) off.set(key, (rnd() - 0.5) * 2 * noise); return off.get(key); };
  const react = human ? 0.12 + (1 - skill) * 0.2 + rj : 0;
  const known = (lit) => omni || (S.t - lit < mem && lit > -50);
  // what the player has actually registered: a ring touch counts only after the reaction delay
  const SEEN = new Map(); const sv = (key, lit) => { if (S.t - lit >= react) { SEEN.set(key, lit); return lit; } return SEEN.has(key) ? SEEN.get(key) : -99; };
  function danger(u, v) {
    const c = S.cave, k = idxOf(u, c.n);
    let kt = known(sv('t' + k, S.litTop[k])), kb = known(sv('b' + k, S.litBot[k]));
    let d = 0;
    if (kt && v < c.top[k] + nz('t' + k) + margin) d += 100; if (kb && v > c.bot[k] + nz('b' + k) - margin) d += 100;
    if (!kt && !kb) d += 0.4;
    if (skill >= 0.5) for (const r of c.rocks) if (r.state === 'hang' && r.lit > -9 && !known(sv(r, r.lit)) && Math.abs(r.u - u) < r.w / 2 + 30 && v < c.T(r.u) + r.h + margin + 10) d += 50;
    for (const so of c.solids) {
      if (u < so.x0 - margin || u > so.x1 + margin || !known(sv(so, so.lit))) continue;
      if (distPoly(so, u, v + nz('s' + so.cx)) < margin) d += 100;
    }
    for (const r of c.rocks) {
      if (r.state === 'gone' || Math.abs(r.u - u) > r.w / 2 + margin || !known(sv(r, r.lit))) continue;
      const tp = c.T(r.u);
      if (r.state === 'hang') { if (v < tp + r.h + margin) d += 100; continue; }
      // shaking or falling: predict where it will be when the bat gets there
      let ta = (u - S.bat.u) / S.L.speed, y = r.y, vy = r.vy;
      if (r.state === 'shake') { const w = Math.max(0, r.tFall - S.t); if (ta < w) { if (v < tp + r.h + margin) d += 100; continue; } ta -= w; }
      for (let q = 0; q < ta; q += 0.02) { vy = Math.min(ROCK_VMAX, vy + ROCK_G * 0.02); y += vy * 0.02; }
      if (v > tp + y - margin && v < tp + y + r.h + margin) d += 100;
    }
    for (const sp of c.spiders) {
      if (Math.abs(sp.u - u) > margin + 6 || !(omni || S.t - sp.lit < S.fade)) continue;
      const ta = S.t + (u - S.bat.u) / S.L.speed, tp = S.cave.T(sp.u), bt = S.cave.B(sp.u), p = (ta / sp.per + sp.ph) % 1;
      const pv = tp + 34 + (bt - tp - 118) * (0.5 - 0.5 * Math.cos(p * 6.2832));
      if (v < pv + 20 + margin) d += 100;
    }
    return d;
  }
  function think() {
    const b = S.bat, spd = S.L.speed, N = human ? Math.round(16 + 18 * skill) : 34, du = 24, dvMax = VMAX * 0.7 * du / spd, G = 9;
    const vs = []; for (let v = 14; v <= 526; v += G) vs.push(v);
    let cost = vs.map(v => Math.abs(v - b.v) > dvMax * 1.5 ? 1e6 : 0), from = [];
    for (let j = 1; j <= N; j++) {
      const u = b.u + j * du, nc = new Array(vs.length).fill(1e9), fr = new Array(vs.length).fill(0);
      const dg = vs.map(v => danger(u, v)), dm = vs.map(v => danger(u - du / 2, v));
      for (let i = 0; i < vs.length; i++) {
        if (cost[i] >= 1e9) continue;
        const span = Math.ceil(dvMax / G);
        for (let d = -span; d <= span; d++) {
          const q = i + d; if (q < 0 || q >= vs.length) continue;
          let cst = cost[i] + Math.max(dg[q], dm[(i + q) >> 1], dm[q], dm[i]) * (1 + (N - j) / N) + Math.abs(d) * 0.05;
          if (skill > 0.6) for (const m of S.cave.lunas.concat(S.cave.moths)) if (!m.got && Math.abs(m.u - u) < du && Math.abs(m.v - vs[q]) < 20) cst -= (m.luna ? 3 : 1) * skill;
          if (cst < nc[q]) { nc[q] = cst; fr[q] = i; }
        }
      }
      from.push(fr); cost = nc;
    }
    let bi = 0; for (let i = 1; i < vs.length; i++) if (cost[i] < cost[bi] || (cost[i] === cost[bi] && Math.abs(vs[i] - b.v) < Math.abs(vs[bi] - b.v))) bi = i;
    let i = bi; for (let j = from.length - 1; j >= 1; j--) i = from[j][i];
    target = vs[i] + (human ? (rnd() + rnd() + rnd() - 1.5) * (1 - skill) * 18 : 0);
    // Ping when too little of the next 0.7 s is known.
    const look = spd * (0.95 + 0.3 * skill); let unk = 0, tot = 0;
    const bright = (lit) => omni || S.t - lit < S.fade * (0.45 + 0.25 * skill);
    for (let u = b.u + 30; u < b.u + look; u += STEP * 2) { const k = idxOf(u, S.cave.n); tot++; if (!bright(S.litTop[k]) || !bright(S.litBot[k])) unk++; }
    if (skill >= 0.4) for (const so of S.cave.solids) if (so.kind === 'island' && known(sv(so, so.lit)) && so.x0 > b.u - 50 && so.x0 - b.u < 420) { const k = idxOf(so.x0 + Math.min(440, (so.x1 - so.x0) * 0.4), S.cave.n); if (!known(sv('t' + k, S.litTop[k])) || !known(sv('b' + k, S.litBot[k]))) unk = tot; }
    const need = unk / Math.max(1, tot) > (0.25 + 0.3 * (1 - skill) + pj);
    let rockRisk = false;
    const ringOut = S.rings.some(R => R.src === 'bat' && R.r < 480);
    if (need && S.charges >= 1 && S.t - lastPing > 0.25 && !rockRisk && !ringOut) { lastPing = S.t; return true; }
    return false;
  }
  return {
    act() {
      let p = false;
      if (tick++ % thinkEvery === 0) p = think();
      return { input: { target }, ping: p };
    },
  };
}

export function playLevel(L, { skill = 0.7, idle = false, seed = 1, maxT = 120, omni = false, human = false } = {}) {
  const S = newRun(L); start(S);
  const br = makeBrain(S, skill, seed, omni, human);
  while (!S.done && S.t < maxT) {
    if (idle) step(S, null);
    else { const a = br.act(); if (a.ping) ping(S); step(S, a.input); }
    S.events.length = 0;
  }
  return { result: S.done || 'timeout', pct: Math.floor(progress(S) * 100), pings: S.pingsUsed, t: +S.t.toFixed(1), lunas: S.lunasGot, what: S.lastHit || null, u: Math.round(S.bat.u) };
}
