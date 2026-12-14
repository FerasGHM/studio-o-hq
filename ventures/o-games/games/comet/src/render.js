// Canvas drawing: backgrounds, planets, hazards, comet, effects. All art is vector, drawn in code.
import { posAt, ringActive, sweeperPos, SPEED } from './sim.js';

export const THEMES = [
  { name: 'Dawn Belt', base: '#0c1533', glows: [['#ff9e7a', 0.15, 0.95, 0.75, 0.55], ['#2fb3b0', 0.9, 0.1, 0.6, 0.35], ['#6c4bd6', 0.55, 0.45, 0.5, 0.18]],
    planets: [['#ffd1a8', '#ff8a65'], ['#ffe3a3', '#f0a04b'], ['#a8f0e0', '#36a8a0'], ['#ffb3b3', '#e0607e'], ['#d9c7ff', '#8a6be0']], ring: '255,226,198' },
  { name: 'Rose Nebula', base: '#170b28', glows: [['#d8439a', 0.2, 0.25, 0.75, 0.5], ['#7b3fe0', 0.85, 0.8, 0.7, 0.45], ['#ff8fb8', 0.7, 0.2, 0.4, 0.22]],
    planets: [['#ffc4e4', '#e8579d'], ['#e2c6ff', '#9a5ef0'], ['#ffd6c2', '#ff7f6e'], ['#c9f2ff', '#7a8fe8'], ['#ffe9a8', '#ef9a5a']], ring: '255,208,236' },
  { name: 'Ion Deep', base: '#040913', glows: [['#1ab0c8', 0.1, 0.2, 0.7, 0.42], ['#3550ff', 0.9, 0.85, 0.75, 0.45], ['#c9f24a', 0.75, 0.15, 0.35, 0.12]],
    planets: [['#b5f6ff', '#29a3c9'], ['#c8d4ff', '#5468f0'], ['#effc9c', '#a4c22b'], ['#a6ffe0', '#1fb889'], ['#e5ccff', '#8f5cf5']], ring: '200,246,255' },
];
export const VIEW = { rot: 0 }; // screen rotation compensation for upright faces/flags
export const HAZARD = '#ff3f6c', STAR = '#ffd34d', GOAL = ['#c8ffd9', '#2fcf7a'];

export const SKINS = [
  { id: 'spark', name: 'Spark', need: 0, body: '#fff6e2', glow: '255,206,120', tail: ['#ffd27a', '#ff7a5c'] },
  { id: 'mint', name: 'Mint', need: 6, body: '#eafff6', glow: '120,255,200', tail: ['#7dffc6', '#2bb0a0'] },
  { id: 'berry', name: 'Berry', need: 12, body: '#ffe8f4', glow: '255,120,190', tail: ['#ff8fd0', '#9b4dff'] },
  { id: 'frost', name: 'Frost', need: 20, body: '#eef8ff', glow: '140,210,255', tail: ['#9fe3ff', '#4f7dff'] },
  { id: 'ember', name: 'Ember', need: 30, body: '#fff0d6', glow: '255,140,60', tail: ['#ffb03b', '#ff3d3d'], hat: 'horns' },
  { id: 'lime', name: 'Zest', need: 40, body: '#f8ffe0', glow: '200,255,90', tail: ['#d9ff5c', '#4fd16b'] },
  { id: 'shades', name: 'Cool Kip', need: 52, body: '#fff6e2', glow: '255,206,120', tail: ['#ffd27a', '#ff7a5c'], hat: 'shades' },
  { id: 'royal', name: 'Royal', need: 64, body: '#fff8e8', glow: '255,215,90', tail: ['#ffe066', '#ffa600'], hat: 'crown' },
  { id: 'void', name: 'Void', need: 80, body: '#2a2440', glow: '170,120,255', tail: ['#b48cff', '#3a1c7a'], eyes: '#e9dcff' },
  { id: 'prism', name: 'Prism', need: 100, body: '#ffffff', glow: '255,255,255', tail: ['rainbow'], hat: 'halo' },
  { id: 'gold', name: 'Gold Kip', need: 135, body: '#ffe9a0', glow: '255,200,60', tail: ['#ffd34d', '#ff9f1a'], hat: 'crown' },
];

// ---------- background ----------
const bgCache = new Map();
function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }
export function background(world, w, h, dpr) {
  const key = world + ':' + w + ':' + h + ':' + dpr;
  if (bgCache.has(key)) return bgCache.get(key);
  bgCache.clear();
  const th = THEMES[world];
  const c = document.createElement('canvas'); c.width = Math.ceil(w * dpr); c.height = Math.ceil(h * dpr);
  const g = c.getContext('2d'); g.scale(dpr, dpr);
  g.fillStyle = th.base; g.fillRect(0, 0, w, h);
  const D = Math.max(w, h);
  for (const [col, x, y, r, a] of th.glows) {
    const gr = g.createRadialGradient(x * w, y * h, 0, x * w, y * h, r * D);
    gr.addColorStop(0, hexA(col, a)); gr.addColorStop(0.5, hexA(col, a * 0.35)); gr.addColorStop(1, hexA(col, 0));
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
  }
  // faint dust bands
  const r = rng(world * 99 + 7);
  for (let i = 0; i < 26; i++) {
    const x = r() * w, y = r() * h, rad = (0.05 + r() * 0.16) * D;
    const gr = g.createRadialGradient(x, y, 0, x, y, rad);
    gr.addColorStop(0, `rgba(255,255,255,${0.018 + r() * 0.02})`); gr.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = gr; g.fillRect(x - rad, y - rad, rad * 2, rad * 2);
  }
  // vignette
  const vg = g.createRadialGradient(w / 2, h / 2, D * 0.3, w / 2, h / 2, D * 0.75);
  vg.addColorStop(0, 'rgba(0,0,0,0)'); vg.addColorStop(1, 'rgba(0,0,0,0.45)');
  g.fillStyle = vg; g.fillRect(0, 0, w, h);
  bgCache.set(key, c);
  return c;
}
function hexA(hex, a) { const n = parseInt(hex.slice(1), 16); return `rgba(${n >> 16},${(n >> 8) & 255},${n & 255},${a})`; }

const STARFIELD = (() => { const r = rng(42), a = []; for (let i = 0; i < 160; i++) a.push([r(), r(), 0.3 + r() * 1.2, r(), i % 3]); return a; })();
export function drawStarfield(g, w, h, camX, camY, time) {
  for (const [x, y, s, ph, layer] of STARFIELD) {
    const par = 0.03 + layer * 0.03;
    const px = ((x * w * 1.3 - camX * par) % w + w) % w, py = ((y * h * 1.3 - camY * par) % h + h) % h;
    const tw = 0.45 + 0.55 * Math.sin(time * (0.8 + ph * 2) + ph * 20);
    g.globalAlpha = 0.25 + 0.5 * tw * (layer + 1) / 3;
    g.fillStyle = '#fff';
    g.fillRect(px, py, s, s);
  }
  g.globalAlpha = 1;
}

// ---------- planets ----------
function planetBody(g, p, i, x, y, world) {
  const th = THEMES[world];
  const [hi, lo] = p.goal ? GOAL : th.planets[(i * 3 + 1) % th.planets.length];
  const r = p.r;
  // soft glow
  const glow = g.createRadialGradient(x, y, r * 0.8, x, y, r * 2.2);
  glow.addColorStop(0, hexA(lo, p.goal ? 0.45 : 0.25)); glow.addColorStop(1, hexA(lo, 0));
  g.fillStyle = glow; g.beginPath(); g.arc(x, y, r * 2.2, 0, 7); g.fill();
  // body
  const gr = g.createRadialGradient(x - r * 0.35, y - r * 0.4, r * 0.1, x, y, r * 1.05);
  gr.addColorStop(0, hi); gr.addColorStop(1, lo);
  g.fillStyle = gr; g.beginPath(); g.arc(x, y, r, 0, 7); g.fill();
  // surface detail, clipped
  g.save(); g.beginPath(); g.arc(x, y, r, 0, 7); g.clip();
  const kind = p.goal ? 3 : (i * 7 + world) % 3;
  if (kind === 0) { // bands
    g.strokeStyle = 'rgba(255,255,255,0.18)'; g.lineWidth = r * 0.16;
    for (let k = -2; k <= 2; k++) { g.beginPath(); g.ellipse(x, y + k * r * 0.38, r * 1.3, r * 0.12, 0.12, 0, 7); g.stroke(); }
  } else if (kind === 1) { // craters
    const rr = rng(i * 13 + world);
    g.fillStyle = 'rgba(0,0,0,0.12)';
    for (let k = 0; k < 5; k++) { const a = rr() * 7, d = rr() * r * 0.7, cr = r * (0.1 + rr() * 0.18); g.beginPath(); g.arc(x + Math.cos(a) * d, y + Math.sin(a) * d, cr, 0, 7); g.fill(); }
  } else if (kind === 2) { // swirl spot
    g.fillStyle = 'rgba(255,255,255,0.2)'; g.beginPath(); g.ellipse(x + r * 0.3, y + r * 0.25, r * 0.32, r * 0.18, -0.3, 0, 7); g.fill();
  }
  // terminator shade
  const sh = g.createLinearGradient(x - r, y - r, x + r, y + r);
  sh.addColorStop(0.45, 'rgba(10,5,30,0)'); sh.addColorStop(1, 'rgba(10,5,30,0.35)');
  g.fillStyle = sh; g.fillRect(x - r, y - r, r * 2, r * 2);
  g.restore();
  // rim light
  g.strokeStyle = 'rgba(255,255,255,0.35)'; g.lineWidth = 1.5; g.beginPath(); g.arc(x, y, r - 0.75, Math.PI * 1.05, Math.PI * 1.6); g.stroke();
}

const planetCache = new Map();
export function drawPlanet(g, p, i, x, y, world, t, opts) {
  const r = p.r;
  // static body is cached as a sprite at the current device scale (perf: gradients per frame were the hot spot)
  const m = g.getTransform(), sc = Math.max(0.5, Math.round(Math.hypot(m.a, m.b) * 4) / 4);
  const key = world + ':' + i + ':' + r + ':' + (p.goal ? 1 : 0) + ':' + sc;
  let spr = planetCache.get(key);
  if (!spr) {
    if (planetCache.size > 400) planetCache.clear();
    const R = r * 2.2 + 2, size = Math.ceil(R * 2 * sc);
    spr = document.createElement('canvas'); spr.width = spr.height = size;
    const c = spr.getContext('2d'); c.scale(sc, sc); c.translate(R, R);
    planetBody(c, p, i, 0, 0, world);
    spr.R = R; planetCache.set(key, spr);
  }
  g.drawImage(spr, x - spr.R, y - spr.R, spr.R * 2, spr.R * 2);
  if (p.goal) { // beacon flag
    const bob = Math.sin(t * 3) * 2;
    g.strokeStyle = '#ffffff'; g.lineWidth = 2.5; g.lineCap = 'round';
    g.save(); g.translate(x, y); g.rotate(VIEW.rot);
    g.beginPath(); g.moveTo(0, -r + 2); g.lineTo(0, -r - 22); g.stroke();
    g.fillStyle = '#ffffff'; g.beginPath(); g.moveTo(0, -r - 22); g.quadraticCurveTo(10, -r - 22 + bob, 18, -r - 16 + bob); g.lineTo(0, -r - 11); g.fill();
    g.restore();
  }
}

export function drawRing(g, p, x, y, world, t, state) {
  // state: 'current' | 'target' | 'idle' | 'done'
  const th = THEMES[world];
  const active = ringActive(p, t);
  const col = p.goal ? '170,255,200' : th.ring;
  let a = state === 'current' ? 0.5 : state === 'idle' ? 0.32 : 0.45;
  if (!active) a = 0.1;
  g.save();
  g.strokeStyle = `rgba(${col},${a})`;
  g.lineWidth = p.goal ? 3 : 2.2;
  const dash = 10, gap = 9;
  g.setLineDash([dash, gap]);
  g.lineDashOffset = -(t * 30 * (p.s || 1)) % (dash + gap);
  g.beginPath(); g.arc(x, y, p.o, 0, 7); g.stroke();
  g.setLineDash([]);
  if (p.pulse) { // timer arc shows when the ring will switch
    const { on, off, ph = 0 } = p.pulse; const per = on + off; const c = (t + ph * per) % per;
    const frac = c < on ? 1 - c / on : (c - on) / off;
    g.strokeStyle = active ? `rgba(${col},0.9)` : 'rgba(255,255,255,0.25)';
    g.lineWidth = 3.5; g.beginPath(); g.arc(x, y, p.o + 7, -Math.PI / 2, -Math.PI / 2 + frac * Math.PI * 2); g.stroke();
  }
  if (p.rev) { // flip markers
    g.fillStyle = `rgba(${col},0.85)`;
    for (let k = 0; k < 4; k++) {
      const an = k * Math.PI / 2 + t * 0.6;
      const cx = x + Math.cos(an) * p.o, cy = y + Math.sin(an) * p.o;
      g.save(); g.translate(cx, cy); g.rotate(an);
      g.beginPath(); g.moveTo(-5, -6); g.lineTo(0, 0); g.lineTo(-5, 6); g.moveTo(5, -6); g.lineTo(0, 0); g.lineTo(5, 6);
      g.strokeStyle = `rgba(${col},0.9)`; g.lineWidth = 2.2; g.stroke(); g.restore();
    }
  }
  g.restore();
}

export function drawMine(g, x, y, r, t, seed = 0) {
  const glow = g.createRadialGradient(x, y, r * 0.3, x, y, r * 2);
  glow.addColorStop(0, 'rgba(255,63,108,0.35)'); glow.addColorStop(1, 'rgba(255,63,108,0)');
  g.fillStyle = glow; g.beginPath(); g.arc(x, y, r * 2, 0, 7); g.fill();
  g.save(); g.translate(x, y); g.rotate(t * 1.6 + seed);
  g.fillStyle = HAZARD; g.beginPath();
  const n = 9;
  for (let k = 0; k < n * 2; k++) { const a = k / (n * 2) * Math.PI * 2, rr = k % 2 ? r * 0.62 : r * 1.05; g.lineTo(Math.cos(a) * rr, Math.sin(a) * rr); }
  g.closePath(); g.fill();
  g.fillStyle = '#ff9db5'; g.beginPath(); g.arc(-r * 0.15, -r * 0.15, r * 0.3, 0, 7); g.fill();
  g.restore();
}

export function drawHole(g, h, t) {
  const R = h.r * 3.2;
  const halo = g.createRadialGradient(h.x, h.y, h.r, h.x, h.y, R * 1.6);
  halo.addColorStop(0, 'rgba(160,110,255,0.35)'); halo.addColorStop(0.5, 'rgba(90,60,200,0.12)'); halo.addColorStop(1, 'rgba(60,30,150,0)');
  g.fillStyle = halo; g.beginPath(); g.arc(h.x, h.y, R * 1.6, 0, 7); g.fill();
  g.save(); g.translate(h.x, h.y);
  for (let k = 0; k < 3; k++) { // swirling accretion arcs
    g.rotate(t * (0.9 + k * 0.3));
    g.strokeStyle = `rgba(${k ? '255,190,120' : '200,160,255'},${0.5 - k * 0.12})`;
    g.lineWidth = 2.5 - k * 0.5;
    g.beginPath(); g.ellipse(0, 0, h.r * (1.5 + k * 0.45), h.r * (1.2 + k * 0.4), 0, 0, Math.PI * 1.2); g.stroke();
  }
  g.restore();
  g.fillStyle = '#000'; g.beginPath(); g.arc(h.x, h.y, h.r, 0, 7); g.fill();
  g.strokeStyle = 'rgba(255,200,140,0.8)'; g.lineWidth = 1.5; g.beginPath(); g.arc(h.x, h.y, h.r + 1, 0, 7); g.stroke();
}

export function drawWorm(g, x, y, r, t, exit) {
  g.save(); g.translate(x, y);
  const col = exit ? '120,240,255' : '200,120,255';
  const halo = g.createRadialGradient(0, 0, 0, 0, 0, r * 1.8);
  halo.addColorStop(0, `rgba(${col},0.55)`); halo.addColorStop(1, `rgba(${col},0)`);
  g.fillStyle = halo; g.beginPath(); g.arc(0, 0, r * 1.8, 0, 7); g.fill();
  for (let k = 0; k < 4; k++) {
    g.rotate((exit ? -1 : 1) * (t * 2 + k));
    g.strokeStyle = `rgba(${col},${0.9 - k * 0.18})`; g.lineWidth = 2.5;
    g.beginPath(); g.arc(0, 0, r * (1 - k * 0.2), 0, Math.PI * 1.3); g.stroke();
  }
  g.fillStyle = '#0b0620'; g.beginPath(); g.arc(0, 0, r * 0.28, 0, 7); g.fill();
  g.restore();
}

export function drawStarPickup(g, x, y, t, i) {
  const bob = Math.sin(t * 2.5 + i * 2) * 3;
  const s = 11;
  const glow = g.createRadialGradient(x, y + bob, 0, x, y + bob, s * 2.4);
  glow.addColorStop(0, 'rgba(255,211,77,0.5)'); glow.addColorStop(1, 'rgba(255,211,77,0)');
  g.fillStyle = glow; g.beginPath(); g.arc(x, y + bob, s * 2.4, 0, 7); g.fill();
  starPath(g, x, y + bob, s, s * 0.48, Math.sin(t * 1.5 + i) * 0.2);
  g.fillStyle = STAR; g.fill();
  g.strokeStyle = '#fff3c4'; g.lineWidth = 1.5; g.stroke();
}
export function starPath(g, x, y, R, r, rot = 0) {
  g.beginPath();
  for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + rot + k * Math.PI / 5, rr = k % 2 ? r : R; g.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr); }
  g.closePath();
}

// ---------- comet ----------
export function drawTail(g, trail, skin, t, wm = 1) {
  const n = trail.length; if (n < 2) return;
  const rainbow = skin.tail[0] === 'rainbow';
  g.save(); g.lineCap = 'round'; g.lineJoin = 'round'; g.globalCompositeOperation = 'lighter';
  for (let i = 1; i < n; i++) {
    const f = i / n;
    g.strokeStyle = rainbow ? `hsla(${(t * 120 + i * 9) % 360},90%,70%,${f * 0.9})` : mix(skin.tail[1], skin.tail[0], f, f * 0.9);
    g.lineWidth = (2 + f * 14) * wm;
    g.beginPath(); g.moveTo(trail[i - 1][0], trail[i - 1][1]); g.lineTo(trail[i][0], trail[i][1]); g.stroke();
  }
  g.restore();
}
function mix(a, b, f, alpha) {
  const A = parseInt(a.slice(1), 16), B = parseInt(b.slice(1), 16);
  const r = Math.round((A >> 16) * (1 - f) + (B >> 16) * f), gg = Math.round(((A >> 8) & 255) * (1 - f) + ((B >> 8) & 255) * f), bb = Math.round((A & 255) * (1 - f) + (B & 255) * f);
  return `rgba(${r},${gg},${bb},${alpha})`;
}
export function drawComet(g, x, y, vx, vy, skin, t, squash = 0, blink = false) {
  const R = 11;
  const glow = g.createRadialGradient(x, y, R * 0.5, x, y, R * 3);
  glow.addColorStop(0, `rgba(${skin.glow},0.55)`); glow.addColorStop(1, `rgba(${skin.glow},0)`);
  g.fillStyle = glow; g.beginPath(); g.arc(x, y, R * 3, 0, 7); g.fill();
  const ang = Math.atan2(vy, vx);
  g.save(); g.translate(x, y); g.rotate(ang);
  g.scale(1 + squash * 0.35, 1 - squash * 0.25);
  const body = g.createRadialGradient(-R * 0.3, -R * 0.35, 1, 0, 0, R);
  body.addColorStop(0, '#ffffff'); body.addColorStop(1, skin.body);
  g.fillStyle = body; g.beginPath(); g.arc(0, 0, R, 0, 7); g.fill();
  g.restore();
  // face stays upright, eyes look along travel
  const lx = Math.cos(ang - VIEW.rot) * 2.2, ly = Math.sin(ang - VIEW.rot) * 2.2;
  const eye = skin.eyes || '#1b1530';
  g.save(); g.translate(x, y); g.rotate(VIEW.rot);
  if (skin.hat === 'shades') {
    g.fillStyle = '#15121f'; roundRect(g, -9 + lx, -5 + ly, 8, 5.5, 2); roundRect(g, 1 + lx, -5 + ly, 8, 5.5, 2);
    g.fillRect(-1.5 + lx, -4 + ly, 3, 1.5);
  } else if (blink) {
    g.strokeStyle = eye; g.lineWidth = 1.8; g.beginPath(); g.moveTo(-6 + lx, -2 + ly); g.lineTo(-2 + lx, -2 + ly); g.moveTo(2 + lx, -2 + ly); g.lineTo(6 + lx, -2 + ly); g.stroke();
  } else {
    g.fillStyle = eye;
    g.beginPath(); g.ellipse(-4 + lx, -2 + ly, 2.2, 3, 0, 0, 7); g.fill();
    g.beginPath(); g.ellipse(4 + lx, -2 + ly, 2.2, 3, 0, 0, 7); g.fill();
    g.fillStyle = '#fff'; g.fillRect(-4.6 + lx, -3.8 + ly, 1.3, 1.3); g.fillRect(3.4 + lx, -3.8 + ly, 1.3, 1.3);
  }
  // cheeks
  g.fillStyle = 'rgba(255,120,140,0.35)'; g.beginPath(); g.arc(-6.5 + lx * 0.5, 2.5 + ly * 0.5, 2, 0, 7); g.arc(6.5 + lx * 0.5, 2.5 + ly * 0.5, 2, 0, 7); g.fill();
  if (skin.hat === 'crown') {
    g.fillStyle = '#ffd34d'; g.beginPath(); g.moveTo(-7, -9); g.lineTo(-7, -16); g.lineTo(-3.5, -12); g.lineTo(0, -18); g.lineTo(3.5, -12); g.lineTo(7, -16); g.lineTo(7, -9); g.closePath(); g.fill();
  } else if (skin.hat === 'horns') {
    g.fillStyle = '#ff5a3d'; g.beginPath(); g.moveTo(-8, -7); g.quadraticCurveTo(-12, -15, -6, -17); g.quadraticCurveTo(-8, -12, -4, -9); g.fill();
    g.beginPath(); g.moveTo(8, -7); g.quadraticCurveTo(12, -15, 6, -17); g.quadraticCurveTo(8, -12, 4, -9); g.fill();
  } else if (skin.hat === 'halo') {
    g.strokeStyle = `hsl(${(t * 120) % 360},90%,75%)`; g.lineWidth = 2; g.beginPath(); g.ellipse(0, -16, 8, 2.8, 0, 0, 7); g.stroke();
  }
  g.restore();
}
function roundRect(g, x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.fill(); }

// Aim guide: a short dotted tangent line, used in world 1.
export function drawAim(g, x, y, a, dir, len, t) {
  const vx = -Math.sin(a) * dir, vy = Math.cos(a) * dir;
  g.fillStyle = 'rgba(255,255,255,0.5)';
  const off = (t * 60) % 18;
  for (let d = 18 + off; d < len; d += 18) {
    const f = 1 - d / len;
    g.globalAlpha = 0.55 * f;
    g.beginPath(); g.arc(x + vx * d, y + vy * d, 2.2, 0, 7); g.fill();
  }
  g.globalAlpha = 1;
}

export { posAt, ringActive, sweeperPos, SPEED };

// Predicted flight: dots along the real simulated path (bends round black holes, follows warps).
export function drawPath(g, pts, t, alpha = 0.55) {
  const n = pts.length; if (!n) return;
  g.fillStyle = '#ffffff';
  for (let i = 0; i < n; i++) {
    const f = 1 - i / n;
    g.globalAlpha = alpha * (0.25 + 0.75 * f);
    g.beginPath(); g.arc(pts[i][0], pts[i][1], 2.3, 0, 7); g.fill();
  }
  g.globalAlpha = 1;
}
