// Douse art: code-painted "storybook dollhouse" style with ink outlines. Everything here draws in world
// units (metres, y up) onto a context already transformed by the renderer, or builds cached sprites.
export const INK = '#2b2340';

export const THEMES = {
  dusk: { sky: ['#2e2a5c', '#8c4f7d', '#f29a6b'], far: '#5b4a7a', mid: '#3f3560', ground: '#3b3446', walk: '#6a6274', glow: '#ffb36b', stars: 0.2, moon: false, sun: true },
  evening: { sky: ['#1f2350', '#5d4a8a', '#d9788a'], far: '#4a3f72', mid: '#352d58', ground: '#38324a', walk: '#5f586e', glow: '#ff9f7a', stars: 0.4, moon: true },
  dock: { sky: ['#0f1a33', '#1f3a5c', '#3e6a80'], far: '#24405a', mid: '#182c44', ground: '#2a3340', walk: '#4a5562', glow: '#ffd27a', stars: 0.7, moon: true, sea: '#1d3d57' },
  night: { sky: ['#0b0d24', '#1c1f4a', '#3a2c66'], far: '#262b55', mid: '#1a1d3d', ground: '#25243a', walk: '#45435c', glow: '#ffd27a', stars: 1, moon: true },
};
export const shade = (hex, amt) => {
  const n = parseInt(hex.slice(1), 16), r = Math.max(0, Math.min(255, (n >> 16) + amt)), g = Math.max(0, Math.min(255, ((n >> 8) & 255) + amt)), b = Math.max(0, Math.min(255, (n & 255) + amt));
  return '#' + ((1 << 24) | (r << 16) | (g << 8) | b).toString(16).slice(1);
};
const rnd = seed => () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; };
const mk = (w, h) => { const c = document.createElement('canvas'); c.width = Math.max(1, Math.ceil(w)); c.height = Math.max(1, Math.ceil(h)); return c; };

// ---------------- background (screen space)
export function backgroundTex(theme, W, H, groundY, seed) {
  const T = THEMES[theme], c = mk(W, H), g = c.getContext('2d'), R = rnd(seed || 7);
  const sky = g.createLinearGradient(0, 0, 0, groundY);
  sky.addColorStop(0, T.sky[0]); sky.addColorStop(0.62, T.sky[1]); sky.addColorStop(1, T.sky[2]);
  g.fillStyle = sky; g.fillRect(0, 0, W, groundY + 2);
  // stars
  g.fillStyle = '#fff';
  for (let i = 0; i < 140 * T.stars; i++) { const x = R() * W, y = R() * groundY * 0.6, s = R() * 1.6 + 0.4; g.globalAlpha = 0.3 + R() * 0.6; g.fillRect(x, y, s, s); }
  g.globalAlpha = 1;
  const u = Math.min(W, H) / 540;
  if (T.moon) { const mx = W * 0.82, my = groundY * 0.2, mr = 26 * u; g.fillStyle = '#fff5d6'; g.beginPath(); g.arc(mx, my, mr, 0, 7); g.fill(); g.globalCompositeOperation = 'destination-out'; g.beginPath(); g.arc(mx + mr * 0.45, my - mr * 0.2, mr * 0.85, 0, 7); g.fill(); g.globalCompositeOperation = 'source-over'; }
  if (T.sun) { const gr = g.createRadialGradient(W * 0.78, groundY * 0.92, 4, W * 0.78, groundY * 0.92, 140 * u); gr.addColorStop(0, 'rgba(255,214,150,.9)'); gr.addColorStop(1, 'rgba(255,170,110,0)'); g.fillStyle = gr; g.fillRect(0, 0, W, groundY); }
  // far skyline with lit windows
  const layer = (col, hmin, hmax, wmin, wmax, lit) => {
    let x = -20;
    while (x < W) {
      const w = (wmin + R() * (wmax - wmin)) * u, h = (hmin + R() * (hmax - hmin)) * u;
      g.fillStyle = col; g.fillRect(x, groundY - h, w, h);
      if (R() < 0.3) { g.fillRect(x + w * 0.3, groundY - h - 10 * u, w * 0.15, 10 * u); }
      if (lit) for (let yy = groundY - h + 8 * u; yy < groundY - 10 * u; yy += 12 * u) for (let xx = x + 5 * u; xx < x + w - 6 * u; xx += 9 * u) if (R() < lit) { g.fillStyle = R() < 0.7 ? 'rgba(255,214,140,.55)' : 'rgba(170,210,255,.4)'; g.fillRect(xx, yy, 4 * u, 5 * u); }
      x += w + R() * 6 * u;
    }
  };
  layer(T.far, 60, 200, 40, 90, theme === 'night' ? 0.35 : 0.12);
  if (T.sea) { g.fillStyle = T.sea; g.fillRect(0, groundY - 26 * u, W, 26 * u); g.fillStyle = 'rgba(255,255,255,.12)'; for (let i = 0; i < 60; i++) g.fillRect(R() * W, groundY - R() * 24 * u, 10 * u, 1.5 * u); }
  layer(T.mid, 30, 110, 50, 120, theme === 'night' ? 0.25 : 0.08);
  // ground: street and kerb
  g.fillStyle = T.ground; g.fillRect(0, groundY, W, H - groundY);
  g.fillStyle = T.walk; g.fillRect(0, groundY, W, 7 * u);
  g.fillStyle = 'rgba(255,255,255,.12)'; for (let x = 0; x < W; x += 60 * u) g.fillRect(x, groundY + 28 * u, 28 * u, 3 * u);
  return c;
}

// ---------------- building pieces (world units, y up). Called once per level into the base layer.
const WALLPAPER = [
  ['#f4d9b0', '#e9c58f'], ['#cfe3d8', '#b3d1c1'], ['#f2c9c4', '#e6aea6'], ['#d8d3ef', '#c2badf'], ['#f5e7b8', '#e8d48d'], ['#c9dcef', '#adc8e3'],
];
const FACADE = { wood: ['#c9d8e8', '#a9bfd6'], brick: ['#c0553f', '#a3432f'], concrete: ['#b7bcc7', '#9ba1ae'] };
export function drawRoom(g, x, y, w, h, style) {
  const [a, b] = WALLPAPER[style % WALLPAPER.length];
  g.fillStyle = a; g.fillRect(x, y, w, h);
  g.fillStyle = b;
  const kind = style % 3;
  if (kind === 0) for (let xx = x + 0.15; xx < x + w; xx += 0.5) g.fillRect(xx, y, 0.12, h);
  else if (kind === 1) for (let yy = y + 0.3; yy < y + h; yy += 0.5) for (let xx = x + ((yy * 2 | 0) % 2) * 0.25 + 0.1; xx < x + w; xx += 0.5) { g.beginPath(); g.arc(xx, yy, 0.05, 0, 7); g.fill(); }
  else { for (let xx = x + 0.2; xx < x + w; xx += 0.6) { g.beginPath(); g.moveTo(xx, y + h); g.lineTo(xx + 0.3, y + h - 0.3); g.lineTo(xx, y + h - 0.6); g.lineTo(xx - 0.3, y + h - 0.3); g.closePath(); g.fill(); } }
  // skirting and ceiling shadow
  g.fillStyle = 'rgba(60,40,60,.18)'; g.fillRect(x, y + h - 0.25, w, 0.25);
  g.fillStyle = shade(b, -40); g.fillRect(x, y, w, 0.12);
  // a picture or a lamp, deterministic per room
  const R = rnd(Math.floor(x * 13 + y * 7) + 3);
  if (w > 2.4 && R() < 0.8) {
    const px = x + 0.6 + R() * (w - 1.8), py = y + 1.5;
    g.fillStyle = INK; g.fillRect(px - 0.04, py - 0.04, 0.78, 0.58); g.fillStyle = ['#7fb3d5', '#f2b66b', '#9fd39b'][(R() * 3) | 0]; g.fillRect(px, py, 0.7, 0.5);
    g.fillStyle = 'rgba(255,255,255,.35)'; g.beginPath(); g.moveTo(px, py); g.lineTo(px + 0.35, py + 0.3); g.lineTo(px + 0.7, py); g.fill();
  }
}
export function drawSlab(g, x, y, w, h, mat) {
  if (mat === 'wood') { g.fillStyle = '#9a6a43'; g.fillRect(x, y, w, h); g.fillStyle = '#b98257'; g.fillRect(x, y + h * 0.55, w, h * 0.45); g.fillStyle = 'rgba(43,35,64,.35)'; for (let xx = x + 0.4; xx < x + w; xx += 0.9) g.fillRect(xx, y + h * 0.55, 0.04, h * 0.45); }
  else { g.fillStyle = mat === 'brick' ? '#8d8a94' : '#a3a8b4'; g.fillRect(x, y, w, h); g.fillStyle = 'rgba(255,255,255,.18)'; g.fillRect(x, y + h - 0.08, w, 0.08); }
  g.strokeStyle = INK; g.lineWidth = 0.05; g.beginPath(); g.moveTo(x, y); g.lineTo(x + w, y); g.moveTo(x, y + h); g.lineTo(x + w, y + h); g.stroke();
}
export function drawWallStrip(g, x, y, w, h, mat) {
  const [a, b] = FACADE[mat];
  g.fillStyle = a; g.fillRect(x, y, w, h);
  g.fillStyle = b;
  if (mat === 'wood') for (let yy = y + 0.25; yy < y + h; yy += 0.3) g.fillRect(x, yy, w, 0.05);
  else if (mat === 'brick') for (let yy = y; yy < y + h; yy += 0.2) { g.fillRect(x, yy, w, 0.03); g.fillRect(x + ((yy * 5 | 0) % 2 ? 0.1 : 0.3), yy, 0.03, 0.2); }
  else for (let yy = y + 0.6; yy < y + h; yy += 1.5) g.fillRect(x, yy, w, 0.05);
  g.strokeStyle = INK; g.lineWidth = 0.05; g.strokeRect(x, y, w, h);
}
export function drawIWall(g, x, y, w, h) {
  g.fillStyle = '#e8ddd0'; g.fillRect(x, y, w, h); g.fillStyle = '#d6c8b6'; g.fillRect(x + w * 0.6, y, w * 0.4, h);
  g.strokeStyle = INK; g.lineWidth = 0.05; g.strokeRect(x, y, w, h);
}
export function drawDoorFrame(g, x, y, w, h) {
  g.fillStyle = '#7c5434'; g.fillRect(x - 0.05, y, 0.1, h); g.fillRect(x + w - 0.05, y, 0.1, h); g.fillRect(x - 0.05, y + h - 0.1, w + 0.1, 0.12);
}
export function drawRoofGable(g, x, y, w, h, mat) {
  g.fillStyle = mat === 'brick' ? '#7a3d3a' : '#5a4f8a';
  g.beginPath(); g.moveTo(x - 0.4, y); g.lineTo(x + w / 2, y + h); g.lineTo(x + w + 0.4, y); g.closePath(); g.fill();
  g.save(); g.clip();
  g.fillStyle = 'rgba(255,255,255,.12)'; for (let yy = y + 0.3; yy < y + h; yy += 0.45) g.fillRect(x - 1, yy, w + 2, 0.06);
  g.fillStyle = 'rgba(0,0,0,.12)'; g.fillRect(x + w / 2, y, w, h);
  g.restore();
  g.strokeStyle = INK; g.lineWidth = 0.08; g.beginPath(); g.moveTo(x - 0.4, y); g.lineTo(x + w / 2, y + h); g.lineTo(x + w + 0.4, y); g.closePath(); g.stroke();
  // attic inside: rafters visible through the cutaway
  g.fillStyle = 'rgba(70,50,40,.55)'; g.beginPath(); g.moveTo(x + 0.6, y + 0.05); g.lineTo(x + w / 2, y + h - 0.7); g.lineTo(x + w - 0.6, y + 0.05); g.closePath(); g.fill();
  g.strokeStyle = 'rgba(160,110,70,.8)'; g.lineWidth = 0.08; for (let xx = x + 1; xx < x + w - 0.5; xx += 1) { g.beginPath(); g.moveTo(xx, y + 0.05); g.lineTo(xx, y + 0.05 + Math.min(xx - x, x + w - xx) * (h - 0.7) / (w / 2)); g.stroke(); }
}
export function drawRoofFlat(g, x, y, w, mat) {
  g.fillStyle = mat === 'concrete' ? '#8b909c' : '#6d5a5a'; g.fillRect(x - 0.15, y, w + 0.3, 0.5);
  g.fillStyle = 'rgba(255,255,255,.15)'; g.fillRect(x - 0.15, y + 0.38, w + 0.3, 0.12);
  g.strokeStyle = INK; g.lineWidth = 0.06; g.strokeRect(x - 0.15, y, w + 0.3, 0.5);
  // rooftop plant
  g.fillStyle = '#7d8590'; g.fillRect(x + w * 0.65, y + 0.5, 1.2, 0.8); g.strokeRect(x + w * 0.65, y + 0.5, 1.2, 0.8);
  g.fillStyle = INK; g.fillRect(x + w * 0.65 + 0.15, y + 0.75, 0.9, 0.06); g.fillRect(x + w * 0.65 + 0.15, y + 0.98, 0.9, 0.06);
}
export function drawWindow(g, x, y, w, h, state) {
  // state: 'glass' | 'broken' | 'open'
  g.fillStyle = '#4a3a2a'; g.fillRect(x - 0.06, y - 0.06, w + 0.12, h + 0.12);
  if (state === 'glass') {
    const gr = g.createLinearGradient(x, y, x, y + h); gr.addColorStop(0, '#9fd3f0'); gr.addColorStop(1, '#5d98c4');
    g.fillStyle = gr; g.fillRect(x, y, w, h);
    g.fillStyle = 'rgba(255,255,255,.55)'; g.beginPath(); g.moveTo(x, y + h * 0.3); g.lineTo(x + w, y + h * 0.75); g.lineTo(x + w, y + h * 0.95); g.lineTo(x, y + h * 0.5); g.fill();
  } else {
    g.fillStyle = 'rgba(20,14,30,.25)'; g.fillRect(x, y, w, h);
    if (state === 'broken') { g.fillStyle = '#9fd3f0'; g.beginPath(); g.moveTo(x, y + h); g.lineTo(x + w * 0.9, y + h); g.lineTo(x + w * 0.3, y + h * 0.75); g.closePath(); g.fill(); g.beginPath(); g.moveTo(x, y); g.lineTo(x + w * 0.7, y); g.lineTo(x, y + h * 0.3); g.fill(); }
  }
  g.strokeStyle = INK; g.lineWidth = 0.05; g.strokeRect(x - 0.06, y - 0.06, w + 0.12, h + 0.12);
}

// ---------------- furniture (x,y = bottom-left, w,h in metres)
export function drawItem(g, it) {
  const { x, y } = it, w = it.cw * 0.5, h = it.ch * 0.5;
  g.lineWidth = 0.05; g.strokeStyle = INK;
  const box = (bx, by, bw, bh, col) => { g.fillStyle = col; g.fillRect(bx, by, bw, bh); g.strokeRect(bx, by, bw, bh); };
  switch (it.k) {
    case 'sofa': box(x + 0.05, y + 0.15, w - 0.1, 0.4, '#d9604c'); box(x + 0.05, y + 0.45, w - 0.1, 0.45, '#c84f3d'); box(x, y + 0.15, 0.25, 0.55, '#b7432f'); box(x + w - 0.25, y + 0.15, 0.25, 0.55, '#b7432f'); g.fillStyle = INK; g.fillRect(x + 0.15, y, 0.08, 0.15); g.fillRect(x + w - 0.23, y, 0.08, 0.15); break;
    case 'bed': box(x, y + 0.1, w, 0.35, '#f0e6d8'); box(x, y + 0.1, 0.12, 0.75, '#8a5a3c'); box(x + 0.18, y + 0.45, 0.55, 0.18, '#ffffff'); box(x + 0.75, y + 0.38, w - 0.8, 0.12, '#6d9bd1'); break;
    case 'shelf': box(x + 0.05, y, w - 0.1, h - 0.05, '#9a6a43'); for (let i = 1; i < 4; i++) { const yy = y + i * (h / 4); g.fillStyle = INK; g.fillRect(x + 0.05, yy, w - 0.1, 0.04); const cols = ['#d9604c', '#6d9bd1', '#f2c14e', '#7fbf7f']; for (let j = 0; j < 4; j++) { g.fillStyle = cols[(i + j) % 4]; g.fillRect(x + 0.12 + j * 0.18, yy + 0.04, 0.12, h / 4 - 0.1); } } break;
    case 'table': box(x, y + 0.7, w, 0.1, '#a87447'); g.fillStyle = INK; g.fillRect(x + 0.1, y, 0.08, 0.7); g.fillRect(x + w - 0.18, y, 0.08, 0.7); box(x + w * 0.4, y + 0.8, 0.2, 0.22, '#f2c14e'); break;
    case 'tv': box(x + 0.1, y, w - 0.2, 0.4, '#7c5434'); box(x + 0.05, y + 0.42, w - 0.1, 0.5, '#2f2b3a'); g.fillStyle = '#6fa8d8'; g.fillRect(x + 0.12, y + 0.48, w - 0.24, 0.38); break;
    case 'fridge': box(x + 0.05, y, w - 0.1, h - 0.1, '#e9eef3'); g.fillStyle = INK; g.fillRect(x + 0.05, y + h * 0.62, w - 0.1, 0.04); g.fillRect(x + w - 0.22, y + h * 0.68, 0.05, 0.25); break;
    case 'desk': box(x, y + 0.7, w, 0.1, '#8a5a3c'); box(x + w - 0.5, y, 0.45, 0.7, '#7c5434'); box(x + 0.2, y + 0.8, 0.5, 0.35, '#2f2b3a'); g.fillStyle = '#9fd3f0'; g.fillRect(x + 0.25, y + 0.85, 0.4, 0.25); break;
    case 'counter': box(x, y, w, 0.85, '#c9b79c'); box(x - 0.05, y + 0.85, w + 0.1, 0.1, '#eae4da'); g.fillStyle = INK; for (let i = 1; i < 3; i++) g.fillRect(x + i * w / 3, y + 0.1, 0.03, 0.65); break;
    case 'piano': box(x, y + 0.2, w, 0.75, '#2f2b3a'); g.fillStyle = '#fff'; g.fillRect(x + 0.1, y + 0.7, w - 0.2, 0.12); g.fillStyle = INK; for (let xx = x + 0.15; xx < x + w - 0.15; xx += 0.12) g.fillRect(xx, y + 0.74, 0.05, 0.08); g.fillRect(x + 0.1, y, 0.08, 0.2); g.fillRect(x + w - 0.18, y, 0.08, 0.2); break;
    case 'plant': box(x + 0.1, y, w - 0.2, 0.35, '#c8553d'); g.fillStyle = '#4c9f5a'; for (let i = 0; i < 4; i++) { g.beginPath(); g.ellipse(x + w / 2 + (i - 1.5) * 0.09, y + 0.55 + (i % 2) * 0.15, 0.09, 0.22, (i - 1.5) * 0.4, 0, 7); g.fill(); g.stroke(); } break;
    case 'curtain': g.fillStyle = '#b4475e'; g.fillRect(x, y + 0.4, w, h - 0.4); g.fillStyle = 'rgba(0,0,0,.15)'; for (let xx = x + 0.08; xx < x + w; xx += 0.16) g.fillRect(xx, y + 0.4, 0.06, h - 0.4); g.fillStyle = INK; g.fillRect(x - 0.1, y + h - 0.05, w + 0.2, 0.06); break;
    case 'crate': box(x + 0.02, y, w - 0.04, h - 0.04, '#c9955e'); g.beginPath(); g.moveTo(x + 0.02, y); g.lineTo(x + w - 0.02, y + h - 0.04); g.moveTo(x + 0.02, y + h - 0.04); g.lineTo(x + w - 0.02, y); g.stroke(); break;
    case 'pallets': for (let i = 0; i < 3; i++) box(x, y + i * h / 3, w, h / 3 - 0.05, i % 2 ? '#b98257' : '#a87447'); break;
    case 'boxes': box(x + 0.05, y, w - 0.1, h * 0.5, '#c9955e'); box(x + 0.15, y + h * 0.5, w - 0.3, h * 0.45, '#d9a86e'); g.fillStyle = 'rgba(43,35,64,.4)'; g.fillRect(x + w / 2 - 0.03, y, 0.06, h * 0.95); break;
    case 'rack': box(x + 0.05, y, w - 0.1, h - 0.05, '#4a4f5c'); for (let i = 0; i < 5; i++) { g.fillStyle = i % 2 ? '#7fd36b' : '#ffd23f'; g.fillRect(x + 0.15, y + 0.2 + i * (h - 0.4) / 5, 0.08, 0.06); g.fillStyle = '#2f2b3a'; g.fillRect(x + 0.3, y + 0.15 + i * (h - 0.4) / 5, w - 0.45, 0.16); } break;
    case 'gas': { const r = 0.2; g.fillStyle = '#e8473a'; g.beginPath(); g.roundRect ? g.roundRect(x + 0.05, y, w - 0.1, h * 0.85, 0.15) : g.rect(x + 0.05, y, w - 0.1, h * 0.85); g.fill(); g.stroke(); box(x + w / 2 - 0.08, y + h * 0.85, 0.16, 0.12, '#9097a3'); g.fillStyle = '#fff'; g.fillRect(x + 0.1, y + h * 0.4, w - 0.2, 0.12); void r; break; }
    case 'oil': box(x + 0.05, y, w - 0.1, h - 0.05, '#3f6e4f'); g.fillStyle = 'rgba(0,0,0,.25)'; g.fillRect(x + 0.05, y + h * 0.3, w - 0.1, 0.06); g.fillRect(x + 0.05, y + h * 0.65, w - 0.1, 0.06); g.fillStyle = '#ffd23f'; g.beginPath(); g.moveTo(x + w / 2, y + h * 0.58); g.lineTo(x + w / 2 + 0.18, y + h * 0.42); g.lineTo(x + w / 2 - 0.18, y + h * 0.42); g.closePath(); g.fill(); break;
  }
}

// ---------------- cached sprites (pixel size known)
const cache = new Map();
export function flameSprite(v, px) {
  const key = `f${v}${px | 0}`; if (cache.has(key)) return cache.get(key);
  const W = px, H = px * 1.6, c = mk(W, H), g = c.getContext('2d');
  // a tongue: teardrop with a lean (lx) and a waist pinch (pw); forked variants add a smaller side tongue
  const tear = (s, col, ox = 0, lx = 0, pw = 0.5) => { g.fillStyle = col; g.beginPath(); const cx = W / 2 + ox * W, by = H * 0.96, tx = cx + lx * W * s; g.moveTo(tx, by - H * 0.95 * s); g.bezierCurveTo(cx + W * pw * s, by - H * 0.42 * s, cx + W * 0.46 * s, by, cx, by); g.bezierCurveTo(cx - W * 0.46 * s, by, cx - W * pw * s, by - H * 0.42 * s, tx, by - H * 0.95 * s); g.fill(); };
  const cols = [['#e8402a', '#ff8a2a', '#ffd23f', '#fff3b0'], ['#d9361f', '#ff7a1f', '#ffc12e', '#fff0a0'], ['#ef4b2e', '#ff9b3a', '#ffe066', '#ffffff']][v % 3];
  const lean = [0, 0.12, -0.1, 0.06, -0.14, 0.18][v % 6], pinch = [0.5, 0.42, 0.55, 0.38, 0.47, 0.4][v % 6];
  if (v >= 3) { tear(0.62, cols[0], 0.2 * (v % 2 ? 1 : -1), lean * 1.5, 0.4); tear(0.42, cols[1], 0.2 * (v % 2 ? 1 : -1), lean * 1.5, 0.4); }
  tear(1, cols[0], 0, lean, pinch); tear(0.78, cols[1], 0, lean * 0.8, pinch); tear(0.55, cols[2], 0, lean * 0.6, pinch); tear(0.3, cols[3], 0, lean * 0.4, pinch);
  cache.set(key, c); return c;
}
export function glowSprite(px, col = '255,150,60') {
  const key = `g${px | 0}${col}`; if (cache.has(key)) return cache.get(key);
  const c = mk(px, px), g = c.getContext('2d'), gr = g.createRadialGradient(px / 2, px / 2, 0, px / 2, px / 2, px / 2);
  gr.addColorStop(0, `rgba(${col},.55)`); gr.addColorStop(0.4, `rgba(${col},.22)`); gr.addColorStop(1, `rgba(${col},0)`);
  g.fillStyle = gr; g.fillRect(0, 0, px, px); cache.set(key, c); return c;
}
export function puffSprite(px, col) {
  const key = `p${px | 0}${col}`; if (cache.has(key)) return cache.get(key);
  const c = mk(px, px), g = c.getContext('2d'), gr = g.createRadialGradient(px / 2, px / 2, 0, px / 2, px / 2, px / 2);
  gr.addColorStop(0, col); gr.addColorStop(0.6, col.replace(/[\d.]+\)$/, m => (parseFloat(m) * 0.5) + ')')); gr.addColorStop(1, col.replace(/[\d.]+\)$/, '0)'));
  g.fillStyle = gr; g.beginPath(); g.arc(px / 2, px / 2, px / 2, 0, 7); g.fill(); cache.set(key, c); return c;
}

// ---------------- cat (world units, x,y = paws centre on floor)
const COATS = [['#f0a64a', '#d47f2a'], ['#3a3446', '#25202f'], ['#f2f0ea', '#e0a35a']];
export const CAT_SCALE = 1.3;
export function drawCat(g, x, y, coat, pose, face, t, danger, big = 1) {
  const [a, b] = COATS[coat % 3];
  g.save(); g.translate(x, y); g.scale(big, big);
  // a pale halo keeps the cat readable over flames and smoke; it pulses red when the cat is in danger
  const pr = 0.62 + (danger ? Math.sin(t * 9) * 0.06 : 0);
  g.fillStyle = danger ? 'rgba(255,225,215,.55)' : 'rgba(255,248,235,.38)'; g.beginPath(); g.ellipse(0, 0.42, pr * 1.15, pr, 0, 0, 7); g.fill();
  if (danger) { g.strokeStyle = 'rgba(232,64,42,.9)'; g.lineWidth = 0.07; g.stroke(); }
  g.scale((face < 0 ? -1 : 1) * CAT_SCALE, CAT_SCALE);
  g.lineWidth = 0.05; g.strokeStyle = INK;
  const bob = pose === 'walk' ? Math.abs(Math.sin(t * 12)) * 0.05 : pose === 'hide' ? Math.sin(t * 40) * 0.012 : 0;
  // tail
  g.strokeStyle = INK; g.lineWidth = 0.13; g.beginPath(); g.moveTo(-0.28, 0.25); g.quadraticCurveTo(-0.55, 0.3 + (pose === 'wait' ? Math.sin(t * 5) * 0.12 : 0.1), -0.5, 0.6); g.stroke();
  g.strokeStyle = a; g.lineWidth = 0.07; g.stroke();
  g.strokeStyle = INK; g.lineWidth = 0.05;
  // body
  g.fillStyle = a; g.beginPath(); g.ellipse(-0.05, 0.25 + bob, 0.32, pose === 'hide' ? 0.17 : 0.2, 0, 0, 7); g.fill(); g.stroke();
  if (coat === 2) { g.fillStyle = '#e0a35a'; g.beginPath(); g.ellipse(-0.12, 0.3 + bob, 0.12, 0.08, 0, 0, 7); g.fill(); g.fillStyle = '#3a3446'; g.beginPath(); g.ellipse(0.05, 0.33 + bob, 0.08, 0.06, 0, 0, 7); g.fill(); }
  // legs
  g.fillStyle = b; const lg = pose === 'walk' ? Math.sin(t * 12) * 0.06 : 0;
  g.fillRect(-0.25 + lg, 0, 0.08, 0.16); g.fillRect(0.12 - lg, 0, 0.08, 0.16);
  // head
  const hy = (pose === 'hide' ? 0.36 : 0.5) + bob, hx = 0.25;
  g.fillStyle = a; g.beginPath(); g.arc(hx, hy, 0.18, 0, 7); g.fill(); g.stroke();
  g.beginPath(); g.moveTo(hx - 0.14, hy + 0.08); g.lineTo(hx - 0.11, hy + 0.27); g.lineTo(hx - 0.02, hy + 0.15); g.closePath(); g.fill(); g.stroke();
  g.beginPath(); g.moveTo(hx + 0.14, hy + 0.08); g.lineTo(hx + 0.11, hy + 0.27); g.lineTo(hx + 0.02, hy + 0.15); g.closePath(); g.fill(); g.stroke();
  // face
  g.fillStyle = INK;
  if (pose === 'hide') { g.fillRect(hx - 0.09, hy + 0.02, 0.06, 0.02); g.fillRect(hx + 0.03, hy + 0.02, 0.06, 0.02); }
  else if (danger) { // scared: wide eyes with whites, worried brows and an open mouth
    g.fillStyle = '#fff'; g.lineWidth = 0.022; g.beginPath(); g.arc(hx - 0.065, hy + 0.025, 0.055, 0, 7); g.fill(); g.stroke(); g.beginPath(); g.arc(hx + 0.075, hy + 0.025, 0.055, 0, 7); g.fill(); g.stroke();
    g.fillStyle = INK; g.beginPath(); g.arc(hx - 0.055, hy + 0.02, 0.028, 0, 7); g.arc(hx + 0.085, hy + 0.02, 0.028, 0, 7); g.fill();
    g.lineWidth = 0.028; g.lineCap = 'round'; g.beginPath(); g.moveTo(hx - 0.12, hy + 0.1); g.lineTo(hx - 0.03, hy + 0.13); g.moveTo(hx + 0.13, hy + 0.1); g.lineTo(hx + 0.04, hy + 0.13); g.stroke();
    g.fillStyle = '#7a2533'; g.beginPath(); g.ellipse(hx + 0.005, hy - 0.085, 0.032, 0.04, 0, 0, 7); g.fill(); g.lineWidth = 0.05; }
  else { g.beginPath(); g.arc(hx - 0.06, hy + 0.02, 0.035, 0, 7); g.arc(hx + 0.07, hy + 0.02, 0.035, 0, 7); g.fill(); }
  g.fillStyle = '#ff8fa3'; g.beginPath(); g.moveTo(hx, hy - 0.04); g.lineTo(hx - 0.03, hy - 0.01); g.lineTo(hx + 0.03, hy - 0.01); g.fill();
  if (pose === 'wait') { // waving paw
    g.fillStyle = a; g.save(); g.translate(0.22, 0.3); g.rotate(-0.8 + Math.sin(t * 9) * 0.5); g.fillRect(0, -0.04, 0.32, 0.08); g.strokeRect(0, -0.04, 0.32, 0.08); g.restore();
  }
  g.restore();
}

// ---------------- truck, ladder, basket and firefighter
export const PAINTS = [
  { name: 'Engine Red', a: '#d9362f', b: '#f2f2f2', stars: 0 },
  { name: 'Lime', a: '#b5d33a', b: '#2f3a3a', stars: 15 },
  { name: 'Midnight', a: '#2f3a6e', b: '#ffd23f', stars: 30 },
  { name: 'Chrome', a: '#9aa3b1', b: '#d9362f', stars: 50 },
  { name: 'Gold', a: '#e8b923', b: '#2b2340', stars: 75 },
  { name: 'Retro', a: '#e8742a', b: '#f6ecd6', stars: 100 },
];
export function drawTruck(g, x, t, paint, lights) {
  const P = PAINTS[paint] || PAINTS[0];
  g.lineWidth = 0.08; g.strokeStyle = INK;
  // body
  g.fillStyle = P.a; g.fillRect(x - 3.6, 0.55, 5.6, 1.6); g.strokeRect(x - 3.6, 0.55, 5.6, 1.6);
  // cab
  g.beginPath(); g.moveTo(x + 2, 0.55); g.lineTo(x + 2, 2.6); g.lineTo(x + 3.3, 2.6); g.lineTo(x + 3.8, 1.6); g.lineTo(x + 3.8, 0.55); g.closePath(); g.fill(); g.stroke();
  g.fillStyle = '#9fd3f0'; g.beginPath(); g.moveTo(x + 2.25, 1.65); g.lineTo(x + 2.25, 2.4); g.lineTo(x + 3.2, 2.4); g.lineTo(x + 3.55, 1.65); g.closePath(); g.fill(); g.stroke();
  // stripe and lockers
  g.fillStyle = P.b; g.fillRect(x - 3.6, 1.2, 7.4, 0.18);
  g.fillStyle = 'rgba(0,0,0,.15)'; for (let i = 0; i < 4; i++) g.fillRect(x - 3.4 + i * 1.35, 1.45, 1.15, 0.6);
  // hose reel
  g.fillStyle = '#d6dbe3'; g.beginPath(); g.arc(x - 2.7, 1.1, 0.3, 0, 7); g.fill(); g.stroke();
  // wheels
  for (const wx of [x - 2.4, x + 2.7]) { g.fillStyle = '#2b2b33'; g.beginPath(); g.arc(wx, 0.5, 0.5, 0, 7); g.fill(); g.stroke(); g.fillStyle = '#b8bcc6'; g.beginPath(); g.arc(wx, 0.5, 0.2, 0, 7); g.fill(); }
  // light bar
  const on = Math.sin(t * 9) > 0;
  g.fillStyle = on && lights ? '#ff3b3b' : '#8a2a2a'; g.fillRect(x + 2.2, 2.6, 0.5, 0.2);
  g.fillStyle = !on && lights ? '#4da3ff' : '#2a4a7a'; g.fillRect(x + 2.75, 2.6, 0.5, 0.2);
  if (lights) { const gl = glowSprite(64, on ? '255,60,60' : '80,160,255'); g.save(); g.globalCompositeOperation = 'lighter'; g.drawImage(gl, x + (on ? 2.45 : 3) - 1.5, 1.2, 3, 3); g.restore(); }
  // turntable
  g.fillStyle = '#9097a3'; g.fillRect(x - 1.6, 2.15, 1.4, 0.35); g.strokeRect(x - 1.6, 2.15, 1.4, 0.35);
}
export function drawLadder(g, x0, y0, x1, y1, paint) {
  const P = PAINTS[paint] || PAINTS[0];
  const dx = x1 - x0, dy = y1 - y0, L = Math.hypot(dx, dy), ux = dx / L, uy = dy / L, nx = -uy * 0.28, ny = ux * 0.28;
  g.lineCap = 'round';
  for (const pass of [0, 1]) {
    g.strokeStyle = pass ? '#d6dbe3' : INK; g.lineWidth = pass ? 0.09 : 0.18;
    g.beginPath(); g.moveTo(x0 + nx, y0 + ny); g.lineTo(x1 + nx, y1 + ny); g.moveTo(x0 - nx, y0 - ny); g.lineTo(x1 - nx, y1 - ny);
    for (let s = 0.4; s < L - 0.2; s += 0.45) { g.moveTo(x0 + ux * s + nx, y0 + uy * s + ny); g.lineTo(x0 + ux * s - nx, y0 + uy * s - ny); }
    g.stroke();
  }
  void P;
}
export function drawBasket(g, x, y, aimA, t, spraying, paint) {
  const P = PAINTS[paint] || PAINTS[0];
  const x0 = x - 0.6, x1 = x + 0.7, top = y + 0.95;
  g.lineJoin = 'round'; g.lineCap = 'round';
  // back rail of the cage (behind the firefighter)
  g.strokeStyle = INK; g.lineWidth = 0.1; g.beginPath(); g.moveTo(x0 + 0.12, top + 0.06); g.lineTo(x1 - 0.12, top + 0.06); g.stroke();
  g.strokeStyle = '#c9ced6'; g.lineWidth = 0.05; g.stroke();
  // firefighter: turnout coat with reflective bands, helmet with front shield
  const fx = x + 0.05, fy = y + 0.2, s = 1.25;
  g.save(); g.translate(fx, fy); g.scale(s, s);
  g.lineWidth = 0.05; g.strokeStyle = INK;
  g.fillStyle = '#2b2f3a'; g.beginPath(); g.roundRect ? g.roundRect(-0.22, 0.05, 0.44, 0.62, 0.08) : g.rect(-0.22, 0.05, 0.44, 0.62); g.fill(); g.stroke();
  g.fillStyle = '#e9e37a'; g.fillRect(-0.22, 0.26, 0.44, 0.06); g.fillRect(-0.22, 0.48, 0.44, 0.05);
  g.fillStyle = '#f2c49b'; g.beginPath(); g.arc(0.02, 0.84, 0.16, 0, 7); g.fill(); g.stroke();
  g.fillStyle = INK; g.beginPath(); g.arc(0.08, 0.84, 0.025, 0, 7); g.fill();
  g.fillStyle = P.a; g.beginPath(); g.moveTo(-0.27, 0.9); g.quadraticCurveTo(-0.25, 1.13, 0.02, 1.13); g.quadraticCurveTo(0.26, 1.13, 0.27, 0.9); g.lineTo(0.33, 0.86); g.lineTo(-0.33, 0.86); g.closePath(); g.fill(); g.stroke();
  g.fillStyle = '#ffd23f'; g.beginPath(); g.moveTo(-0.04, 0.93); g.lineTo(0.08, 0.93); g.lineTo(0.06, 1.08); g.lineTo(-0.02, 1.08); g.closePath(); g.fill(); g.stroke();
  g.restore();
  // nozzle and hose
  const nx = x + 0.55, ny = y + 1.15;
  g.save(); g.translate(nx, ny); g.rotate(aimA);
  g.lineWidth = 0.05; g.strokeStyle = INK;
  g.fillStyle = '#3a3f4b'; g.fillRect(-0.4, -0.09, 0.8, 0.18); g.strokeRect(-0.4, -0.09, 0.8, 0.18);
  g.fillStyle = '#c9a227'; g.beginPath(); g.moveTo(0.38, -0.12); g.lineTo(0.62, -0.08); g.lineTo(0.62, 0.08); g.lineTo(0.38, 0.12); g.closePath(); g.fill(); g.stroke();
  if (spraying) { g.fillStyle = 'rgba(200,235,255,.8)'; g.beginPath(); g.arc(0.68, 0, 0.12 + Math.sin(t * 50) * 0.03, 0, 7); g.fill(); }
  g.restore();
  // gloved arm to the nozzle
  g.strokeStyle = '#2b2f3a'; g.lineWidth = 0.14; g.beginPath(); g.moveTo(fx + 0.12, fy + 0.62); g.lineTo(nx - 0.15, ny - 0.02); g.stroke();
  g.fillStyle = '#e9e37a'; g.beginPath(); g.arc(nx - 0.12, ny - 0.02, 0.08, 0, 7); g.fill();
  // the cage: floor pan, front panel with mesh, posts and a top rail
  g.lineWidth = 0.06; g.strokeStyle = INK;
  g.fillStyle = P.a; g.beginPath(); g.moveTo(x0, y); g.lineTo(x1, y); g.lineTo(x1 - 0.05, y - 0.16); g.lineTo(x0 + 0.05, y - 0.16); g.closePath(); g.fill(); g.stroke();
  g.fillStyle = 'rgba(40,44,56,.35)'; g.fillRect(x0, y, x1 - x0, 0.5);
  g.strokeStyle = 'rgba(230,234,240,.55)'; g.lineWidth = 0.025; g.beginPath();
  for (let i = 1; i < 8; i++) { const px = x0 + (x1 - x0) * i / 8; g.moveTo(px, y); g.lineTo(px, y + 0.5); }
  g.moveTo(x0, y + 0.25); g.lineTo(x1, y + 0.25); g.stroke();
  g.fillStyle = P.a; g.fillRect(x0, y + 0.44, x1 - x0, 0.1); g.strokeStyle = INK; g.lineWidth = 0.05; g.strokeRect(x0, y + 0.44, x1 - x0, 0.1);
  g.lineWidth = 0.11; g.beginPath(); g.moveTo(x0, y); g.lineTo(x0, top); g.lineTo(x1, top); g.lineTo(x1, y); g.moveTo(x0 + (x1 - x0) / 2, y + 0.54); g.lineTo(x0 + (x1 - x0) / 2, top); g.stroke();
  g.strokeStyle = '#e6e9ee'; g.lineWidth = 0.05; g.stroke();
  // warning light on the rail
  g.fillStyle = Math.sin(t * 8) > 0 ? '#ffb02e' : '#8a5a1c'; g.beginPath(); g.arc(x1, top + 0.08, 0.07, 0, 7); g.fill();
}
