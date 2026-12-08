// Douse particles, floating text, screen shake. Everything is in world units (metres, y up).
import { INK } from './art.js';

const MAX = 520;
export const parts = [];
export const texts = [];
export const shake = { trauma: 0, x: 0, y: 0, zoom: 0 };

const COL = {
  w: ['#f6e7c8', '#d9b98a', '#b98d5b'], b: ['#c8553d', '#a9432f', '#e9d6c0'], c: ['#c9ccd3', '#a3a8b2', '#8a8f99'],
  g: ['#bfe9ff', '#8fd2f5', '#ffffff'], s: ['#2f7f8f', '#4fa3b2', '#1f5560'], x: ['#e0473c', '#ffffff', '#9aa0a8'], r: ['#b9a48c', '#9c876f'],
};
const DUST = { w: '#e8d9bd', b: '#d9b8a2', c: '#d6d6da', g: '#e9f6ff', s: '#b8c3c8', x: '#d0c8c0', r: '#d8cbb8' };

function add(p) { if (parts.length >= MAX) parts.shift(); parts.push(p); return p; }
const rand = (a, b) => a + Math.random() * (b - a);

export function debris(x, y, mat, n, speed = 6, vx0 = 0, vy0 = 0) {
  n = Math.ceil(n * quality.k);
  const cs = COL[mat] || COL.r;
  for (let i = 0; i < n; i++) {
    const a = Math.random() * Math.PI * 2, s = rand(0.3, 1) * speed;
    add({ k: mat === 'g' ? 'shard' : 'bit', x: x + rand(-0.4, 0.4), y: y + rand(-0.4, 0.4), vx: Math.cos(a) * s + vx0 * 0.5, vy: Math.sin(a) * s + vy0 * 0.5 + 2,
      r: rand(0.07, mat === 'g' ? 0.22 : 0.18), rot: rand(0, 6), vr: rand(-12, 12), life: rand(0.9, 1.8), t: 0, col: cs[i % cs.length], g: 1 });
  }
}
export function dust(x, y, mat, n, size = 1) {
  n = Math.ceil(n * quality.k);
  for (let i = 0; i < n; i++)
    add({ k: 'dust', x: x + rand(-0.8, 0.8) * size, y: y + rand(-0.5, 0.5) * size, vx: rand(-1.4, 1.4), vy: rand(0.2, 1.6), r: rand(0.5, 1.1) * size, gr: rand(0.6, 1.4), life: rand(1.2, 2.4), t: 0, col: DUST[mat] || DUST.r });
}
export function groundDust(x, n, size = 1) {
  for (let i = 0; i < n; i++) {
    const d = Math.random() < 0.5 ? -1 : 1;
    add({ k: 'dust', x: x + rand(-0.5, 0.5), y: rand(0.1, 0.5), vx: d * rand(1.5, 5) * size, vy: rand(0, 0.8), r: rand(0.4, 0.9) * size, gr: rand(0.8, 1.6), life: rand(0.9, 1.8), t: 0, col: '#e2d3bb', drag: 2.2 });
  }
}
export function sparks(x, y, n) {
  for (let i = 0; i < n; i++) { const a = Math.random() * Math.PI * 2, s = rand(4, 12); add({ k: 'spark', x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, life: rand(0.2, 0.45), t: 0, g: 0.5 }); }
}
export function explosion(x, y, r) {
  add({ k: 'flash', x, y, r: r * 1.1, life: 0.18, t: 0 });
  add({ k: 'ring', x, y, r: r * 1.3, life: 0.45, t: 0 });
  for (let i = 0; i < 16; i++) { const a = Math.random() * 6.28, s = rand(2, 7); add({ k: 'fire', x: x + Math.cos(a) * 0.3, y: y + Math.sin(a) * 0.3, vx: Math.cos(a) * s, vy: Math.sin(a) * s + 1.5, r: rand(0.6, 1.3), life: rand(0.35, 0.7), t: 0 }); }
  for (let i = 0; i < 12; i++) add({ k: 'smoke', x: x + rand(-1, 1), y: y + rand(-0.5, 1), vx: rand(-1.5, 1.5), vy: rand(1, 3), r: rand(0.8, 1.6), gr: 1.2, life: rand(1.6, 2.8), t: 0 });
  sparks(x, y, 14);
}
// cash popups merge when they land close together, so a collapse reads as one growing number
export function cash(x, y, v) {
  for (const t of texts) if (!t.lbl && t.t < 0.5 && Math.abs(t.x - x) < 5 && Math.abs(t.y - y) < 5) { t.v += v; t.s = '+$' + t.v; t.t = Math.min(t.t, 0.12); t.big = t.v >= 60; return; }
  if (texts.filter(t => !t.lbl).length > 6) texts.splice(texts.findIndex(t => !t.lbl), 1);
  texts.push({ x, y, t: 0, life: 1.1, s: '+$' + v, v, big: v >= 60 });
}
// labels stack upward instead of piling on top of each other
export function label(x, y, s, col = '#ffffff', size = 1) {
  const live = texts.filter(t => t.lbl && t.t < 1.0);
  if (live.some(t => t.s === s)) return;
  if (live.length >= 3) texts.splice(texts.indexOf(live[0]), 1);
  const yy = Math.max(y, ...live.map(t => t.y + 2.2 * (t.size || 1)));
  texts.push({ x, y: yy, t: 0, life: 1.4, s, col, size, lbl: true });
}
// water, steam, smoke and embers
export function steam(x, y, n = 2, big = 1) {
  n = Math.ceil(n * quality.k);
  for (let i = 0; i < n; i++) add({ k: 'steam', x: x + rand(-0.3, 0.3), y: y + rand(-0.2, 0.2), vx: rand(-0.6, 0.6), vy: rand(1, 2.4), r: rand(0.25, 0.5) * big, gr: rand(1.2, 2.2), life: rand(0.7, 1.4), t: 0, drag: 1.2 });
}
export function splash(x, y, small) {
  const n = Math.ceil((small ? 2 : 5) * quality.k);
  for (let i = 0; i < n; i++) { const a = rand(0.3, 2.8), s = rand(1.5, small ? 3.5 : 5.5); add({ k: 'drop', x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, r: rand(0.04, 0.09), life: rand(0.3, 0.6), t: 0, g: 0.6 }); }
}
export function smoke(x, y, n = 1, dark = 0.5, vx = 0) {
  n = Math.ceil(n * quality.k);
  for (let i = 0; i < n; i++) add({ k: 'smoke', x: x + rand(-0.3, 0.3), y: y + rand(-0.2, 0.2), vx: vx + rand(-0.4, 0.4), vy: rand(0.8, 1.8), r: rand(0.35, 0.7), gr: rand(1.5, 2.6), life: rand(1.6, 3), t: 0, drag: 0.4, dark });
}
export function ember(x, y, tx, ty) {
  const T = rand(0.9, 1.4); add({ k: 'ember', x, y, x0: x, y0: y, tx, ty, life: T, t: 0, ph: rand(0, 6) });
}
export function flare(x, y, r = 1.5) { add({ k: 'flare', x, y, r, life: 0.5, t: 0 }); }
export function backdraft(x, y, dir) {
  for (let i = 0; i < 26; i++) { const a = (dir < 0 ? Math.PI : 0) + rand(-0.6, 0.6), s = rand(5, 12); add({ k: 'fire', x, y: y + rand(-0.5, 0.5), vx: Math.cos(a) * s, vy: Math.sin(a) * s + 1, r: rand(0.5, 1.2), life: rand(0.4, 0.8), t: 0 }); }
  add({ k: 'flash', x, y, r: 3, life: 0.25, t: 0 });
  for (let i = 0; i < 10; i++) smoke(x + dir * rand(0, 2), y + rand(0, 1), 1, 0.8, dir * 2);
}
export const quality = { k: 1 };
export function addTrauma(v) { shake.trauma = Math.min(1, shake.trauma + v); }
export function clearFx() { parts.length = 0; texts.length = 0; shake.trauma = 0; }

export function updateFx(dt) {
  for (let i = parts.length - 1; i >= 0; i--) {
    const p = parts[i];
    p.t += dt;
    if (p.t >= p.life) { parts.splice(i, 1); continue; }
    if (p.k === 'ember') { const k = p.t / p.life; p.x = p.x0 + (p.tx - p.x0) * k; p.y = p.y0 + (p.ty - p.y0) * k + Math.sin(k * Math.PI) * 2.5; continue; }
    if (p.k === 'bit' || p.k === 'shard' || p.k === 'spark' || p.k === 'drop') {
      p.vy -= 18 * (p.g || 1) * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.rot += (p.vr || 0) * dt;
      if (p.y < p.r && p.vy < 0) { p.y = p.r; p.vy *= -0.35; p.vx *= 0.6; p.vr *= 0.5; }
    } else if (p.k === 'dust' || p.k === 'smoke' || p.k === 'steam') {
      const d = p.drag || 0.8; p.vx *= Math.exp(-d * dt); p.vy *= Math.exp(-d * dt);
      p.x += p.vx * dt; p.y += p.vy * dt;
    } else if (p.k === 'fire') { p.vx *= Math.exp(-4 * dt); p.vy *= Math.exp(-4 * dt); p.vy += 3 * dt; p.x += p.vx * dt; p.y += p.vy * dt; }
  }
  for (let i = texts.length - 1; i >= 0; i--) { const t = texts[i]; t.t += dt; t.y += dt * (t.lbl ? 0.8 : 1.6); if (t.t > t.life) texts.splice(i, 1); }
  shake.trauma = Math.max(0, shake.trauma - dt * 1.6);
  const s = shake.trauma * shake.trauma, tt = performance.now() / 1000;
  shake.x = s * 0.55 * (noise(tt * 31) ); shake.y = s * 0.55 * noise(tt * 29 + 10);
  shake.zoom = Math.max(0, shake.zoom - dt * 0.6);
}
function noise(t) { return Math.sin(t) * 0.6 + Math.sin(t * 2.3 + 1.7) * 0.4; }

// draw particles: ctx is already transformed to world (scale, y flipped)
export function drawFx(g, layer) {
  for (const p of parts) {
    const k = p.t / p.life;
    const back = p.k === 'dust' || p.k === 'smoke';
    if (layer === 'back' && !back) continue;
    if (layer === 'front' && back) continue;
    if (p.k === 'bit' || p.k === 'shard') {
      g.save(); g.translate(p.x, p.y); g.rotate(p.rot); g.globalAlpha = k > 0.7 ? (1 - k) / 0.3 : 1;
      g.fillStyle = p.col;
      if (p.k === 'shard') { g.beginPath(); g.moveTo(-p.r, -p.r * 0.6); g.lineTo(p.r, 0); g.lineTo(-p.r * 0.3, p.r * 0.7); g.closePath(); g.fill(); g.strokeStyle = 'rgba(255,255,255,0.9)'; g.lineWidth = 0.03; g.stroke(); }
      else { g.fillRect(-p.r, -p.r * 0.7, p.r * 2, p.r * 1.4); g.strokeStyle = INK; g.lineWidth = 0.035; g.strokeRect(-p.r, -p.r * 0.7, p.r * 2, p.r * 1.4); }
      g.restore();
    } else if (p.k === 'dust' || p.k === 'smoke') {
      const r = p.r * (1 + k * p.gr);
      g.globalAlpha = (p.k === 'smoke' ? 0.55 : 0.75) * (1 - k) * (k < 0.1 ? k / 0.1 : 1);
      g.fillStyle = p.k === 'smoke' ? (p.dark > 0.6 ? '#2e2a36' : p.dark > 0.3 ? '#4a4555' : '#7a7486') : p.col;
      g.beginPath(); g.arc(p.x, p.y, r, 0, 7); g.fill();
      g.globalAlpha = 1;
    } else if (p.k === 'steam') {
      const r = p.r * (1 + k * p.gr);
      g.globalAlpha = 0.6 * (1 - k) * (k < 0.15 ? k / 0.15 : 1); g.fillStyle = '#f4f7fb';
      g.beginPath(); g.arc(p.x, p.y, r, 0, 7); g.fill(); g.globalAlpha = 1;
    } else if (p.k === 'drop') {
      g.globalAlpha = 1 - k; g.fillStyle = '#cfefff'; g.beginPath(); g.arc(p.x, p.y, p.r, 0, 7); g.fill(); g.globalAlpha = 1;
    } else if (p.k === 'ember') {
      g.globalAlpha = 1 - k * 0.5; g.fillStyle = Math.sin(p.t * 30 + p.ph) > 0 ? '#ffd23f' : '#ff7a1f';
      g.beginPath(); g.arc(p.x, p.y, 0.09, 0, 7); g.fill(); g.globalAlpha = 1;
    } else if (p.k === 'flare') {
      g.globalAlpha = (1 - k) * 0.7; g.fillStyle = '#ffd27a'; g.beginPath(); g.arc(p.x, p.y, p.r * (0.5 + k), 0, 7); g.fill(); g.globalAlpha = 1;
    } else if (p.k === 'spark') {
      g.strokeStyle = k < 0.5 ? '#fff6b0' : '#ffb03a'; g.lineWidth = 0.07; g.globalAlpha = 1 - k;
      g.beginPath(); g.moveTo(p.x, p.y); g.lineTo(p.x - p.vx * 0.03, p.y - p.vy * 0.03); g.stroke(); g.globalAlpha = 1;
    } else if (p.k === 'fire') {
      g.globalAlpha = 1 - k; g.fillStyle = k < 0.3 ? '#fff3a8' : k < 0.6 ? '#ffaa33' : '#e8502f';
      g.beginPath(); g.arc(p.x, p.y, p.r * (1 - k * 0.5), 0, 7); g.fill(); g.globalAlpha = 1;
    } else if (p.k === 'flash') {
      g.globalAlpha = 1 - k; g.fillStyle = '#fffbe0'; g.beginPath(); g.arc(p.x, p.y, p.r * (0.6 + k), 0, 7); g.fill(); g.globalAlpha = 1;
    } else if (p.k === 'ring') {
      g.globalAlpha = (1 - k) * 0.8; g.strokeStyle = '#ffffff'; g.lineWidth = 0.25 * (1 - k);
      g.beginPath(); g.arc(p.x, p.y, p.r * (0.3 + k * 1.4), 0, 7); g.stroke(); g.globalAlpha = 1;
    }
  }
}
