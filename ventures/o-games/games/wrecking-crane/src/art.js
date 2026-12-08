// Art: every sprite is painted in code at the current pixel density and cached, so it stays crisp
// at any size. Style: flat illustrated "sticker" look, warm palette, one dark ink outline everywhere,
// soft two-tone shading, rounded corners.
export const INK = '#2b2340';

export const THEMES = {
  day: {
    sky: ['#4fb8ef', '#a9e2fb', '#e6f8ff'], sun: '#fff6c9', sunGlow: 'rgba(255,248,200,0.55)',
    far: '#9cd0e6', mid: '#7bb6d1', farWin: null, cloud: '#ffffff',
    ground: '#6cbd49', groundDark: '#4f9a36', soil: '#a2714a', soilDark: '#7f5536', road: null,
    haze: 'rgba(255,255,255,0.25)',
  },
  golden: {
    sky: ['#f47b5a', '#ffb470', '#ffe3a8'], sun: '#fff0b8', sunGlow: 'rgba(255,214,150,0.6)',
    far: '#e3987c', mid: '#c97b6a', farWin: null, cloud: '#ffe2c9',
    ground: '#c99a62', groundDark: '#a77a48', soil: '#8a5a3c', soilDark: '#6b412a', road: '#b3886a',
    haze: 'rgba(255,220,180,0.25)',
  },
  harbor: {
    sky: ['#6aa6bd', '#a9d0d6', '#e3f0ea'], sun: '#fffbe6', sunGlow: 'rgba(255,255,240,0.4)',
    far: '#8db4bd', mid: '#6f99a5', farWin: null, cloud: '#f4fbfa', sea: '#3f8fa8',
    ground: '#9aa3a6', groundDark: '#7c8588', soil: '#5f676b', soilDark: '#4a5155', road: null,
    haze: 'rgba(230,245,245,0.25)',
  },
  night: {
    sky: ['#0f1433', '#2a2660', '#6b3f7f'], sun: '#fff7e0', sunGlow: 'rgba(200,190,255,0.25)', moon: true,
    far: '#2b2d5c', mid: '#3a3770', farWin: '#ffd56b', cloud: '#5a4f8a',
    ground: '#3a3d52', groundDark: '#2b2d3f', soil: '#24263a', soilDark: '#1a1b2a', road: '#2f3247',
    haze: 'rgba(120,90,180,0.18)',
  },
};

// palette per material and style variant
const WOOD = [['#f6e7c8', '#e2cda5'], ['#bfe3d3', '#9fcdb9'], ['#b9d8f2', '#97bfe0'], ['#f7c3b4', '#e8a593'], ['#fbe08c', '#ecc865']];
const PROT = ['#9ee08a', '#7cc76a'];
const BRICK = [['#c8553d', '#a9432f'], ['#b8664a', '#9a523a'], ['#d0735a', '#b05c46']];
const ROOF = ['#d4533b', '#6f5a8f', '#3f7f9c', '#c4693a', '#4c8f5a'];

let cache = new Map(), pxm = 40;
export function setScale(s) { if (Math.abs(s - pxm) > 0.5) { pxm = s; cache = new Map(); } }
export const px = () => pxm;

function mk(w, h) { const c = document.createElement('canvas'); c.width = Math.max(1, Math.ceil(w)); c.height = Math.max(1, Math.ceil(h)); return c; }
function rr(g, x, y, w, h, r) { g.beginPath(); g.roundRect ? g.roundRect(x, y, w, h, r) : g.rect(x, y, w, h); }
function rnd(seed) { let s = seed >>> 0 || 1; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }

// ---------- building tiles
export function tileTex(b) {
  const style = b.protect ? 'p' : b.style;
  const key = `t${b.mat}${style}${b.skin}${b.theme === 'night' ? (b.seed % 4) : ''}${b.top ? 1 : 0}${b.row === 0 ? (b.col % 3) : 9}${b.row % 2}${b.kind}${b.w.toFixed(2)}`;
  let c = cache.get(key);
  if (c) return c;
  const W = b.w * pxm, H = b.h * pxm, o = Math.max(1.5, pxm * 0.055);
  c = mk(W + o * 2, H + o * 2);
  const g = c.getContext('2d');
  g.translate(o, o);
  const ground = b.row === 0, door = ground && b.col % 3 === 1;
  const R = rnd(b.mat.charCodeAt(0) * 97 + (b.style | 0) * 13 + b.col * 7 + b.row * 31);
  const lw = o;
  if (skinTile(g, b, W, H, R, o, ground, door)) { /* district facade */ }
  else if (b.mat === 'w') {
    const [base, dark] = b.protect ? PROT : WOOD[b.style % WOOD.length];
    rr(g, 0, 0, W, H, pxm * 0.06); g.fillStyle = base; g.fill();
    // siding planks
    g.strokeStyle = dark; g.lineWidth = Math.max(1, pxm * 0.035);
    for (let y = H * 0.12; y < H; y += H / 8) { g.beginPath(); g.moveTo(2, y); g.lineTo(W - 2, y); g.stroke(); }
    // corner trims
    g.fillStyle = 'rgba(255,255,255,0.65)'; g.fillRect(0, 0, W * 0.05, H); g.fillRect(W * 0.95, 0, W * 0.05, H);
    if (door) drawDoor(g, W, H, b.protect ? '#4f8f5a' : ['#8a4b3a', '#3f6f8f', '#b0553f'][b.style % 3]);
    else drawWindow(g, W * 0.24, H * 0.2, W * 0.52, H * 0.5, { frame: '#ffffff', pane: '#7fc8ee', curtain: b.protect ? '#ffb6c8' : ['#f6a27e', '#f2d16b', '#9ad5c5'][b.style % 3], shutters: b.style % 2 ? dark : null });
    if (b.protect) { // flower box marks neighbour property
      g.fillStyle = '#7a4a32'; g.fillRect(W * 0.2, H * 0.72, W * 0.6, H * 0.08);
      for (let i = 0; i < 5; i++) { g.fillStyle = ['#ff6f91', '#ffd166', '#ffffff'][i % 3]; g.beginPath(); g.arc(W * (0.26 + i * 0.12), H * 0.71, pxm * 0.09, 0, 7); g.fill(); }
    }
  } else if (b.mat === 'b' || (b.mat === 'r')) {
    const [base, dark] = BRICK[b.style % BRICK.length];
    rr(g, 0, 0, W, H, pxm * 0.04); g.fillStyle = '#e9d6c0'; g.fill();
    const bh = H / 9, bw = W / 3.5;
    for (let r = 0; r < 9; r++) for (let x = (r % 2 ? -bw / 2 : 0); x < W; x += bw) {
      g.fillStyle = R() < 0.25 ? dark : base;
      g.fillRect(Math.max(0, x) + 1, r * bh + 1, Math.min(bw, W - x) - 2 - (x < 0 ? -x : 0), bh - 2);
    }
    if (door) drawDoor(g, W, H, '#3c5a7a', true);
    else drawWindow(g, W * 0.25, H * 0.2, W * 0.5, H * 0.5, { frame: '#f4ead8', pane: '#6fa9d6', curtain: R() < 0.5 ? '#f2d16b' : null, arch: true, sill: '#f4ead8' });
  } else if (b.mat === 'c') {
    rr(g, 0, 0, W, H, pxm * 0.04);
    const gr = g.createLinearGradient(0, 0, W, 0); gr.addColorStop(0, '#c9ccd3'); gr.addColorStop(1, '#b3b7c0'); g.fillStyle = gr; g.fill();
    g.fillStyle = 'rgba(0,0,0,0.08)'; g.fillRect(0, H * 0.84, W, H * 0.16);
    if (ground && door) { g.fillStyle = '#4a5f7a'; g.fillRect(W * 0.15, H * 0.3, W * 0.7, H * 0.7); g.fillStyle = 'rgba(255,255,255,0.3)'; g.fillRect(W * 0.18, H * 0.34, W * 0.12, H * 0.6); }
    else drawWindow(g, W * 0.12, H * 0.18, W * 0.76, H * 0.54, { frame: '#8c919c', pane: '#5d8fc4', split: 2, lit: b.theme === 'night' && R() < 0.55 });
    g.strokeStyle = 'rgba(0,0,0,0.12)'; g.lineWidth = 1; g.strokeRect(1, 1, W - 2, H - 2);
  } else if (b.mat === 'g') {
    const gr = g.createLinearGradient(0, 0, W, H);
    const lit = b.theme === 'night';
    gr.addColorStop(0, lit ? '#4b5fb0' : '#8fd2f5'); gr.addColorStop(1, lit ? '#2b3878' : '#3f8fd0');
    g.fillStyle = gr; g.fillRect(0, 0, W, H);
    if (lit && R() < 0.6) { g.fillStyle = 'rgba(255,214,120,0.75)'; g.fillRect(W * 0.08, H * 0.1, W * 0.84, H * 0.5); }
    g.fillStyle = 'rgba(255,255,255,0.35)';
    g.beginPath(); g.moveTo(W * 0.15, H); g.lineTo(W * 0.55, 0); g.lineTo(W * 0.72, 0); g.lineTo(W * 0.32, H); g.fill();
    g.fillStyle = 'rgba(255,255,255,0.18)';
    g.beginPath(); g.moveTo(W * 0.62, H); g.lineTo(W * 0.92, H * 0.3); g.lineTo(W * 0.98, H * 0.4); g.lineTo(W * 0.72, H); g.fill();
    g.fillStyle = '#d7e0ea'; g.fillRect(0, H * 0.92, W, H * 0.08); g.fillRect(W * 0.48, 0, W * 0.04, H);
  } else if (b.mat === 's') {
    g.fillStyle = 'rgba(30,60,70,0.15)'; g.fillRect(0, 0, W, H);
    const t = W * 0.12;
    g.fillStyle = '#2f7f8f'; g.fillRect(0, 0, t, H); g.fillRect(W - t, 0, t, H); g.fillRect(0, 0, W, t); g.fillRect(0, H - t, W, t);
    g.strokeStyle = '#2f7f8f'; g.lineWidth = t * 0.7;
    g.beginPath(); g.moveTo(t, t); g.lineTo(W - t, H - t); g.moveTo(W - t, t); g.lineTo(t, H - t); g.stroke();
    g.fillStyle = '#4fa3b2'; g.fillRect(0, 0, t * 0.4, H); g.fillRect(0, 0, W, t * 0.4);
    g.fillStyle = '#1f5560';
    for (const [x, y] of [[t / 2, t / 2], [W - t / 2, t / 2], [t / 2, H - t / 2], [W - t / 2, H - t / 2]]) { g.beginPath(); g.arc(x, y, t * 0.22, 0, 7); g.fill(); }
  } else if (b.mat === 'x') {
    // gas cylinder on a pallet
    g.fillStyle = '#8a6a4a'; g.fillRect(W * 0.05, H * 0.88, W * 0.9, H * 0.12);
    rr(g, W * 0.2, H * 0.12, W * 0.6, H * 0.78, W * 0.28); g.fillStyle = '#e0473c'; g.fill();
    g.lineWidth = o; g.strokeStyle = INK; g.stroke();
    g.fillStyle = '#b8322a'; g.fillRect(W * 0.62, H * 0.2, W * 0.1, H * 0.64);
    g.fillStyle = '#ffffff'; g.fillRect(W * 0.2, H * 0.42, W * 0.6, H * 0.14);
    g.fillStyle = '#e0473c'; g.font = `bold ${H * 0.11}px sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.beginPath(); g.moveTo(W * 0.5, H * 0.44); g.quadraticCurveTo(W * 0.42, H * 0.5, W * 0.47, H * 0.55); g.lineTo(W * 0.53, H * 0.55); g.quadraticCurveTo(W * 0.58, H * 0.5, W * 0.5, H * 0.44); g.fill();
    g.fillStyle = '#9aa0a8'; g.fillRect(W * 0.42, H * 0.03, W * 0.16, H * 0.1);
    g.fillStyle = 'rgba(255,255,255,0.4)'; g.fillRect(W * 0.27, H * 0.18, W * 0.06, H * 0.6);
    return cache.set(key, c), c;
  }
  // top cap / cornice on top tiles of brick & concrete
  if (b.top && (b.mat === 'b' || b.mat === 'c')) { g.fillStyle = b.mat === 'b' ? '#f1e4cf' : '#e4e6ea'; g.fillRect(-1, 0, W + 2, H * 0.08); }
  // ink outline
  g.lineWidth = lw; g.strokeStyle = INK;
  if (b.mat === 'g' || b.mat === 's') g.strokeRect(0, 0, W, H); else { rr(g, 0, 0, W, H, pxm * 0.05); g.stroke(); }
  cache.set(key, c);
  return c;
}

function drawWindow(g, x, y, w, h, o) {
  g.save();
  if (o.arch) { g.beginPath(); g.moveTo(x, y + h); g.lineTo(x, y + w / 2); g.arc(x + w / 2, y + w / 2, w / 2, Math.PI, 0); g.lineTo(x + w, y + h); g.closePath(); }
  else rr(g, x, y, w, h, Math.min(w, h) * 0.08);
  g.fillStyle = o.frame; g.fill();
  const i = Math.min(w, h) * 0.09;
  g.beginPath();
  if (o.arch) { g.moveTo(x + i, y + h - i); g.lineTo(x + i, y + w / 2); g.arc(x + w / 2, y + w / 2, w / 2 - i, Math.PI, 0); g.lineTo(x + w - i, y + h - i); g.closePath(); }
  else g.rect(x + i, y + i, w - 2 * i, h - 2 * i);
  const gr = g.createLinearGradient(x, y, x + w, y + h);
  if (o.lit) { gr.addColorStop(0, '#ffe7a0'); gr.addColorStop(1, '#ffc36b'); } else { gr.addColorStop(0, o.pane); gr.addColorStop(1, shade(o.pane, -30)); }
  g.fillStyle = gr; g.fill();
  g.save(); g.clip();
  if (o.curtain) { g.fillStyle = o.curtain; g.fillRect(x, y, w * 0.3, h); g.fillRect(x + w * 0.7, y, w * 0.3, h); }
  g.fillStyle = 'rgba(255,255,255,0.45)'; g.beginPath(); g.moveTo(x + w * 0.1, y + h); g.lineTo(x + w * 0.6, y); g.lineTo(x + w * 0.75, y); g.lineTo(x + w * 0.25, y + h); g.fill();
  g.restore();
  g.fillStyle = o.frame;
  const n = o.split || 1;
  g.fillRect(x + w / 2 - i / 3, y, i * 0.66, h);
  if (n === 1) g.fillRect(x, y + h * 0.5 - i / 3, w, i * 0.66);
  if (o.sill) { g.fillStyle = o.sill; g.fillRect(x - w * 0.08, y + h, w * 1.16, h * 0.1); }
  if (o.shutters) { g.fillStyle = o.shutters; g.fillRect(x - w * 0.22, y, w * 0.18, h); g.fillRect(x + w * 1.04, y, w * 0.18, h); }
  g.restore();
}
function drawDoor(g, W, H, col, arch) {
  const x = W * 0.28, y = H * 0.3, w = W * 0.44, h = H * 0.7;
  g.fillStyle = '#ffffff'; rr(g, x - W * 0.04, y - H * 0.04, w + W * 0.08, h + H * 0.04, W * 0.04); g.fill();
  g.fillStyle = col; rr(g, x, y, w, h, arch ? w / 2 : W * 0.03); g.fill();
  g.fillStyle = 'rgba(255,255,255,0.25)'; g.fillRect(x + w * 0.15, y + h * 0.15, w * 0.3, h * 0.3); g.fillRect(x + w * 0.55, y + h * 0.15, w * 0.3, h * 0.3);
  g.fillStyle = '#ffd166'; g.beginPath(); g.arc(x + w * 0.8, y + h * 0.6, W * 0.03, 0, 7); g.fill();
}
export function shade(hex, amt) {
  const n = parseInt(hex.slice(1), 16);
  const f = v => Math.max(0, Math.min(255, v + amt));
  return '#' + ((f(n >> 16) << 16) | (f((n >> 8) & 255) << 8) | f(n & 255)).toString(16).padStart(6, '0');
}

// gable roof
export function roofTex(b) {
  const style = b.protect ? 'p' : b.style;
  const key = `r${style}${b.skin}${b.w.toFixed(2)}${b.h.toFixed(2)}`;
  let c = cache.get(key); if (c) return c;
  const W = b.w * pxm, H = b.h * pxm, o = Math.max(1.5, pxm * 0.055);
  c = mk(W + o * 2, H + o * 2); const g = c.getContext('2d'); g.translate(o, o);
  const col = b.protect ? (b.skin === 'harbor' ? '#4f7f8f' : b.skin === 'down' ? '#2f6f5a' : '#4c9f5a') : ROOF[b.style % ROOF.length];
  g.beginPath(); g.moveTo(0, H); g.lineTo(W / 2, 0); g.lineTo(W, H); g.closePath();
  g.fillStyle = col; g.fill();
  g.save(); g.clip();
  g.strokeStyle = shade(col, -35); g.lineWidth = Math.max(1, pxm * 0.04);
  for (let y = H * 0.2; y < H; y += H / 6) {
    g.beginPath(); g.moveTo(0, y); g.lineTo(W, y); g.stroke();
    for (let x = ((y / (H / 6)) | 0) % 2 ? W / 16 : 0; x < W; x += W / 8) { g.beginPath(); g.moveTo(x, y); g.lineTo(x, y + H / 6); g.stroke(); }
  }
  g.fillStyle = 'rgba(255,255,255,0.2)'; g.beginPath(); g.moveTo(0, H); g.lineTo(W / 2, 0); g.lineTo(W / 2, H); g.fill();
  g.restore();
  g.fillStyle = '#f4ead8'; g.fillRect(-o, H - H * 0.08, W + o * 2, H * 0.08);
  g.beginPath(); g.moveTo(0, H); g.lineTo(W / 2, 0); g.lineTo(W, H); g.closePath();
  g.lineWidth = o; g.strokeStyle = INK; g.lineJoin = 'round'; g.stroke();
  cache.set(key, c); return c;
}

// rubble chunk: jagged polygon filled with the material's colours
export function chunkTex(b) {
  const key = `c${b.srcMat || b.mat}${b.style}${b.w.toFixed(2)}${b.h.toFixed(2)}${b.seed % 6}`;
  let c = cache.get(key); if (c) return c;
  const W = b.w * pxm, H = b.h * pxm, o = Math.max(1.2, pxm * 0.045);
  c = mk(W + o * 2, H + o * 2); const g = c.getContext('2d'); g.translate(o, o);
  const R = rnd(b.seed);
  const pts = [];
  const n = 7;
  for (let i = 0; i < n; i++) {
    const a = i / n * Math.PI * 2 + 0.4;
    const cx = Math.cos(a), cy = Math.sin(a);
    const k = 0.82 + R() * 0.18;
    pts.push([W / 2 + Math.sign(cx) * Math.min(1, Math.abs(cx) * 1.5) * W / 2 * k, H / 2 + Math.sign(cy) * Math.min(1, Math.abs(cy) * 1.5) * H / 2 * k]);
  }
  g.beginPath(); pts.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.closePath();
  const m = b.srcMat || b.mat;
  const base = m === 'w' ? (b.protect ? PROT[1] : WOOD[b.style % WOOD.length][1]) : m === 'b' ? BRICK[b.style % 3][0] : m === 's' ? '#2f7f8f' : m === 'c' ? '#c3c6ce' : '#b9a48c';
  g.fillStyle = base; g.fill();
  g.save(); g.clip();
  if (m === 'b') { g.strokeStyle = '#e9d6c0'; g.lineWidth = Math.max(1, pxm * 0.04); for (let y = H / 4; y < H; y += H / 3.5) { g.beginPath(); g.moveTo(0, y); g.lineTo(W, y); g.stroke(); } }
  if (m === 'w') { g.strokeStyle = WOOD[b.style % WOOD.length][1]; g.lineWidth = Math.max(1, pxm * 0.03); for (let y = H / 5; y < H; y += H / 4) { g.beginPath(); g.moveTo(0, y); g.lineTo(W, y); g.stroke(); } }
  g.fillStyle = 'rgba(0,0,0,0.16)'; g.fillRect(0, H * 0.55, W, H);
  g.fillStyle = 'rgba(43,35,64,0.25)'; for (let i = 0; i < 4; i++) { g.beginPath(); g.arc(R() * W, R() * H, Math.max(1, pxm * 0.05), 0, 7); g.fill(); }
  g.restore();
  g.lineWidth = o; g.strokeStyle = INK; g.lineJoin = 'round'; g.stroke();
  cache.set(key, c); return c;
}

// cracks overlay: 1 = light, 2 = heavy
export function crackTex(b, lvl) {
  const key = `k${lvl}${b.w.toFixed(2)}${b.h.toFixed(2)}${b.seed % 5}${b.kind}`;
  let c = cache.get(key); if (c) return c;
  const W = b.w * pxm, H = b.h * pxm;
  c = mk(W, H); const g = c.getContext('2d');
  const R = rnd(b.seed + lvl * 7);
  g.strokeStyle = 'rgba(43,35,64,0.85)'; g.lineCap = 'round'; g.lineJoin = 'round';
  const n = lvl === 1 ? 2 : 5;
  for (let k = 0; k < n; k++) {
    let x = R() * W, y = R() < 0.5 ? 0 : R() * H, a = Math.PI / 2 + (R() - 0.5) * 1.6;
    g.lineWidth = Math.max(1, pxm * (lvl === 1 ? 0.03 : 0.045));
    g.beginPath(); g.moveTo(x, y);
    const steps = 4 + (R() * 4 | 0);
    for (let i = 0; i < steps; i++) { a += (R() - 0.5) * 1.2; x += Math.cos(a) * H / 7; y += Math.sin(a) * H / 7; g.lineTo(x, y); if (R() < 0.3) { g.moveTo(x, y); } }
    g.stroke();
  }
  if (lvl === 2) { g.fillStyle = 'rgba(43,35,64,0.18)'; for (let i = 0; i < 3; i++) { g.beginPath(); g.arc(R() * W, R() * H, pxm * (0.1 + R() * 0.15), 0, 7); g.fill(); } }
  cache.set(key, c); return c;
}

// ---------- wrecking ball (skins by ball tier)
export const BALL_SKINS = [
  { name: 'Iron', a: '#5b6170', b: '#2f3440', band: null },
  { name: 'Steel', a: '#8b95a8', b: '#4a5266', band: null },
  { name: 'Hazard', a: '#4b4f5c', b: '#262a34', band: '#ffc83d' },
  { name: 'Magma', a: '#7a3b2e', b: '#3a1a16', band: '#ff7a2f' },
  { name: 'Titan', a: '#4fb0c6', b: '#1f5f73', band: '#e8f6ff' },
  { name: 'Gold', a: '#ffd76a', b: '#c48a1f', band: '#fff3c4' },
];
export function ballTex(r, tier) {
  const key = `ball${tier}${r.toFixed(2)}`; let c = cache.get(key); if (c) return c;
  const R = r * pxm, o = Math.max(1.5, pxm * 0.06);
  c = mk(R * 2 + o * 2, R * 2 + o * 2); const g = c.getContext('2d'); g.translate(R + o, R + o);
  const s = BALL_SKINS[tier] || BALL_SKINS[0];
  const gr = g.createRadialGradient(-R * 0.35, -R * 0.4, R * 0.1, 0, 0, R);
  gr.addColorStop(0, shade(s.a, 50)); gr.addColorStop(0.45, s.a); gr.addColorStop(1, s.b);
  g.beginPath(); g.arc(0, 0, R, 0, 7); g.fillStyle = gr; g.fill();
  if (s.band) {
    g.save(); g.beginPath(); g.arc(0, 0, R, 0, 7); g.clip();
    g.fillStyle = s.band;
    if (tier === 2) { for (let i = -3; i <= 3; i++) { g.save(); g.rotate(-0.6); g.fillRect(i * R * 0.5 - R * 0.12, -R, R * 0.24, R * 2); g.restore(); } }
    else { g.globalAlpha = 0.85; g.fillRect(-R, -R * 0.12, R * 2, R * 0.24); }
    g.restore();
  }
  g.fillStyle = 'rgba(255,255,255,0.55)'; g.beginPath(); g.ellipse(-R * 0.38, -R * 0.42, R * 0.22, R * 0.13, -0.7, 0, 7); g.fill();
  g.fillStyle = shade(s.b, -10); g.fillRect(-R * 0.18, -R * 1.06, R * 0.36, R * 0.22); // eyelet
  g.beginPath(); g.arc(0, 0, R, 0, 7); g.lineWidth = o; g.strokeStyle = INK; g.stroke();
  cache.set(key, c); return c;
}

// ---------- crane paints (unlocked by stars)
export const PAINTS = [
  { name: 'Classic', stars: 0, a: '#ffc531', b: '#e09a12' },
  { name: 'Tangerine', stars: 15, a: '#ff8a3d', b: '#d9601d' },
  { name: 'Mint', stars: 30, a: '#5fd3a8', b: '#2fa27b' },
  { name: 'Bubblegum', stars: 50, a: '#ff7eb6', b: '#d9518c' },
  { name: 'Midnight', stars: 75, a: '#5d6bd8', b: '#3a43a3' },
  { name: 'Gold Rush', stars: 100, a: '#ffe27a', b: '#caa12a' },
];

// ---------- background (sky, sun, skyline, ground) rendered once per resize/level
export function backgroundTex(theme, Wpx, Hpx, groundY, seed) {
  const T = THEMES[theme];
  const c = mk(Wpx, Hpx), g = c.getContext('2d');
  const sky = g.createLinearGradient(0, 0, 0, groundY);
  sky.addColorStop(0, T.sky[0]); sky.addColorStop(0.6, T.sky[1]); sky.addColorStop(1, T.sky[2]);
  g.fillStyle = sky; g.fillRect(0, 0, Wpx, groundY + 2);
  const R = rnd(seed || 7);
  const u = Hpx / 100;
  if (theme === 'night') for (let i = 0; i < 90; i++) { g.fillStyle = `rgba(255,255,255,${0.3 + R() * 0.6})`; g.beginPath(); g.arc(R() * Wpx, R() * groundY * 0.7, R() * u * 0.25 + 0.5, 0, 7); g.fill(); }
  // sun or moon
  const sx = Wpx * 0.78, sy = groundY * 0.28, sr = u * 7;
  const gl = g.createRadialGradient(sx, sy, sr * 0.5, sx, sy, sr * 4);
  gl.addColorStop(0, T.sunGlow); gl.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = gl; g.fillRect(0, 0, Wpx, groundY);
  if (T.moon) {
    const m = mk(sr * 2 + 4, sr * 2 + 4), mg = m.getContext('2d');
    mg.fillStyle = T.sun; mg.beginPath(); mg.arc(sr + 2, sr + 2, sr, 0, 7); mg.fill();
    mg.globalCompositeOperation = 'destination-out'; mg.beginPath(); mg.arc(sr + 2 + sr * 0.5, sr + 2 - sr * 0.28, sr * 0.82, 0, 7); mg.fill();
    mg.globalCompositeOperation = 'source-over'; mg.fillStyle = 'rgba(200,190,230,0.5)';
    for (const [cx, cy, cr] of [[-0.45, 0.2, 0.14], [-0.2, 0.55, 0.1], [-0.6, -0.25, 0.08]]) { mg.beginPath(); mg.arc(sr + 2 + cx * sr, sr + 2 + cy * sr, cr * sr, 0, 7); mg.fill(); }
    g.drawImage(m, sx - sr - 2, sy - sr - 2);
  } else { g.fillStyle = T.sun; g.beginPath(); g.arc(sx, sy, sr, 0, 7); g.fill(); }
  // clouds
  g.fillStyle = T.cloud; g.globalAlpha = theme === 'night' ? 0.35 : 0.9;
  for (let i = 0; i < 5; i++) cloud(g, R() * Wpx, groundY * (0.1 + R() * 0.35), u * (3 + R() * 3));
  g.globalAlpha = 1;
  // far skyline
  if (T.sea) { g.fillStyle = T.sea; g.fillRect(0, groundY - u * 6, Wpx, u * 6); g.fillStyle = 'rgba(255,255,255,0.35)'; for (let i = 0; i < 30; i++) g.fillRect(R() * Wpx, groundY - u * (1 + R() * 5), u * (1 + R() * 3), u * 0.25); }
  skyline(g, Wpx, groundY - (T.sea ? u * 6 : 0), u, T.far, R, theme, 0.55, T.farWin);
  g.fillStyle = T.haze; g.fillRect(0, 0, Wpx, groundY);
  skyline(g, Wpx, groundY - (T.sea ? u * 6 : 0), u, T.mid, R, theme, 0.35, T.farWin);
  if (theme === 'harbor') harborCranes(g, Wpx, groundY - u * 6, u, T.far, R);
  // ground
  const gh = Hpx - groundY;
  g.fillStyle = T.ground; g.fillRect(0, groundY, Wpx, gh);
  g.fillStyle = T.groundDark; g.fillRect(0, groundY + gh * 0.18, Wpx, gh);
  g.fillStyle = T.soil; g.fillRect(0, groundY + gh * 0.3, Wpx, gh);
  g.fillStyle = T.soilDark;
  for (let i = 0; i < 60; i++) { g.beginPath(); g.ellipse(R() * Wpx, groundY + gh * (0.4 + R() * 0.6), u * (0.4 + R()), u * (0.2 + R() * 0.4), 0, 0, 7); g.fill(); }
  if (T.road) { g.fillStyle = T.road; g.fillRect(0, groundY + gh * 0.04, Wpx, gh * 0.12); }
  g.fillStyle = INK; g.fillRect(0, groundY - 1, Wpx, Math.max(2, u * 0.3));
  if (theme === 'day') for (let i = 0; i < 140; i++) { const x = R() * Wpx; g.fillStyle = R() < 0.5 ? '#86d35f' : '#5aa83c'; g.beginPath(); g.moveTo(x, groundY + 1); g.lineTo(x + u * 0.3, groundY - u * (0.5 + R())); g.lineTo(x + u * 0.6, groundY + 1); g.fill(); }
  return c;
}
function cloud(g, x, y, r) {
  g.beginPath(); g.arc(x, y, r, 0, 7); g.arc(x + r * 1.1, y + r * 0.2, r * 0.8, 0, 7); g.arc(x - r * 1.1, y + r * 0.25, r * 0.7, 0, 7); g.arc(x + r * 0.3, y - r * 0.5, r * 0.75, 0, 7);
  g.ellipse(x, y + r * 0.45, r * 1.9, r * 0.5, 0, 0, 7); g.fill();
}
function skyline(g, W, base, u, col, R, theme, hk, win) {
  let x = -R() * u * 10;
  while (x < W) {
    const w = u * (5 + R() * 9), h = u * (8 + R() * (theme === 'night' ? 34 : 22)) * hk * 2;
    g.fillStyle = col;
    if (theme === 'day' && R() < 0.6) { // houses and trees for suburbs
      if (R() < 0.5) { g.beginPath(); g.arc(x + w / 2, base - h * 0.35, w * 0.45, 0, 7); g.fill(); g.fillRect(x + w * 0.45, base - h * 0.35, w * 0.1, h * 0.35); }
      else { g.fillRect(x, base - h * 0.35, w, h * 0.35); g.beginPath(); g.moveTo(x - u, base - h * 0.35); g.lineTo(x + w / 2, base - h * 0.6); g.lineTo(x + w + u, base - h * 0.35); g.fill(); }
    } else {
      g.fillRect(x, base - h, w, h);
      if (R() < 0.4) g.fillRect(x + w * 0.4, base - h - u * 3, w * 0.12, u * 3);
      if (theme === 'golden' && R() < 0.4) { g.beginPath(); g.arc(x + w / 2, base - h, w / 2, Math.PI, 0); g.fill(); }
      if (win) { g.fillStyle = win; for (let yy = base - h + u * 1.5; yy < base - u; yy += u * 2.2) for (let xx = x + u; xx < x + w - u; xx += u * 1.8) if (R() < 0.35) g.fillRect(xx, yy, u * 0.7, u * 1); }
    }
    x += w + u * (R() * 2);
  }
}
function harborCranes(g, W, base, u, col, R) {
  g.strokeStyle = col; g.lineWidth = u * 0.6;
  for (let i = 0; i < 3; i++) {
    const x = W * (0.12 + i * 0.33 + R() * 0.1), h = u * (22 + R() * 8);
    g.beginPath(); g.moveTo(x, base); g.lineTo(x + u * 2, base - h); g.lineTo(x + u * 4, base); g.moveTo(x - u * 8, base - h); g.lineTo(x + u * 14, base - h); g.moveTo(x + u * 2, base - h); g.lineTo(x + u * 2, base - h - u * 4); g.lineTo(x + u * 14, base - h); g.stroke();
  }
}

// ---------- district facades (return true when the skin painted this tile)
const CONTAINER = ['#d0473a', '#2f6fb0', '#3f9a5a', '#e8892f', '#7a4fa0'];
const WARE = [['#5f9ea8', '#4a8790'], ['#c0703f', '#a35c31'], ['#d9cdb0', '#c4b693']];
const AWN = ['#e8473a', '#2f8f6f', '#3f6fb0', '#e09a12', '#8a4fa0'];
function skinTile(g, b, W, H, R, o, ground, door) {
  const sk = b.skin;
  if (b.mat === 'x') return false;
  if (b.protect && b.mat === 'w' && sk === 'harbor') {
    // fisherman's shack: weathered blue boards, porthole, life ring
    g.fillStyle = '#6f9fb8'; g.fillRect(0, 0, W, H);
    g.strokeStyle = '#557f96'; g.lineWidth = Math.max(1, pxm * 0.03);
    for (let x = W / 8; x < W; x += W / 8) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, H); g.stroke(); }
    if (door) drawDoor(g, W, H, '#5ccf6a');
    else {
      g.fillStyle = '#e8edf2'; g.beginPath(); g.arc(W * 0.5, H * 0.42, W * 0.2, 0, 7); g.fill(); g.lineWidth = o; g.strokeStyle = INK; g.stroke();
      g.fillStyle = '#7fc8ee'; g.beginPath(); g.arc(W * 0.5, H * 0.42, W * 0.14, 0, 7); g.fill();
      g.lineWidth = W * 0.06; g.strokeStyle = '#ff6a4d'; g.beginPath(); g.arc(W * 0.82, H * 0.75, W * 0.1, 0, 7); g.stroke();
      g.strokeStyle = '#ffffff'; g.setLineDash([W * 0.08, W * 0.08]); g.stroke(); g.setLineDash([]);
    }
    g.fillStyle = '#5ccf6a'; g.fillRect(0, H * 0.92, W, H * 0.08);
    outline(g, W, H, o); return true;
  }
  if (b.protect && b.mat === 'w' && sk === 'down') {
    // corner cafe: cream wall, green awning, warm window
    g.fillStyle = '#f4ead8'; g.fillRect(0, 0, W, H);
    const lit = b.theme === 'night';
    const gr = g.createLinearGradient(0, H * 0.4, 0, H); gr.addColorStop(0, lit ? '#ffe3a0' : '#bfe6f7'); gr.addColorStop(1, lit ? '#f3b870' : '#7fc0ea');
    if (door) drawDoor(g, W, H, '#2f8f6f');
    else { g.fillStyle = gr; g.fillRect(W * 0.12, H * 0.42, W * 0.76, H * 0.46); g.fillStyle = 'rgba(60,40,80,0.45)'; g.beginPath(); g.arc(W * 0.35, H * 0.66, W * 0.07, 0, 7); g.fill(); g.fillRect(W * 0.3, H * 0.72, W * 0.1, H * 0.16); g.fillRect(W * 0.5, H * 0.74, W * 0.28, H * 0.04); }
    for (let i = 0; i < 6; i++) { g.fillStyle = i % 2 ? '#ffffff' : '#2f8f6f'; g.beginPath(); g.moveTo(W * i / 6, H * 0.12); g.lineTo(W * (i + 1) / 6, H * 0.12); g.lineTo(W * (i + 1) / 6, H * 0.3); g.arc(W * (i + 0.5) / 6, H * 0.3, W / 12, 0, Math.PI); g.closePath(); g.fill(); }
    outline(g, W, H, o); return true;
  }
  if (b.protect && sk !== 'museum') return false;
  if (sk === 'museum' && b.mat === 'b') {
    rr(g, 0, 0, W, H, pxm * 0.03); g.fillStyle = '#efe3c6'; g.fill();
    g.strokeStyle = '#d8c8a2'; g.lineWidth = Math.max(1, pxm * 0.03);
    for (let y = H / 6; y < H; y += H / 6) { g.beginPath(); g.moveTo(0, y); g.lineTo(W, y); g.stroke(); }
    // columns
    for (const cx of [W * 0.2, W * 0.8]) { g.fillStyle = '#fbf5e6'; g.fillRect(cx - W * 0.08, H * 0.12, W * 0.16, H * 0.8); g.strokeStyle = '#c9b88f'; g.strokeRect(cx - W * 0.08, H * 0.12, W * 0.16, H * 0.8); g.fillStyle = '#d8c8a2'; g.fillRect(cx - W * 0.11, H * 0.08, W * 0.22, H * 0.06); g.fillRect(cx - W * 0.11, H * 0.9, W * 0.22, H * 0.06); }
    g.fillStyle = '#7a5a8f'; rr(g, W * 0.36, H * 0.3, W * 0.28, H * 0.5, W * 0.14); g.fill();
    g.fillStyle = 'rgba(255,255,255,0.35)'; g.fillRect(W * 0.42, H * 0.38, W * 0.05, H * 0.36);
    if (b.top) { g.fillStyle = '#5ccf6a'; g.fillRect(0, 0, W, H * 0.1); }
    outline(g, W, H, o, true); return true;
  }
  if (sk === 'old' && b.mat === 'b' && ground && !door) {
    // shop front: brick pier, striped awning, big window with goods
    const [base] = BRICK[b.style % BRICK.length];
    rr(g, 0, 0, W, H, pxm * 0.04); g.fillStyle = base; g.fill();
    g.fillStyle = '#3c2f4f'; g.fillRect(W * 0.08, H * 0.38, W * 0.84, H * 0.56);
    const gr = g.createLinearGradient(0, H * 0.4, 0, H); gr.addColorStop(0, '#ffe3a0'); gr.addColorStop(1, '#f3b870');
    g.fillStyle = gr; g.fillRect(W * 0.12, H * 0.42, W * 0.76, H * 0.48);
    for (let i = 0; i < 4; i++) { g.fillStyle = ['#c8553d', '#f2d16b', '#7fc8ee', '#9ad5c5'][(i + b.col) % 4]; rr(g, W * (0.16 + i * 0.18), H * 0.66, W * 0.13, H * 0.2, W * 0.03); g.fill(); }
    g.fillStyle = '#ffffff'; g.fillRect(W * 0.48, H * 0.42, W * 0.04, H * 0.48);
    const ac = AWN[(b.style + b.col) % AWN.length];
    for (let i = 0; i < 6; i++) { g.fillStyle = i % 2 ? '#ffffff' : ac; g.beginPath(); g.moveTo(W * i / 6, H * 0.14); g.lineTo(W * (i + 1) / 6, H * 0.14); g.lineTo(W * (i + 1) / 6, H * 0.32); g.arc(W * (i + 0.5) / 6, H * 0.32, W / 12, 0, Math.PI); g.closePath(); g.fill(); }
    g.strokeStyle = INK; g.lineWidth = Math.max(1, o * 0.6); g.beginPath(); g.moveTo(0, H * 0.14); g.lineTo(W, H * 0.14); g.stroke();
    outline(g, W, H, o); return true;
  }
  if (sk === 'harbor' && b.mat === 's') {
    const col = CONTAINER[(b.seed >> 3) % CONTAINER.length];
    g.fillStyle = col; g.fillRect(0, 0, W, H);
    g.fillStyle = shade(col, -28);
    for (let x = W * 0.06; x < W; x += W / 9) g.fillRect(x, H * 0.06, W / 20, H * 0.88);
    g.fillStyle = shade(col, 30); g.fillRect(0, 0, W, H * 0.06); g.fillRect(0, H * 0.94, W, H * 0.06);
    g.fillStyle = 'rgba(255,255,255,0.75)'; g.font = `bold ${H * 0.1}px sans-serif`; g.textAlign = 'center'; g.fillText(['OCN', 'KRL', 'MAR', 'BLU'][(b.seed >> 5) % 4] + ' ' + (1000 + (b.seed % 9000)), W / 2, H * 0.24);
    g.strokeStyle = shade(col, -50); g.lineWidth = Math.max(1, pxm * 0.04);
    for (const x of [W * 0.62, W * 0.78]) { g.beginPath(); g.moveTo(x, H * 0.12); g.lineTo(x, H * 0.88); g.stroke(); }
    outline(g, W, H, o, true); return true;
  }
  if (sk === 'harbor' && b.mat === 'c') {
    const [base, dark] = WARE[b.style % WARE.length];
    g.fillStyle = base; g.fillRect(0, 0, W, H);
    g.fillStyle = dark; for (let x = 0; x < W; x += W / 10) g.fillRect(x, 0, W / 28, H);
    if (ground && door) { g.fillStyle = '#5b6170'; g.fillRect(W * 0.14, H * 0.26, W * 0.72, H * 0.74); g.fillStyle = '#6f7686'; for (let y = H * 0.3; y < H; y += H * 0.07) g.fillRect(W * 0.14, y, W * 0.72, H * 0.025); g.fillStyle = '#ffc531'; g.fillRect(W * 0.14, H * 0.22, W * 0.72, H * 0.05); }
    else if (!ground && b.row % 2) { g.fillStyle = '#3c4a5c'; g.fillRect(W * 0.15, H * 0.3, W * 0.7, H * 0.18); g.fillStyle = 'rgba(160,220,255,0.6)'; g.fillRect(W * 0.18, H * 0.32, W * 0.3, H * 0.05); }
    g.fillStyle = 'rgba(0,0,0,0.12)'; g.fillRect(0, H * 0.9, W, H * 0.1);
    if (b.top) { g.fillStyle = shade(base, 25); g.fillRect(0, 0, W, H * 0.07); }
    outline(g, W, H, o, true); return true;
  }
  if (sk === 'down' && b.mat === 'g') {
    const night = b.theme === 'night', lit = night && (b.seed % 5) < 3;
    const gr = g.createLinearGradient(0, 0, W, H);
    gr.addColorStop(0, night ? '#3f53a8' : '#8fd2f5'); gr.addColorStop(1, night ? '#212d6a' : '#3f8fd0');
    g.fillStyle = gr; g.fillRect(0, 0, W, H);
    if (lit) {
      const wg = g.createLinearGradient(0, H * 0.1, 0, H * 0.9); wg.addColorStop(0, '#ffe7a6'); wg.addColorStop(1, '#ffc370');
      g.fillStyle = wg; g.fillRect(W * 0.04, H * 0.08, W * 0.92, H * 0.78);
      g.fillStyle = 'rgba(60,40,80,0.55)'; // interior silhouettes: a desk lamp, a plant, a person
      const k = b.seed % 3;
      if (k === 0) { g.fillRect(W * 0.15, H * 0.62, W * 0.35, H * 0.06); g.fillRect(W * 0.22, H * 0.68, W * 0.04, H * 0.18); g.beginPath(); g.arc(W * 0.68, H * 0.5, W * 0.07, 0, 7); g.fill(); g.fillRect(W * 0.62, H * 0.57, W * 0.12, H * 0.29); }
      else if (k === 1) { g.beginPath(); g.ellipse(W * 0.3, H * 0.6, W * 0.1, H * 0.12, 0, 0, 7); g.fill(); g.fillRect(W * 0.26, H * 0.7, W * 0.08, H * 0.16); g.fillRect(W * 0.55, H * 0.66, W * 0.3, H * 0.05); }
      else { g.fillRect(W * 0.2, H * 0.55, W * 0.6, H * 0.06); g.fillRect(W * 0.6, H * 0.4, W * 0.05, H * 0.15); }
    } else if (night) { g.fillStyle = 'rgba(20,25,60,0.4)'; g.fillRect(W * 0.04, H * 0.08, W * 0.92, H * 0.78); }
    g.fillStyle = 'rgba(255,255,255,0.22)'; g.beginPath(); g.moveTo(W * 0.1, H); g.lineTo(W * 0.5, 0); g.lineTo(W * 0.64, 0); g.lineTo(W * 0.24, H); g.fill();
    g.fillStyle = night ? '#8d97c4' : '#d7e0ea';
    g.fillRect(0, H * 0.86, W, H * 0.14); g.fillRect(W * 0.48, 0, W * 0.04, H); g.fillRect(0, 0, W, H * 0.05);
    outline(g, W, H, o, true); return true;
  }
  if (sk === 'down' && b.mat === 'c') {
    const gr = g.createLinearGradient(0, 0, W, 0); gr.addColorStop(0, '#d5d1cc'); gr.addColorStop(1, '#bcb7b1');
    g.fillStyle = gr; g.fillRect(0, 0, W, H);
    const lit = b.theme === 'night' && (b.seed % 3) > 0;
    g.fillStyle = lit ? '#ffd68a' : '#4f6aa8'; g.fillRect(0, H * 0.3, W, H * 0.34);
    g.fillStyle = 'rgba(255,255,255,0.25)'; g.fillRect(0, H * 0.3, W, H * 0.05);
    g.fillStyle = '#9d978f'; for (let x = W / 4; x < W; x += W / 4) g.fillRect(x - 1, H * 0.3, 2, H * 0.34);
    if (ground && door) { g.fillStyle = '#2f3a52'; g.fillRect(W * 0.2, H * 0.68, W * 0.6, H * 0.32); g.fillStyle = 'rgba(255,214,140,0.8)'; g.fillRect(W * 0.24, H * 0.72, W * 0.52, H * 0.28); }
    outline(g, W, H, o, true); return true;
  }
  return false;
}
function outline(g, W, H, o, sq) { g.lineWidth = o; g.strokeStyle = INK; if (sq) g.strokeRect(0, 0, W, H); else { rr(g, 0, 0, W, H, pxm * 0.05); g.stroke(); } }

// ---------- rooftop props
export function propTex(b) {
  const key = `p${b.ptype}${b.seed % 4}${b.theme === 'night' ? 'n' : ''}`;
  let c = cache.get(key); if (c) return c;
  const W = b.w * pxm, H = b.h * pxm, o = Math.max(1.2, pxm * 0.05);
  c = mk(W + o * 2, H + o * 2); const g = c.getContext('2d'); g.translate(o, o);
  g.lineWidth = o; g.strokeStyle = INK; g.lineJoin = 'round';
  const k = b.ptype;
  if (k === 'ac') {
    rr(g, 0, 0, W, H, W * 0.08); g.fillStyle = '#c9ced8'; g.fill(); g.stroke();
    g.fillStyle = '#8b92a1'; g.beginPath(); g.arc(W * 0.35, H * 0.5, H * 0.3, 0, 7); g.fill(); g.stroke();
    g.strokeStyle = '#5b6170'; g.lineWidth = o * 0.6; g.beginPath(); g.moveTo(W * 0.35 - H * 0.25, H * 0.5); g.lineTo(W * 0.35 + H * 0.25, H * 0.5); g.moveTo(W * 0.35, H * 0.25); g.lineTo(W * 0.35, H * 0.75); g.stroke();
    g.fillStyle = '#8b92a1'; for (let i = 0; i < 3; i++) g.fillRect(W * 0.68, H * (0.25 + i * 0.18), W * 0.22, H * 0.08);
  } else if (k === 'tank') {
    g.strokeStyle = INK; g.lineWidth = o; g.beginPath(); g.moveTo(W * 0.2, H); g.lineTo(W * 0.3, H * 0.55); g.moveTo(W * 0.8, H); g.lineTo(W * 0.7, H * 0.55); g.moveTo(W * 0.24, H * 0.8); g.lineTo(W * 0.76, H * 0.8); g.stroke();
    g.fillStyle = '#b07a4a'; rr(g, W * 0.08, H * 0.08, W * 0.84, H * 0.5, W * 0.06); g.fill(); g.stroke();
    g.strokeStyle = '#7a4f2f'; g.lineWidth = o * 0.7; for (let x = W * 0.2; x < W * 0.9; x += W * 0.14) { g.beginPath(); g.moveTo(x, H * 0.1); g.lineTo(x, H * 0.56); g.stroke(); }
    g.fillStyle = '#5b6170'; g.fillRect(W * 0.06, H * 0.2, W * 0.88, H * 0.05); g.fillRect(W * 0.06, H * 0.44, W * 0.88, H * 0.05);
    g.fillStyle = '#7a4f2f'; g.beginPath(); g.moveTo(W * 0.04, H * 0.1); g.lineTo(W * 0.5, 0); g.lineTo(W * 0.96, H * 0.1); g.closePath(); g.fill(); g.strokeStyle = INK; g.lineWidth = o; g.stroke();
  } else if (k === 'antenna') {
    g.fillStyle = '#8b92a1'; g.fillRect(W * 0.35, H * 0.08, W * 0.3, H * 0.92); g.strokeRect(W * 0.35, H * 0.08, W * 0.3, H * 0.92);
    g.fillStyle = '#ff4d4d'; g.beginPath(); g.arc(W / 2, H * 0.06, W * 0.4, 0, 7); g.fill(); g.stroke();
    if (b.theme === 'night') { g.fillStyle = 'rgba(255,80,80,0.35)'; g.beginPath(); g.arc(W / 2, H * 0.06, W * 0.9, 0, 7); g.fill(); }
  } else if (k === 'crate') {
    rr(g, 0, 0, W, H, W * 0.04); g.fillStyle = '#c9965a'; g.fill(); g.stroke();
    g.strokeStyle = '#8f6238'; g.lineWidth = o * 0.8; g.strokeRect(W * 0.1, H * 0.1, W * 0.8, H * 0.8);
    g.beginPath(); g.moveTo(W * 0.1, H * 0.1); g.lineTo(W * 0.9, H * 0.9); g.stroke();
  } else if (k === 'sign') {
    g.strokeStyle = INK; g.lineWidth = o; g.beginPath(); g.moveTo(W * 0.25, H); g.lineTo(W * 0.25, H * 0.55); g.moveTo(W * 0.75, H); g.lineTo(W * 0.75, H * 0.55); g.stroke();
    const night = b.theme === 'night';
    const cols = ['#ff4fa0', '#4fd8ff', '#ffd23f', '#7dff8a'];
    const col = cols[b.seed % 4];
    rr(g, 0, 0, W, H * 0.6, W * 0.06); g.fillStyle = night ? '#2a2350' : '#ffffff'; g.fill(); g.stroke();
    g.font = `${H * 0.36}px "Lilita One", sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle';
    if (night) { g.shadowColor = col; g.shadowBlur = H * 0.3; }
    g.fillStyle = night ? col : ['#e8473a', '#2f6fb0', '#2f8f6f', '#e09a12'][b.seed % 4];
    g.fillText(['CAFE', 'SALE', 'HOTEL', 'PIZZA'][b.seed % 4], W / 2, H * 0.31);
    g.shadowBlur = 0;
  } else if (k === 'pot') {
    g.fillStyle = '#5aa83c'; g.beginPath(); g.arc(W * 0.5, H * 0.38, W * 0.42, 0, 7); g.fill(); g.stroke();
    g.fillStyle = '#7cc76a'; g.beginPath(); g.arc(W * 0.38, H * 0.3, W * 0.15, 0, 7); g.fill();
    g.fillStyle = '#c86a3c'; g.beginPath(); g.moveTo(W * 0.12, H * 0.55); g.lineTo(W * 0.88, H * 0.55); g.lineTo(W * 0.76, H); g.lineTo(W * 0.24, H); g.closePath(); g.fill(); g.stroke();
  }
  cache.set(key, c); return c;
}

// ---------- the crew: three workers who watch, duck when the ball swings close, and cheer
const SKIN = ['#f2c39a', '#c98b5e', '#8a5a3c'];
export function drawWorker(g, x, i, t, mood) {
  // mood: 0 idle, 1 cheer, 2 duck. Drawn in world units, feet at y = 0.
  const bob = Math.sin(t * 2.2 + i * 1.7) * 0.02;
  const duck = mood === 2 ? 0.35 : 0;
  const jump = mood === 1 ? Math.abs(Math.sin(t * 9 + i)) * 0.25 : 0;
  g.save(); g.translate(x, jump + bob);
  if (i === 1) g.scale(-1, 1);
  g.lineCap = 'round'; g.lineJoin = 'round';
  const lw = 0.07;
  // legs
  g.strokeStyle = INK; g.lineWidth = 0.2;
  g.beginPath(); g.moveTo(-0.1, 0.05); g.lineTo(-0.1, 0.55 - duck * 0.5); g.moveTo(0.1, 0.05); g.lineTo(0.1, 0.55 - duck * 0.5); g.stroke();
  g.strokeStyle = '#3f5f8f'; g.lineWidth = 0.13; g.stroke();
  // body (hi-vis vest)
  const by = 0.55 - duck * 0.5;
  g.fillStyle = '#ff8a2f'; g.strokeStyle = INK; g.lineWidth = lw;
  g.beginPath(); g.roundRect ? g.roundRect(-0.22, by, 0.44, 0.6, 0.1) : g.rect(-0.22, by, 0.44, 0.6); g.fill(); g.stroke();
  g.fillStyle = '#fff5b0'; g.fillRect(-0.22, by + 0.22, 0.44, 0.07);
  // arms
  g.strokeStyle = INK; g.lineWidth = 0.15;
  const sh = by + 0.5;
  const arm = (side) => {
    g.beginPath(); g.moveTo(side * 0.2, sh);
    if (mood === 1) g.lineTo(side * 0.38, sh + 0.45 + Math.sin(t * 12 + side) * 0.05);
    else if (mood === 2) g.lineTo(side * 0.12, sh + 0.42);
    else if (i === 0 && side > 0) g.lineTo(side * 0.3, sh - 0.15);
    else g.lineTo(side * 0.26, sh - 0.38);
    g.stroke();
  };
  arm(-1); arm(1);
  g.strokeStyle = '#ff8a2f'; g.lineWidth = 0.08; arm(-1); arm(1);
  if (i === 0 && mood === 0) { g.fillStyle = '#ffffff'; g.strokeStyle = INK; g.lineWidth = 0.04; g.fillRect(0.28, sh - 0.3, 0.22, 0.28); g.strokeRect(0.28, sh - 0.3, 0.22, 0.28); }
  // head
  const hy = by + 0.78;
  g.fillStyle = SKIN[i % 3]; g.strokeStyle = INK; g.lineWidth = lw;
  g.beginPath(); g.arc(0, hy, 0.19, 0, 7); g.fill(); g.stroke();
  g.fillStyle = INK; g.beginPath(); g.arc(0.07, hy + 0.02, 0.025, 0, 7); g.fill();
  if (mood === 1) { g.beginPath(); g.arc(0.05, hy - 0.06, 0.06, Math.PI, 0, true); g.fill(); }
  // hard hat
  g.fillStyle = ['#ffc531', '#ffffff', '#ffc531'][i % 3];
  g.beginPath(); g.arc(0, hy + 0.06, 0.21, 0, Math.PI); g.closePath(); g.fill(); g.stroke();
  g.fillRect(-0.26, hy + 0.04, 0.52, 0.06); g.strokeRect(-0.26, hy + 0.04, 0.52, 0.06);
  g.restore();
}

// protected-building marker: a green heart badge on a post
export function drawKeepSign(g, x, y, t) {
  const b = Math.sin(t * 3) * 0.08;
  g.save(); g.translate(x, y + b);
  g.strokeStyle = INK; g.lineWidth = 0.07;
  g.fillStyle = '#5ccf6a';
  g.beginPath(); g.arc(0, 0.7, 0.55, 0, 7); g.fill(); g.stroke();
  g.fillStyle = '#ffffff';
  g.beginPath(); g.moveTo(0, 0.45); g.bezierCurveTo(-0.45, 0.75, -0.25, 1.05, 0, 0.88); g.bezierCurveTo(0.25, 1.05, 0.45, 0.75, 0, 0.45); g.fill();
  g.beginPath(); g.moveTo(-0.12, 0.14); g.lineTo(0, -0.05); g.lineTo(0.12, 0.14); g.closePath(); g.fillStyle = '#5ccf6a'; g.fill(); g.stroke();
  g.restore();
}
