// Deterministic flight sim. Fixed step; no rendering, no DOM. Used by the game, the bots and the tests.
import { buildCave, STEP, ACROSS, BAT_R, lerp, distPoly, poly, idxOf } from './cave.js';

export const ROCK_G = 2400, ROCK_VMAX = 900, ROCK_DELAY = 0.22, ROCK_SAFE = 230;
export const DT = 1 / 120, VMAX = 440, RING_SPEED = 950;

// Brightness a wall column shows now (same curve as the renderer).
function shown(S, lit, str) { const a = S.t - lit; let v = a < 0 ? 0 : Math.max(0, 1 - a / S.fade); return v * v * (3 - 2 * v) * str; }

export function newRun(L, opts = {}) {
  const cave = buildCave(L);
  const n = cave.n;
  const v0 = (cave.top[idxOf(260, n)] + cave.bot[idxOf(260, n)]) / 2;
  return {
    L, cave, t: 0, started: false, done: null,
    bat: { u: 260, v: v0, vv: 0, flap: 0, alive: true, inv: 0, pingPose: 0 },
    litTop: new Float64Array(n).fill(-99), litBot: new Float64Array(n).fill(-99), strTop: new Float32Array(n), strBot: new Float32Array(n), byTop: new Float64Array(n).fill(-99), byBot: new Float64Array(n).fill(-99),
    rings: [], charges: L.charges || 3, maxCharges: L.charges || 3, pingsUsed: 0,
    mothsGot: 0, lunasGot: 0, events: [], deathU: 0, revived: false,
    fade: L.fade, regen: L.regen,
  };
}

export function start(S) { if (S.started) return; S.started = true; S.t = 0; fireRing(S, S.bat.u, S.bat.v, 'bat', L_R(S)); S.events.push({ type: 'ping', free: true }); }
const L_R = S => S.L.pingR || 720;

function fireRing(S, u, v, src, max, delay = 0, strength = 1) {
  S.rings.push({ u, v, r: -delay * RING_SPEED, t0: S.t + delay, max, src, strength, acc: 0, accU: 0, accV: 0 });
}

export function ping(S) {
  if (!S.started || S.done) return false;
  if (S.charges < 1) { S.events.push({ type: 'empty' }); return false; }
  S.charges -= 1; S.pingsUsed++; S.bat.pingPose = 0.35;
  fireRing(S, S.bat.u, S.bat.v, 'bat', L_R(S));
  S.events.push({ type: 'ping' });
  return true;
}

// input: { target: v } or { axis: -1..1 }
export function step(S, input) {
  if (!S.started || S.done) return;
  const dt = DT, b = S.bat, L = S.L, c = S.cave;
  S.t += dt;
  const spd = L.speed * Math.min(1, 0.45 + S.t / 0.9);
  b.u += spd * dt; b.flap += dt * (12 + spd / 60);
  if (input && input.target != null) b.vv += ((input.target - b.v) * 10 - b.vv) * Math.min(1, dt * 12);
  else { const a = input ? input.axis || 0 : 0; b.vv += (a * 380 - b.vv) * Math.min(1, dt * 9); }
  b.vv = Math.max(-VMAX, Math.min(VMAX, b.vv));
  b.v = Math.max(4, Math.min(ACROSS - 4, b.v + b.vv * dt));
  b.inv = Math.max(0, b.inv - dt); b.pingPose = Math.max(0, b.pingPose - dt);
  S.charges = Math.min(S.maxCharges, S.charges + dt / S.regen);

  // Rings: reveal what they touch.
  for (const R of S.rings) {
    if (S.t < R.t0) continue;
    const r0 = Math.max(0, R.r); R.r = (S.t - R.t0) * RING_SPEED; const rr = R.r;
    if (rr <= 0) continue;
    let nNew = 0, su = 0, sv = 0;
    const k0 = idxOf(R.u - rr, c.n), k1 = idxOf(R.u + rr, c.n);
    for (let k = k0; k <= k1; k++) {
      const x = k * STEP, dx = x - R.u, dx2 = dx * dx, r2 = rr * rr, I = Math.min(1, 2.2 * (1 - rr / R.max)) * Math.min(1, R.strength + 0.3);
      if (S.byTop[k] < R.t0) { const dy = c.top[k] - R.v; if (dx2 + dy * dy <= r2) { S.byTop[k] = R.t0; if (I >= shown(S, S.litTop[k], S.strTop[k])) { S.litTop[k] = S.t; S.strTop[k] = I; } nNew++; su += x; sv += c.top[k]; } }
      if (S.byBot[k] < R.t0) { const dy = c.bot[k] - R.v; if (dx2 + dy * dy <= r2) { S.byBot[k] = R.t0; if (I >= shown(S, S.litBot[k], S.strBot[k])) { S.litBot[k] = S.t; S.strBot[k] = I; } nNew++; su += x; sv += c.bot[k]; } }
    }
    for (const s of c.solids) {
      if ((s.by || -99) >= R.t0 || s.x1 < R.u - rr || s.x0 > R.u + rr) continue;
      if (distPoly(s, R.u, R.v) <= rr) {
        s.lit = S.t; s.by = R.t0; nNew += 3; su += s.cx * 3; sv += s.cy * 3;
        if (s.kind === 'crystal' && S.t - s.ring > 1.4) { s.ring = S.t; fireRing(S, s.tipU, s.tipV, 'crystal', L.crystalR || 560, 0.07, 0.8); S.events.push({ type: 'crystal', u: s.cx, v: s.cy }); }
      }
    }
    for (const k of c.rocks) {
      if ((k.by || -99) >= R.t0 || k.state === 'gone') continue;
      const tp = c.T(k.u), tipV = tp + k.y + k.h;
      if (Math.hypot(k.u - R.u, Math.max(tp + k.y, Math.min(tipV, R.v)) - R.v) <= rr) {
        k.lit = S.t; k.by = R.t0; nNew += 2; su += k.u * 2; sv += tipV * 2;
        if (k.state === 'hang' && R.src !== 'drip' && R.src !== 'shatter' && k.u - S.bat.u >= ROCK_SAFE) { k.state = 'shake'; k.tFall = S.t + ROCK_DELAY; S.events.push({ type: 'crack', u: k.u, v: tp }); }
      }
    }
    for (const sp of c.spiders) {
      if ((sp.by || -99) >= R.t0) continue;
      const tp = c.T(sp.u), cy = Math.max(tp, Math.min(sp.v, R.v));
      if (Math.hypot(sp.u - R.u, cy - R.v) <= rr) { if (!sp.heard && R.src === 'bat') { sp.heard = 1; S.events.push({ type: 'spider', u: sp.u, v: sp.v }); } sp.lit = S.t; sp.by = R.t0; nNew += 2; su += sp.u * 2; sv += sp.v * 2; }
    }
    if (nNew) { R.acc += nNew; R.accU += su; R.accV += sv; }
    R.age = (R.age || 0) + dt;
    if (R.acc > 0 && (R.age >= 0.045 || rr >= R.max)) {
      S.events.push({ type: 'echo', n: R.acc, u: R.accU / R.acc, v: R.accV / R.acc, d: rr, src: R.src, strength: R.strength });
      R.acc = 0; R.accU = 0; R.accV = 0; R.age = 0;
    }
  }
  S.rings = S.rings.filter(R => R.r < R.max);

  // Drips: each drop lands with a small ripple that lights the floor around it.
  for (const d of c.drips) {
    d.t += dt;
    if (d.t >= d.per) { d.t -= d.per; if (Math.abs(d.u - b.u) < 1400) { fireRing(S, d.u, c.B(d.u) - 4, 'drip', 150, 0, 0.45); S.events.push({ type: 'drip', u: d.u, v: c.B(d.u) }); } }
  }
  // Falling stalactites.
  for (const k of c.rocks) {
    if (k.state === 'shake' && S.t >= k.tFall) { k.state = 'fall'; k.vy = 0; S.events.push({ type: 'fall', u: k.u }); }
    if (k.state === 'fall') {
      k.vy = Math.min(ROCK_VMAX, k.vy + ROCK_G * dt); k.y += k.vy * dt; k.lit = S.t;
      const tp = c.T(k.u), bt = c.B(k.u);
      if (tp + k.y + k.h >= bt - 4) {
        k.state = 'gone';
        const w = k.w * 1.3, h = 20, pts = [];
        for (let i = 0; i <= 6; i++) { const f = i / 6, s = 1 - Math.abs(f - 0.5) * 2; pts.push([k.u - w / 2 + w * f, bt + 18 - (h + 18) * Math.pow(s, 0.7)]); }
        const s = poly(pts, 'rubble'); s.lit = S.t; c.solids.push(s);
        fireRing(S, k.u, bt - 10, 'shatter', 260, 0, 0.6);
        S.events.push({ type: 'shatter', u: k.u, v: bt });
      }
    }
  }
  for (const sp of c.spiders) {
    const tp = c.T(sp.u), bt = c.B(sp.u), p = (S.t / sp.per + sp.ph) % 1;
    sp.v = tp + 34 + (bt - tp - 118) * (0.5 - 0.5 * Math.cos(p * 6.2832));
  }

  // Moths.
  for (const m of c.moths.concat(c.lunas)) {
    if (m.got) continue;
    const mv = m.v + Math.sin(S.t * 3 + m.ph) * 7;
    if (Math.abs(m.u - b.u) < 24 && Math.hypot(m.u - b.u, mv - b.v) < 24) {
      m.got = true; S.charges = Math.min(S.maxCharges, S.charges + 1);
      if (m.luna) S.lunasGot++; else S.mothsGot++;
      S.events.push({ type: m.luna ? 'luna' : 'moth', u: m.u, v: mv });
    }
  }

  // Collisions.
  if (b.inv <= 0) {
    const hit = collide(S);
    if (hit) { die(S, hit); return; }
  }
  if (b.u >= c.len) { S.done = 'won'; S.events.push({ type: 'win' }); }
}

export function collide(S, u = S.bat.u, v = S.bat.v, r = BAT_R) {
  const c = S.cave;
  if (v - r < c.T(u)) return { what: 'wall', u, v: c.T(u) };
  if (v + r > c.B(u)) return { what: 'wall', u, v: c.B(u) };
  for (const s of c.solids) {
    if (u < s.x0 - r || u > s.x1 + r || v < s.y0 - r || v > s.y1 + r) continue;
    if (distPoly(s, u, v) < r) return { what: s.kind, u, v };
  }
  for (const k of c.rocks) {
    if (k.state === 'gone' || Math.abs(k.u - u) > k.w / 2 + r) continue;
    const tp = c.T(k.u), y0 = tp + k.y - (k.state === 'fall' ? 0 : 30), y1 = tp + k.y + k.h;
    const along = 1 - Math.abs(k.u - u) / (k.w / 2 + r); // triangle: narrower towards the tip
    if (v + r > y0 && v - r < y0 + (y1 - y0) * Math.min(1, along * 1.1)) return { what: 'rock', u, v };
  }
  for (const sp of c.spiders) {
    if (Math.abs(sp.u - u) > r + 12) continue;
    if (Math.hypot(sp.u - u, sp.v - v) < r + 8) return { what: 'spider', u, v };
    if (Math.abs(sp.u - u) < r + 1 && v < sp.v) return { what: 'thread', u, v };
  }
  return null;
}

function die(S, hit) {
  S.done = 'dead'; S.lastHit = hit.what; S.bat.alive = false; S.deathU = S.bat.u;
  S.events.push({ type: 'die', what: hit.what, u: hit.u, v: hit.v });
}

export function progress(S) { return Math.max(0, Math.min(1, S.bat.u / S.cave.len)); }

// Rewarded revive: back in the passage at the same spot, a moment of grace and full pings.
export function revive(S) {
  const c = S.cave, b = S.bat;
  b.u = Math.max(120, b.u - 140);
  let best = (c.T(b.u) + c.B(b.u)) / 2, bd = -1;
  for (let v = c.T(b.u) + 12; v < c.B(b.u) - 12; v += 6) {
    let d = 1e9; for (let du = -40; du <= 160; du += 20) { const h = collide(S, b.u + du, v, 0); if (h) d = Math.min(d, Math.abs(du) + 1); }
    if (d > bd) { bd = d; best = v; }
  }
  b.v = best; b.vv = 0; b.alive = true; b.inv = 1.4; S.done = null; S.revived = true;
  S.charges = S.maxCharges; fireRing(S, b.u, b.v, 'bat', L_R(S)); S.events.push({ type: 'ping', free: true });
}

export function wallAlpha(S, lit, k) {
  const a = S.t - lit[k];
  return a < 0 ? 0 : Math.max(0, 1 - a / S.fade);
}
export { lerp };
