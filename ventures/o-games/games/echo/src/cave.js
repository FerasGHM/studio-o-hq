// Cave generation: walls, solids (teeth, islands, plugs, crystals), dynamic hazards and moths.
// World coordinates: u runs along the cave (forward), v runs across it (0..ACROSS).
export const STEP = 12, ACROSS = 540, BAT_R = 7;

export function rng(seed) {
  let a = seed >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

const SEG_LEN = { intro: 560, open: 640, snake: 900, teeth: 820, squeeze: 620, fork: 1080, zig: 760, drop: 860, crystal: 940, spider: 900, exit: 520 };

export function buildCave(L) {
  const r = rng(L.seed);
  const segs = [];
  let u = 0;
  for (const name of L.segs) {
    const len = Math.round((SEG_LEN[name] || 700) * (0.9 + r() * 0.2) * (L.lenMul || 1));
    segs.push({ name, u0: u, u1: u + len, side: r() < 0.5 ? -1 : 1, ph: r() * 6.28, lam: 480 + r() * 260 });
    u += len;
  }
  const len = u, n = Math.ceil(len / STEP) + 80;
  const [gW, gN] = L.gap; const gM = (gW + gN) / 2;
  const cT = new Float32Array(n), gT = new Float32Array(n);
  let si = 0;
  for (let k = 0; k < n; k++) {
    const x = k * STEP;
    while (si < segs.length - 1 && x >= segs[si].u1) si++;
    const s = segs[si], lu = x - s.u0, f = Math.min(1, Math.max(0, lu / (s.u1 - s.u0)));
    let c = ACROSS / 2, g = gM;
    const room = g2 => Math.max(0, (ACROSS - 40 - g2) / 2);
    switch (x >= len ? 'exit' : s.name) {
      case 'intro': g = Math.max(gW, 300); c = ACROSS / 2 + Math.sin(lu / 300) * 20; break;
      case 'open': g = gW; c = ACROSS / 2 + Math.sin(lu / s.lam * 6.28 + s.ph) * room(g) * 0.45 * (L.wig || 1); break;
      case 'snake': g = gM; c = ACROSS / 2 + Math.sin(lu / s.lam * 6.28 + s.ph) * Math.max(room(g) * (L.wig || 1), Math.min(room(g), g / 2 + 30)); break;
      case 'zig': { g = gM; const p = (lu / (s.lam * 0.8) + s.ph) % 1; const tri = p < 0.5 ? p * 4 - 1 : 3 - p * 4; c = ACROSS / 2 + tri * room(g) * 0.9 * (L.wig || 1); break; }
      case 'squeeze': g = gN + (gM - gN) * Math.pow(Math.abs(Math.cos(f * 3.1416)), 3); c = ACROSS / 2 + Math.sin(lu / s.lam * 6.28 + s.ph) * room(g) * 0.5; break;
      case 'teeth': g = Math.max(gW, 270); c = ACROSS / 2 + Math.sin(lu / 900 + s.ph) * 30; break;
      case 'fork': g = Math.min(ACROSS - 50, Math.max(2 * (gN + 12) + 150, 380)); c = ACROSS / 2; break;
      case 'drop': g = Math.max(gM, 250); c = ACROSS / 2 + Math.sin(lu / s.lam * 6.28 + s.ph) * room(g) * 0.5; break;
      case 'crystal': g = gM - (gM - gN) * 0.5 * f; c = ACROSS / 2 + Math.sin(lu / s.lam * 6.28 + s.ph) * room(g) * 0.75; break;
      case 'spider': g = Math.max(gM, 270); c = ACROSS / 2 + Math.sin(lu / s.lam * 6.28 + s.ph) * room(g) * 0.4; break;
      case 'exit': g = 340; c = ACROSS / 2; break;
    }
    cT[k] = c; gT[k] = g;
  }
  // Smooth, then limit the slope so the bat can always follow the centreline.
  const smooth = (a, w) => { const o = new Float32Array(a.length); for (let k = 0; k < a.length; k++) { let s = 0, m = 0; for (let j = -w; j <= w; j++) { const i = k + j; if (i >= 0 && i < a.length) { s += a[i]; m++; } } o[k] = s / m; } return o; };
  const c = smooth(cT, 7), g = smooth(gT, 9);
  const slopeMax = 0.42 * 440 / (L.geoSpeed || L.speed) * STEP;
  for (let k = 1; k < n; k++) c[k] = Math.max(c[k - 1] - slopeMax, Math.min(c[k - 1] + slopeMax, c[k]));
  const top = new Float32Array(n), bot = new Float32Array(n);
  for (let k = 0; k < n; k++) {
    const rough = 1 - Math.min(1, Math.max(0, (k * STEP - 200) / 300)) * 0;
    const nt = (Math.sin(k * 0.71 + 1.3) + Math.sin(k * 0.29 + 4.1)) * 3.5 * rough;
    const nb = (Math.sin(k * 0.63 + 2.2) + Math.sin(k * 0.23 + 0.7)) * 3.5 * rough;
    top[k] = Math.max(20, c[k] - g[k] / 2 + nt);
    bot[k] = Math.min(ACROSS - 20, c[k] + g[k] / 2 + nb);
  }
  const cave = { L, len, n, top, bot, segs, solids: [], rocks: [], spiders: [], drips: [], moths: [], lunas: [] };
  const T = x => lerp(top, x), B = x => lerp(bot, x);
  cave.T = T; cave.B = B;

  // Features.
  for (const s of segs) {
    const L0 = s.u0, L1 = s.u1;
    if (s.name === 'teeth') {
      let x = L0 + 140, up = s.side > 0;
      while (x < L1 - 120) {
        const w = 44 + r() * 26, clear = Math.max(84, (L.clear || 96));
        const tp = T(x), bt = B(x);
        const h = Math.max(30, (bt - tp) - clear - r() * 30);
        cave.solids.push(spike(x, w, h, up, tp, bt, r, 'tooth'));
        up = !up; x += (L.toothGap || 150) + r() * 60;
      }
    }
    if (s.name === 'fork') {
      const a0 = L0 + 160, a1 = L1 - 160, cm = ACROSS / 2;
      const branchMin = (L.gap[1] + 12);
      const pts = [];
      const N = 14;
      const halfAt = (x) => { const tp = T(x), bt = B(x); return Math.max(20, ((bt - tp) - 2 * branchMin) / 2); };
      for (let i = 0; i <= N; i++) { const x = a0 + (a1 - a0) * i / N, taper = Math.sin(Math.PI * i / N); pts.push([x, cm - halfAt(x) * Math.pow(taper, 0.6) + (r() - 0.5) * 6 * taper]); }
      for (let i = N; i >= 0; i--) { const x = a0 + (a1 - a0) * i / N, taper = Math.sin(Math.PI * i / N); pts.push([x, cm + halfAt(x) * Math.pow(taper, 0.6) + (r() - 0.5) * 6 * taper]); }
      cave.solids.push(poly(pts, 'island'));
      if (L.blocked !== false) {
        const xp = a0 + 150 + r() * 50, w = 46;
        const up = s.side < 0; // block the top branch or the bottom one
        const p = [];
        // a rock column with bulging, uneven sides (no straight edges)
        // a flowstone column with uneven sides that meets the island along its curved edge (no straight edges)
        const isl = x => halfAt(x) * Math.pow(Math.sin(Math.PI * Math.max(0, Math.min(1, (x - a0) / (a1 - a0)))), 0.6) - 4;
        const iy = x => up ? cm - isl(x) : cm + isl(x), wy = x => up ? T(x) - 24 : B(x) + 24, M = 9, ph = r() * 6;
        const sx = (sgn, f) => { const end = Math.pow(1 - Math.sin(f * Math.PI), 2), wob = Math.sin(f * 7.5 + ph + sgn * 2) * 5 + (r() - 0.5) * 4; return xp + sgn * (w / 2 - 6 + end * (sgn > 0 ? 34 : 9) + wob); };
        const R = [], Lf = [];
        for (let i = 0; i <= M; i++) { const f = i / M; R.push(sx(1, f)); Lf.push(sx(-1, f)); }
        // f runs from the island (0) to the wall (1)
        const yAt = (x, f) => iy(x) + (wy(x) - iy(x)) * f;
        for (let i = 0; i <= M; i++) p.push([R[i], yAt(R[i], i / M)]);
        for (let i = M; i >= 0; i--) p.push([Lf[i], yAt(Lf[i], i / M)]);
        for (let q = 1; q < 6; q++) { const x = Lf[0] + (R[0] - Lf[0]) * q / 6; p.push([x, iy(x)]); }
        const pl = poly(p, 'plug'); cave.solids.splice(cave.solids.length - 1, 0, pl); // drawn under the island so the join is hidden
        s.open = up ? 1 : -1;
      } else s.open = 0;
    }
    if (s.name === 'drop') {
      let x = L0 + 180;
      while (x < L1 - 140) {
        const h = 58 + r() * 34, w = 30 + r() * 12;
        cave.rocks.push({ u: x, w, h, y: 0, vy: 0, state: 'hang', lit: -9, tFall: 0 });
        x += 270 + r() * 110;
      }
    }
    if (s.name === 'crystal') {
      let x = L0 + 160, up = s.side > 0;
      while (x < L1 - 120) {
        const tp = T(x), bt = B(x), h = Math.min(54, (bt - tp) * 0.22) + r() * 10, w = 34 + r() * 14;
        const sol = spike(x, w, h, up, tp, bt, r, 'crystal'); sol.ring = -9; cave.solids.push(sol);
        up = !up; x += 230 + r() * 120;
      }
    }
    if (s.name === 'spider') {
      let x = L0 + 200;
      while (x < L1 - 140) {
        cave.spiders.push({ u: x, per: (L.spiderPer || 2.6) * (0.85 + r() * 0.3), ph: r(), lit: -9, v: 0 });
        x += 190 + r() * 110;
      }
    }
    if (L.drips && s.name !== 'intro' && s.name !== 'exit') {
      for (let x = L0 + 100 + r() * 200; x < L1; x += 320 + r() * 300) cave.drips.push({ u: x, per: 2.2 + r() * 2, t: r() * 2 });
    }
  }
  // Moths: a steady trail through the passage, avoiding rock.
  const clearAt = (u, v, need) => {
    if (v - need < T(u) || v + need > B(u)) return false;
    for (const s of cave.solids) if (u > s.x0 - need && u < s.x1 + need && distPoly(s, u, v) < need) return false;
    for (const k of cave.rocks) if (Math.abs(k.u - u) < k.w / 2 + need && v < T(u) + k.h + need) return false;
    for (const sp of cave.spiders) if (Math.abs(sp.u - u) < need + 6) return false;
    return true;
  };
  cave.clearAt = clearAt;
  for (let x = 700; x < len - 400; x += (L.mothGap || 520) * (0.85 + r() * 0.3)) {
    for (let tries = 0; tries < 12; tries++) {
      const k = idxOf(x, n), v = top[k] + (bot[k] - top[k]) * (0.3 + r() * 0.4);
      if (clearAt(x, v, 30)) { cave.moths.push({ u: x, v, got: false, ph: r() * 6 }); break; }
    }
  }
  // Luna moths: three bolder spots, spread over the cave.
  for (let i = 0; i < 3; i++) {
    const lo = len * (0.18 + i * 0.27), hi = lo + len * 0.2;
    let best = null;
    for (let tries = 0; tries < 60; tries++) {
      const x = lo + r() * (hi - lo), k = idxOf(x, n);
      const edge = r() < 0.5 ? 0.2 : 0.8, v = top[k] + (bot[k] - top[k]) * edge;
      if (cave.moths.some(m => Math.abs(m.u - x) < 120)) continue;
      if (clearAt(x, v, 26)) { best = { u: x, v, got: false, ph: r() * 6, luna: true }; break; }
    }
    if (!best) { const x = (lo + hi) / 2, k = idxOf(x, n); best = { u: x, v: (top[k] + bot[k]) / 2, got: false, ph: 0, luna: true }; }
    cave.lunas.push(best);
  }
  return cave;
}

function spike(x, w, h, fromTop, tp, bt, r, kind) {
  const pts = [], N = 6, base = fromTop ? tp - 22 : bt + 22;
  const tip = fromTop ? tp + h : bt - h, lean = (r() - 0.5) * w * 0.35;
  for (let i = 0; i <= N; i++) {
    const f = i / N, s = 1 - Math.abs(f - 0.5) * 2; // 0 at the base corners, 1 at the tip
    const px = x - w / 2 + w * f + lean * s;
    const py = base + (tip - base) * Math.pow(s, 0.8);
    pts.push([px, py]);
  }
  const sp = poly(pts, kind); sp.tipU = pts[3][0]; sp.tipV = pts[3][1] + (fromTop ? 6 : -6); return sp;
}

export function poly(pts, kind) {
  let x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9;
  for (const [x, y] of pts) { x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
  return { pts, kind, x0, x1, y0, y1, lit: -9, cx: (x0 + x1) / 2, cy: (y0 + y1) / 2 };
}

export function idxOf(x, n) { return Math.max(0, Math.min(n - 1, Math.floor(x / STEP))); }
export function lerp(a, x) { const n = a.length, k = Math.max(0, Math.min(n - 2, Math.floor(x / STEP))), f = Math.max(0, Math.min(1, x / STEP - k)); return a[k] + (a[k + 1] - a[k]) * f; }

// Signed-ish distance from a point to a polygon: 0 inside, else the distance to the nearest edge.
export function distPoly(s, x, y) {
  const p = s.pts; let inside = false, d = 1e9;
  for (let i = 0, j = p.length - 1; i < p.length; j = i++) {
    const [xi, yi] = p[i], [xj, yj] = p[j];
    if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) inside = !inside;
    const dx = xj - xi, dy = yj - yi, l2 = dx * dx + dy * dy || 1;
    const t = Math.max(0, Math.min(1, ((x - xi) * dx + (y - yi) * dy) / l2));
    const ex = xi + dx * t - x, ey = yi + dy * t - y; d = Math.min(d, ex * ex + ey * ey);
  }
  return inside ? 0 : Math.sqrt(d);
}
