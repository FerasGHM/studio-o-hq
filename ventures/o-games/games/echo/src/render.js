// World renderer. The cave is painted once into cached chunks; each frame shows only what sound has touched.
import { STEP, ACROSS, idxOf } from './cave.js';
import { drawBat, drawMoth, glowSprite, withA, shade, mix } from './art.js';

const CH = 480; // chunk length in world units
export const V = { w: 960, h: 540, dpr: 1, s: 1, portrait: false, along: 960, batOff: 190, res: 1, lite: false };
let g, cv, chunks = new Map(), run = null, world = null, skin = null, sonar = '#b7a6ff';
let vign = null, glow = {}, motes = [];

export function initRenderer(canvas) { cv = canvas; g = cv.getContext('2d'); resize(); }

export function resize() {
  const w = innerWidth, h = innerHeight, dpr = V.lite ? 0.7 : Math.min(2, devicePixelRatio || 1);
  V.w = w; V.h = h; V.dpr = dpr; V.portrait = h > w * 1.08;
  if (V.portrait) { V.s = w / ACROSS; V.along = h / V.s; V.batOff = Math.min(240, V.along * 0.2); }
  else { V.s = h / ACROSS; V.along = w / V.s; V.batOff = Math.min(210, V.along * 0.2); }
  V.res = Math.min(V.lite ? 1.1 : 1.6, V.s * dpr);
  cv.width = Math.round(w * dpr); cv.height = Math.round(h * dpr); cv.style.width = w + 'px'; cv.style.height = h + 'px';
  chunks.clear(); vign = null;
}

export function setRun(S, w, sk) {
  run = S; world = w; skin = sk; sonar = sk.sonar || w.sonar; chunks.clear();
  glow.bat = glowSprite(sonar, 64); glow.moth = glowSprite('#ffd98a', 48); glow.luna = glowSprite('#b8ffd8', 64);
  glow.crystal = glowSprite(world.accent, 80); glow.exit = glowSprite('#cfe6ff', 128); glow.red = glowSprite('#ff5a6e', 64);
  motes = []; for (let i = 0; i < 90; i++) motes.push({ u: Math.random() * 1400, v: 20 + Math.random() * 500, lit: -9, ph: Math.random() * 6, z: 0.5 + Math.random() });
}

export function camOf(S) { return S.bat.u - V.batOff; }

function worldTransform(cam, par = 1) {
  const s = V.s * V.dpr;
  if (V.portrait) g.setTransform(0, -s, s, 0, 0, V.h * V.dpr + cam * par * s);
  else g.setTransform(s, 0, 0, s, -cam * par * s, 0);
}
export function toScreen(u, v, cam) { return V.portrait ? [v * V.s, V.h - (u - cam) * V.s] : [(u - cam) * V.s, v * V.s]; }
export function toWorldAcross(x, y) { return V.portrait ? x / V.s : y / V.s; }

// ---------- chunk painting ----------
function chunk(ci) {
  let c = chunks.get(ci); if (c) return c;
  const S = run, cave = S.cave, res = V.res, c0 = ci * CH;
  c = document.createElement('canvas'); c.width = Math.ceil(CH * res) + 2; c.height = Math.ceil(ACROSS * res);
  const x = c.getContext('2d'); x.scale(res, res); x.translate(-c0, 0);
  const k0 = Math.max(0, Math.floor(c0 / STEP) - 2), k1 = Math.min(cave.n - 1, Math.ceil((c0 + CH) / STEP) + 2);
  const R = world.rock, rim = world.rim;
  const edge = (arr) => { x.beginPath(); for (let k = k0; k <= k1; k++) { const px = k * STEP; k === k0 ? x.moveTo(px, arr[k]) : x.lineTo(px, arr[k]); } };
  for (const side of [0, 1]) {
    const arr = side ? cave.bot : cave.top, out = side ? ACROSS + 10 : -10, dir = side ? 1 : -1;
    x.save();
    edge(arr); x.lineTo(k1 * STEP, out); x.lineTo(k0 * STEP, out); x.closePath();
    x.fillStyle = world.bg; x.fill(); x.clip();
    paintEdge(x, () => edge(arr), R, rim);
    // strata: wavy bands parallel to the edge
    for (const [d, a, w] of [[18, 0.45, 2], [33, 0.32, 3], [50, 0.2, 4]]) {
      x.beginPath(); for (let k = k0; k <= k1; k++) { const px = k * STEP, y = arr[k] + dir * (d + Math.sin(k * 0.37 + d) * 5); k === k0 ? x.moveTo(px, y) : x.lineTo(px, y); }
      x.strokeStyle = withA(mix(R[0], rim, 0.15), a); x.lineWidth = w; x.stroke();
    }
    speckle(x, k0, k1, arr, dir, rim, ci * 7 + side);
    x.restore();
  }
  chunks.set(ci, c);
  return c;
}
// Each solid gets its own small canvas, clipped to the passage, so overlapping solids and wall runs never double-draw.
function solidCanvas(s) {
  const res = V.res; if (s.cv && s.cvRes === res) return s.cv;
  const cave = run.cave, R = world.rock, rim = world.rim, pad = 8, x0 = s.x0 - pad, y0 = Math.max(0, s.y0 - pad), w = s.x1 - s.x0 + 2 * pad, h = Math.min(ACROSS, s.y1 + pad) - y0;
  const c = document.createElement('canvas'); c.width = Math.ceil(w * res); c.height = Math.ceil(h * res);
  const x = c.getContext('2d'); x.scale(res, res); x.translate(-x0, -y0);
  const k0 = Math.max(0, Math.floor(x0 / STEP) - 1), k1 = Math.min(cave.n - 1, Math.ceil((x0 + w) / STEP) + 1);
  x.beginPath(); for (let k = k0; k <= k1; k++) x.lineTo(k * STEP, cave.top[k]); for (let k = k1; k >= k0; k--) x.lineTo(k * STEP, cave.bot[k]); x.closePath(); x.clip();
  const path = () => { x.beginPath(); s.pts.forEach(([px, py], i) => i ? x.lineTo(px, py) : x.moveTo(px, py)); x.closePath(); };
  path(); x.fillStyle = R[2]; x.fill(); x.clip();
  paintEdge(x, path, R, rim);
  if (s.kind === 'island') for (const f of [0.72, 0.5]) { x.beginPath(); s.pts.forEach(([px, py], i) => { const qx = s.cx + (px - s.cx) * f, qy = s.cy + (py - s.cy) * f; i ? x.lineTo(qx, qy) : x.moveTo(qx, qy); }); x.closePath(); x.strokeStyle = withA(mix(R[0], rim, 0.15), 0.25); x.lineWidth = 3; x.stroke(); }
  s.cv = c; s.cvRes = res; s.cvX = x0; s.cvY = y0; s.cvW = w; s.cvH = h;
  return c;
}
function paintEdge(x, path, R, rim) {
  for (const [w, col] of [[150, mix(world.bg, R[2], 0.5)], [130, R[2]], [108, mix(R[1], R[2], 0.6)], [84, R[1]], [36, R[0]], [14, mix(R[0], rim, 0.3)], [5, mix(R[0], rim, 0.75)]]) { path(); x.strokeStyle = col; x.lineWidth = w; x.stroke(); }
}
function speckle(x, k0, k1, arr, dir, rim, seed) {
  let s = seed * 9301 + 49297; const r = () => ((s = (s * 233280 + 49297) % 233280) / 233280);
  for (let k = k0; k <= k1; k++) {
    for (let j = 0; j < 2; j++) {
      const px = k * STEP + r() * STEP, d = 6 + Math.pow(r(), 1.6) * 55, y = arr[k] + dir * d;
      x.fillStyle = withA(rim, 0.06 + (1 - d / 61) * 0.25 * r()); x.fillRect(px, y, 1.6 + r() * 1.5, 1.6 + r() * 1.5);
    }
    if (r() < 0.1) { // a crack
      const px = k * STEP; x.beginPath(); x.moveTo(px, arr[k] + dir * 4); let cx = px, cy = arr[k] + dir * 4;
      for (let q = 0; q < 3; q++) { cx += (r() - 0.5) * 14; cy += dir * (6 + r() * 10); x.lineTo(cx, cy); }
      x.strokeStyle = withA('#000000', 0.45); x.lineWidth = 1.2; x.stroke();
    }
  }
}

function vignette() {
  if (vign) return vign;
  const c = document.createElement('canvas'), q = 0.25; c.width = Math.max(4, V.w * q); c.height = Math.max(4, V.h * q);
  const x = c.getContext('2d'), R = Math.hypot(c.width, c.height) / 2;
  const gr = x.createRadialGradient(c.width / 2, c.height / 2, R * 0.45, c.width / 2, c.height / 2, R);
  gr.addColorStop(0, 'rgba(0,0,0,0)'); gr.addColorStop(1, 'rgba(0,0,0,0.75)'); x.fillStyle = gr; x.fillRect(0, 0, c.width, c.height);
  return (vign = c);
}

// ---------- frame ----------
export function draw(S, fx, t) {
  const cave = S.cave, cam = camOf(S) + fx.shakeU, dpr = V.dpr;
  g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over';
  // background
  g.setTransform(1, 0, 0, 1, 0, 0); g.fillStyle = world.bg; g.fillRect(0, 0, cv.width, cv.height);
  worldTransform(cam);
  { const ahead = Math.floor((cam + V.along + CH * 0.8) / CH); if (!chunks.has(ahead) && ahead * CH < cave.len + 1200) chunk(ahead); for (const k of chunks.keys()) if ((k + 1) * CH < cam - 200) chunks.delete(k); }
  const u0 = cam - 30, u1 = cam + V.along + 30;
  // run boundaries land on whole device pixels, so neighbouring runs neither overlap nor leave a hairline
  const sp = V.s * V.dpr, snap = u => cam + Math.round((u - cam) * sp) / sp;
  const k0 = idxOf(u0, cave.n), k1 = idxOf(u1, cave.n);
  const fade = S.fade, now = S.t, exitU = cave.len;
  const exitLight = u => Math.max(0, Math.min(0.85, (u - (exitU - 650)) / 650 * 0.85), Math.min(0.7, (620 - u) / 420 * 0.7));
  const alphaOf = (lit, u, str = 1) => { const a = now - lit; let v = a < 0 ? 0 : Math.max(0, 1 - a / fade); v = v * v * (3 - 2 * v) * str * Math.min(1, a / 0.06); return Math.max(v, exitLight(u), fx.deathReveal); };

  // entrance glow and exit moonlight
  if (cam < 700) { g.globalAlpha = 0.5; g.drawImage(glow.exit, -620, ACROSS / 2 - 380, 900, 760); g.globalAlpha = 1; }
  if (exitU - cam < V.along + 400) { g.globalAlpha = 0.9; g.drawImage(glow.exit, exitU - 260, ACROSS / 2 - 420, 900, 840); g.globalAlpha = 1; }

  const OFF = window.__off || [];
  // walls: merged column runs that share an alpha level
  if (!OFF.includes('walls')) for (const side of [0, 1]) {
    const lit = side ? S.litBot : S.litTop, arr = side ? cave.bot : cave.top, str = side ? S.strBot : S.strTop;
    let runK = -1, runA = 0, runCi = -1, lo = 1e9, hi = -1e9;
    const flush = (kEnd) => {
      if (runK < 0 || runA <= 0.01) return;
      const c = chunk(runCi), c0 = runCi * CH, ux = snap(runK * STEP), uw = snap(kEnd * STEP) - ux;
      const deep = runK * STEP < 760 || kEnd * STEP > exitU - 700 ? 400 : 90;
      const y0 = side ? Math.max(0, lo - 4) : Math.max(0, lo - deep), y1 = side ? Math.min(ACROSS, hi + deep) : Math.min(ACROSS, hi + 4);
      if (uw <= 0) return;
      g.globalAlpha = runA;
      g.drawImage(c, (ux - c0) * V.res, y0 * V.res, uw * V.res, (y1 - y0) * V.res, ux, y0, uw, y1 - y0);
    };
    for (let k = k0; k <= k1; k++) {
      const u = k * STEP, a = Math.round(alphaOf(lit[k], u, str[k]) * 28) / 28, ci = Math.floor(u / CH);
      if (a !== runA || ci !== runCi) { flush(k); runK = k; runA = a; runCi = ci; lo = 1e9; hi = -1e9; }
      lo = Math.min(lo, arr[k], arr[Math.min(cave.n - 1, k + 1)]); hi = Math.max(hi, arr[k], arr[Math.min(cave.n - 1, k + 1)]);
    }
    flush(k1 + 1);
  }
  // static solids
  for (const s of cave.solids) {
    if (s.x1 < u0 || s.x0 > u1) continue;
    const a = alphaOf(s.lit, s.cx);
    if (s.kind === 'crystal') { drawCrystal(s, a, now); continue; }
    if (s.kind === 'rubble') { if (a > 0.01) drawPoly(s.pts, a); continue; }
    if (a <= 0.01) continue;
    const c = solidCanvas(s); g.globalAlpha = a; g.drawImage(c, s.cvX, s.cvY, s.cvW, s.cvH);
  }
  g.globalAlpha = 1;
  // stalactites, drawn over the wall rim so they read as attached
  for (const r of cave.rocks) {
    if (r.state === 'gone' || r.u < u0 - 60 || r.u > u1 + 60) continue;
    const a = r.state === 'fall' ? 1 : alphaOf(r.lit, r.u); if (a <= 0.01) continue;
    const tp = cave.T(r.u), j = r.state === 'shake' ? Math.sin(now * 90) * 2.2 : 0;
    drawRock(r.u + j, tp + r.y, r.w, r.h, a, r.state === 'fall');
  }
  // spiders
  for (const sp of cave.spiders) {
    if (sp.u < u0 - 40 || sp.u > u1 + 40) continue;
    const a = alphaOf(sp.lit, sp.u);
    drawSpider(sp, cave.T(sp.u), a, now);
  }
  // contact flashes and fading afterimage dots
  g.globalCompositeOperation = 'lighter';
  for (const side of [0, 1]) {
    const lit = side ? S.litBot : S.litTop, arr = side ? cave.bot : cave.top;
    g.strokeStyle = world.rim; g.lineWidth = 3; g.lineCap = 'round';
    for (const band of [0, 1, 2]) {
      g.beginPath(); let open = false;
      for (let k = k0; k <= k1; k++) {
        const age = now - lit[k], b = age >= 0 && age < 0.3 ? Math.min(2, Math.floor(age / 0.1)) : -1;
        if (b === band) { const px = k * STEP; if (!open) { g.moveTo(px, arr[k]); open = true; } else g.lineTo(px, arr[k]); g.lineTo(px + STEP, arr[Math.min(cave.n - 1, k + 1)]); }
        else open = false;
      }
      g.globalAlpha = [0.95, 0.55, 0.25][band]; g.stroke();
    }
    g.fillStyle = sonar;
    for (let k = k0 + ((k0 & 1) ^ 1); k <= k1; k += 2) {
      const age = now - lit[k] - fade; if (age < 0 || age > 1.1) continue;
      g.globalAlpha = 0.32 * (1 - age / 1.1); g.fillRect(k * STEP - 1.2, arr[k] - 1.2, 2.4, 2.4);
    }
  }
  g.globalAlpha = 1;
  // rings, dust motes (clipped to the passage)
  if (!OFF.includes('rings')) {
  g.save(); g.beginPath();
  for (let k = k0; k <= k1; k++) k === k0 ? g.moveTo(k * STEP, cave.top[k] - 2) : g.lineTo(k * STEP, cave.top[k] - 2);
  for (let k = k1; k >= k0; k--) g.lineTo(k * STEP, cave.bot[k] + 2);
  g.closePath(); g.clip();
  for (const R of S.rings) {
    if (R.r <= 0) continue;
    const life = 1 - R.r / R.max, col = R.src === 'crystal' ? world.accent : R.src === 'drip' ? '#9fe8ff' : R.src === 'shatter' ? '#d8c8b0' : sonar;
    const st = R.strength;
    g.strokeStyle = col; g.lineWidth = 9; g.globalAlpha = 0.1 * life * st; g.beginPath(); g.arc(R.u, R.v, R.r, 0, 6.2832); g.stroke();
    g.lineWidth = 2.2; g.globalAlpha = 0.75 * life * st; g.beginPath(); g.arc(R.u, R.v, R.r, 0, 6.2832); g.stroke();
    if (R.r > 40) { g.lineWidth = 1; g.globalAlpha = 0.35 * life * st; g.beginPath(); g.arc(R.u, R.v, R.r - 26, 0, 6.2832); g.stroke(); }
  }
  // motes: wrap around the camera, glint when a ring passes
  g.fillStyle = sonar;
  for (const m of motes) {
    if (m.u < cam - 40) m.u += V.along + 120 + Math.random() * 200;
    const mv = m.v + Math.sin(now * 0.6 + m.ph) * 10;
    for (const R of S.rings) if (R.r > 0 && Math.abs(Math.hypot(m.u - R.u, mv - R.v) - R.r) < 12) m.lit = now;
    const a = Math.max(0, 1 - (now - m.lit) / 1.2) * 0.8 + 0.04;
    g.globalAlpha = a; g.fillRect(m.u, mv, 1.5 * m.z, 1.5 * m.z);
  }
  g.restore();
  }
  g.globalCompositeOperation = 'source-over'; g.globalAlpha = 1;
  // particles (world space)
  fx.drawWorld(g);
  // moths, in screen orientation
  g.setTransform(dpr, 0, 0, dpr, 0, 0);
  if (!OFF.includes('moths')) for (const m of cave.moths.concat(cave.lunas)) {
    if (m.got || m.u < u0 || m.u > u1) continue;
    const [x, y] = toScreen(m.u, m.v + Math.sin(now * 3 + m.ph) * 7, cam), sc = V.s * (m.luna ? 1.05 : 0.95);
    const gs = m.luna ? glow.luna : glow.moth, pulse = 0.75 + Math.sin(now * 4 + m.ph) * 0.2, gr = (m.luna ? 46 : 30) * sc;
    g.globalCompositeOperation = 'lighter'; g.globalAlpha = pulse; g.drawImage(gs, x - gr, y - gr, gr * 2, gr * 2);
    g.globalCompositeOperation = 'source-over'; g.globalAlpha = 1;
    g.save(); g.translate(x, y); g.scale(sc, sc); drawMoth(g, now, m.ph, m.luna); g.restore();
  }
  // the bat
  drawPip(S, cam, fx, now);
  // vignette and flashes
  g.setTransform(dpr, 0, 0, dpr, 0, 0);
  g.globalAlpha = 1;
  if (fx.flash > 0) { g.globalAlpha = fx.flash; g.fillStyle = fx.flashCol; g.fillRect(0, 0, V.w, V.h); g.globalAlpha = 1; }
}

function drawPip(S, cam, fx, now) {
  const b = S.bat; if (fx.batGone) return;
  let [x, y] = toScreen(b.u, b.v, cam);
  const sc = V.s * 0.9;
  let rot = 0;
  if (V.portrait) rot = Math.max(-0.45, Math.min(0.45, b.vv / 900)); else rot = Math.max(-0.45, Math.min(0.45, b.vv / 900));
  if (!b.alive) { x += fx.deadDX; y += fx.deadDY; rot = fx.deadRot; }
  g.globalCompositeOperation = 'lighter'; g.globalAlpha = 0.55 + (b.pingPose > 0 ? 0.35 : 0);
  const gr = 52 * sc; g.drawImage(glow.bat, x - gr, y - gr, gr * 2, gr * 2);
  g.globalCompositeOperation = 'source-over'; g.globalAlpha = b.inv > 0 ? 0.5 + 0.5 * Math.sin(now * 30) : 1;
  g.save(); g.translate(x, y); g.rotate(V.portrait ? -rot : rot);
  const blink = (now % 3.7) > 3.58;
  drawBat(g, skin, b.alive ? b.flap : now * 3, { ping: b.pingPose, blink, dead: !b.alive, scale: sc, scared: fx.scared });
  g.restore(); g.globalAlpha = 1;
  // sound chevrons on a ping
  if (b.pingPose > 0 && b.alive) {
    const p = 1 - b.pingPose / 0.35; g.strokeStyle = sonar; g.lineWidth = 2 * V.s; g.lineCap = 'round';
    for (let i = 0; i < 3; i++) {
      const d = (16 + i * 9 + p * 18) * V.s, a = Math.max(0, 1 - p - i * 0.15);
      g.globalAlpha = a; g.beginPath();
      if (V.portrait) g.arc(x, y - 6 * V.s, d, -Math.PI / 2 - 0.6, -Math.PI / 2 + 0.6); else g.arc(x + 6 * V.s, y, d, -0.6, 0.6);
      g.stroke();
    }
    g.globalAlpha = 1;
  }
}

// Rubble from a shattered stalactite: a heap of angular shards in the rock palette, lit from the passage side.
function drawPoly(pts, a) {
  const R = world.rock, x0 = pts[0][0], x1 = pts[pts.length - 1][0], w = x1 - x0, base = pts[0][1] - 18;
  let sd = Math.floor(x0 * 13) % 9973 + 7; const r = () => ((sd = (sd * 16807) % 2147483647) / 2147483647);
  g.globalAlpha = a; g.lineJoin = 'round';
  for (const [f, sz, dy] of [[0.2, 0.2, 3], [0.78, 0.18, 4], [0.5, 0.27, 1], [0.34, 0.15, -10], [0.64, 0.13, -9]]) {
    const cx = x0 + w * f, cy = base + dy, rad = w * sz, n = 5 + Math.floor(r() * 3), rot = r() * 6.28;
    g.beginPath();
    for (let i = 0; i < n; i++) { const t = rot + i / n * 6.28 + (r() - 0.5) * 0.5, rr = rad * (0.7 + r() * 0.45); const px = cx + Math.cos(t) * rr, py = cy + Math.sin(t) * rr * 0.72; i ? g.lineTo(px, py) : g.moveTo(px, py); }
    g.closePath();
    const gr = g.createLinearGradient(cx, cy - rad, cx, cy + rad); gr.addColorStop(0, mix(R[0], world.rim, 0.3)); gr.addColorStop(0.45, R[0]); gr.addColorStop(1, R[1]);
    g.fillStyle = gr; g.fill(); g.strokeStyle = withA(world.rim, 0.55); g.lineWidth = 1.2; g.stroke();
  }
  g.globalAlpha = 1; g.lineJoin = 'miter';
}
function drawRock(u, y, w, h, a, loose) {
  const R = world.rock; g.globalAlpha = a;
  const topY = loose ? y - 4 : y - 9;
  g.beginPath(); g.moveTo(u - w / 2, topY);
  if (loose) { g.lineTo(u - w * 0.25, topY - 7); g.lineTo(u - w * 0.05, topY + 2); g.lineTo(u + w * 0.2, topY - 6); g.lineTo(u + w / 2, topY); }
  else g.lineTo(u + w / 2, topY);
  g.lineTo(u + w / 2, y); g.quadraticCurveTo(u + w * 0.2, y + h * 0.55, u, y + h); g.quadraticCurveTo(u - w * 0.2, y + h * 0.55, u - w / 2, y); g.closePath();
  const gr = g.createLinearGradient(u - w / 2, 0, u + w / 2, 0); gr.addColorStop(0, R[1]); gr.addColorStop(0.5, mix(R[0], world.rim, 0.25)); gr.addColorStop(1, R[1]);
  g.fillStyle = gr; g.fill();
  g.strokeStyle = world.rim; g.lineWidth = 2; g.beginPath(); g.moveTo(u + w / 2, loose ? topY : y); g.lineTo(u + w / 2, y); g.quadraticCurveTo(u + w * 0.2, y + h * 0.55, u, y + h); g.quadraticCurveTo(u - w * 0.2, y + h * 0.55, u - w / 2, y); g.lineTo(u - w / 2, loose ? topY : y); g.stroke();
  // glowing cracks mark the loose ones
  g.strokeStyle = 'rgba(255,214,150,0.9)'; g.lineWidth = 1.4; g.beginPath(); g.moveTo(u - w * 0.3, y - 2); g.lineTo(u - w * 0.05, y + h * 0.25); g.lineTo(u - w * 0.18, y + h * 0.45); g.moveTo(u + w * 0.25, y); g.lineTo(u + w * 0.08, y + h * 0.3); g.stroke();
  g.globalAlpha = 1;
}
function drawCrystal(s, a, now) {
  const ring = Math.max(0, 1 - (now - s.ring) / 0.9), base = 0.2 + 0.07 * Math.sin(now * 2 + s.cx);
  const al = Math.max(a, base, ring);
  if (ring > 0 || a > 0.05) { g.globalCompositeOperation = 'lighter'; g.globalAlpha = Math.max(ring, a * 0.55); const r = 80 + ring * 70; g.drawImage(glow.crystal, s.tipU - r, s.tipV - r, r * 2, r * 2); g.globalCompositeOperation = 'source-over'; }
  // a cluster of three prisms growing from the base towards the tip
  const p = s.pts, bx = (p[0][0] + p[6][0]) / 2, by = (p[0][1] + p[6][1]) / 2, tx = p[3][0], ty = p[3][1];
  const dx = tx - bx, dy = ty - by, len = Math.hypot(dx, dy), nx = -dy / len, ny = dx / len, w = Math.abs(p[6][0] - p[0][0]);
  const prisms = [[0, 1, 0.34], [-0.32, 0.62, 0.24], [0.34, 0.7, 0.22]];
  g.globalAlpha = al;
  for (const [off, L, W] of prisms) {
    const ang = off * 0.9, cx = bx + nx * off * w * 0.5, cy = by + ny * off * w * 0.5;
    const ux = (dx * Math.cos(ang) - dy * Math.sin(ang)) * L, uy = (dx * Math.sin(ang) + dy * Math.cos(ang)) * L;
    const hw = w * W, px = -uy / Math.hypot(ux, uy) * hw, py = ux / Math.hypot(ux, uy) * hw;
    const q = [[cx - px, cy - py], [cx - px + ux * 0.8, cy - py + uy * 0.8], [cx + ux, cy + uy], [cx + px + ux * 0.8, cy + py + uy * 0.8], [cx + px, cy + py]];
    g.beginPath(); q.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.closePath();
    const gr = g.createLinearGradient(q[0][0], q[0][1], q[4][0], q[4][1]);
    gr.addColorStop(0, shade(world.accent, -0.45)); gr.addColorStop(0.45, shade(world.accent, 0.45)); gr.addColorStop(0.55, shade(world.accent, 0.1)); gr.addColorStop(1, shade(world.accent, -0.3));
    g.fillStyle = gr; g.fill(); g.strokeStyle = withA('#ffffff', 0.9); g.lineWidth = 1.2; g.stroke();
    g.strokeStyle = withA('#ffffff', 0.5); g.lineWidth = 0.8; g.beginPath(); g.moveTo(cx + ux * 0.05, cy + uy * 0.05); g.lineTo(cx + ux, cy + uy); g.stroke();
  }
  g.globalAlpha = al * 0.9; g.fillStyle = '#ffffff'; g.beginPath(); g.arc(tx - dx * 0.25 + nx * 2, ty - dy * 0.25 + ny * 2, 1.6 + ring * 2, 0, 6.29); g.fill();
  g.globalAlpha = 1;
}
function drawSpider(sp, tp, a, now) {
  // eyes glint faintly in the dark; the rest shows only while lit
  const v = sp.v, u = sp.u;
  if (a > 0.01) {
    g.globalAlpha = a * 0.9; g.strokeStyle = '#eef6e8'; g.lineWidth = 1.2; g.beginPath(); g.moveTo(u, tp - 4); g.lineTo(u, v - 6); g.stroke();
    g.globalAlpha = a; g.strokeStyle = '#1c241b'; g.lineWidth = 2.2; g.lineCap = 'round';
    for (const s of [-1, 1]) for (let i = 0; i < 4; i++) {
      const wig = Math.sin(now * 9 + i * 1.7) * 2, ang = -0.9 + i * 0.6;
      g.beginPath(); g.moveTo(u + s * 4, v); g.quadraticCurveTo(u + s * 13, v + Math.sin(ang) * 10 - 6 + wig, u + s * 16, v + Math.sin(ang) * 14 + 5 + wig); g.stroke();
    }
    g.fillStyle = '#2b3a2a'; g.strokeStyle = world.rim; g.lineWidth = 1.4;
    g.beginPath(); g.ellipse(u, v + 2, 8.5, 9.5, 0, 0, 6.29); g.fill(); g.stroke();
    g.fillStyle = '#3d5039'; g.beginPath(); g.ellipse(u, v - 6, 5, 4.5, 0, 0, 6.29); g.fill();
  }
  // a red halo keeps an unlit spider readable as a pair of eyes (about 14 px wide at 1x)
  const pulse = 0.75 + 0.25 * Math.sin(now * 2.3 + u * 0.01);
  g.globalCompositeOperation = 'lighter'; g.globalAlpha = Math.max(0.5, a) * pulse * (1 - a * 0.6); g.drawImage(glow.red, u - 13, v - 19, 26, 26); g.globalCompositeOperation = 'source-over';
  g.globalAlpha = Math.max(0.75, a); g.fillStyle = '#ff6a6a';
  g.beginPath(); g.arc(u - 2.6, v - 6.5, 1.9, 0, 6.29); g.arc(u + 2.6, v - 6.5, 1.9, 0, 6.29); g.fill();
  g.globalAlpha = 1;
}

// Title backdrop: Pip hangs in a cave mouth while sonar rings drift out, drawn in screen space.
let titleGlow = null, titleKey = '';
export function drawTitleBackdrop(t, wld, sk, showBat = true) {
  g.setTransform(V.dpr, 0, 0, V.dpr, 0, 0); g.globalAlpha = 1; g.globalCompositeOperation = 'source-over';
  g.fillStyle = wld.bg; g.fillRect(0, 0, V.w, V.h);
  const col = sk.sonar || wld.sonar, sc = Math.min(V.w, V.h) / 540;
  if (titleKey !== col + wld.id) { titleKey = col + wld.id; titleGlow = glowSprite(col, 64); }
  const cx = V.w / 2, ceil = V.h * (V.portrait ? 0.17 : 0.16), cy = ceil + 34 * sc;
  for (let i = 0; i < 5; i++) {
    const r = ((t * 150 + i * 190) % 950) * sc, a = Math.max(0, 1 - r / (950 * sc));
    g.strokeStyle = col; g.globalAlpha = a * 0.5; g.lineWidth = 2; g.beginPath(); g.arc(cx, cy, r, 0, 6.2832); g.stroke();
    g.globalAlpha = a * 0.05; g.lineWidth = 20; g.stroke();
  }
  g.globalAlpha = 1;
  // ceiling with stalactites; floor with stalagmites
  const R = wld.rock, n = Math.ceil(V.w / 14) + 1;
  const ceilY = x => ceil - 10 * sc * Math.sin(x * 0.011 + 1) - 6 * sc * Math.sin(x * 0.037);
  const band = (yf, dir, teeth, alpha) => {
    g.globalAlpha = alpha; g.beginPath(); g.moveTo(-10, dir < 0 ? -10 : V.h + 10);
    for (let i = 0; i <= n; i++) { const x = i * 14; let y = yf(x); for (const [tx, tw, th] of teeth) { const d = Math.abs(x - tx) / tw; if (d < 1) y += dir * -th * (1 - d) * (1 - d * 0.3); } g.lineTo(x, y); }
    g.lineTo(V.w + 10, dir < 0 ? -10 : V.h + 10); g.closePath();
    const gr = g.createLinearGradient(0, dir < 0 ? 0 : V.h, 0, dir < 0 ? ceil + 90 * sc : V.h - 120 * sc); gr.addColorStop(0, R[2]); gr.addColorStop(1, R[0]);
    g.fillStyle = gr; g.fill(); g.strokeStyle = wld.rim; g.lineWidth = 2; g.globalAlpha = alpha * 0.8; g.stroke(); g.globalAlpha = 1;
  };
  const tw = 28 * sc;
  band(ceilY, -1, [[cx - 150 * sc, tw, 60 * sc], [cx + 120 * sc, tw * 1.2, 80 * sc], [cx - 300 * sc, tw, 40 * sc], [cx + 290 * sc, tw * 0.9, 55 * sc], [cx + 420 * sc, tw, 90 * sc], [cx - 440 * sc, tw * 1.1, 70 * sc]], 0.95);
  band(x => V.h - 26 * sc - 8 * sc * Math.sin(x * 0.013), 1, [[cx - 260 * sc, tw * 1.3, 70 * sc], [cx + 330 * sc, tw, 50 * sc], [cx + 40 * sc, tw * 0.8, 30 * sc]], 0.45);
  if (showBat) { g.save(); g.translate(cx, ceilY(cx) + 30 * sc); g.scale(sc * 2.3, sc * 2.3);
  g.globalCompositeOperation = 'lighter'; g.globalAlpha = 0.8; g.drawImage(titleGlow, -44, -44, 88, 88); g.globalCompositeOperation = 'source-over'; g.globalAlpha = 1;
  g.rotate(Math.PI + Math.sin(t * 1.3) * 0.06); g.translate(0, 2); drawBat(g, sk, -1.25, { blink: (t % 4) > 3.85 });
  g.restore(); }
  g.drawImage(vignette(), 0, 0, V.w, V.h);
}
