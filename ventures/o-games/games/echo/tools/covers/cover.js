// Cover art for the portals, drawn with the game's own art code (Pip, moths, palette).
import { SKINS, drawBat, drawMoth, glowSprite, withA, mix } from '../../src/art.js';
import { WORLDS } from '../../src/levels.js';

const TITLE = window.TITLE || 'Echo Pip';
let sd = 1; const rnd = () => ((sd = (sd * 16807) % 2147483647) / 2147483647);

// A cave wall band along one edge: wavy rim with stalactites/stalagmites, painted in the world's rock colours.
function wall(g, W, H, U, top, pal, base, amp, spikes) {
  const pts = [];
  for (let x = -20; x <= W + 20; x += U * 0.02) pts.push([x, base + Math.sin(x / (U * 0.23) + (top ? 1 : 4)) * amp + Math.sin(x / (U * 0.07)) * amp * 0.25]);
  g.beginPath(); g.moveTo(-20, top ? -20 : H + 20);
  for (const [x, y] of pts) {
    const sp = spikes.find(s => Math.abs(s.x - x) < s.w);
    const d = sp ? (1 - Math.abs(sp.x - x) / sp.w) * sp.h : 0;
    g.lineTo(x, y + (top ? d : -d));
  }
  g.lineTo(W + 20, top ? -20 : H + 20); g.closePath();
  const R = pal.rock, gr = g.createLinearGradient(0, top ? 0 : H, 0, base);
  gr.addColorStop(0, R[2]); gr.addColorStop(0.7, R[1]); gr.addColorStop(1, R[0]);
  g.fillStyle = gr; g.fill();
  g.save(); g.clip();
  for (const [w, c] of [[U * 0.05, withA(R[0], 0.9)], [U * 0.018, mix(R[0], pal.rim, 0.35)], [U * 0.006, pal.rim]]) { g.lineWidth = w; g.strokeStyle = c; g.stroke(); }
  g.restore();
}

function cave(W, H, U, pal, cx, cy, reach, opts = {}) {
  const c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d');
  const sp = (top) => { const a = []; for (let i = 0; i < 6; i++) a.push({ x: rnd() * W, w: U * (0.04 + rnd() * 0.05), h: U * (0.08 + rnd() * 0.16) * (opts.spikes ?? 1) }); return a; };
  wall(g, W, H, U, true, pal, H * (opts.topY ?? 0.16), U * 0.03, sp(true));
  wall(g, W, H, U, false, pal, H * (opts.botY ?? 0.86), U * 0.03, sp(false));
  // only what the ping reaches is visible
  g.globalCompositeOperation = 'destination-in';
  const m = g.createRadialGradient(cx, cy, reach * 0.15, cx, cy, reach);
  m.addColorStop(0, 'rgba(0,0,0,1)'); m.addColorStop(0.75, 'rgba(0,0,0,0.85)'); m.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = m; g.fillRect(0, 0, W, H);
  return c;
}

function rings(g, cx, cy, U, col, rs) {
  g.save(); g.globalCompositeOperation = 'lighter';
  rs.forEach((r, i) => { g.lineWidth = U * (0.012 - i * 0.002); g.strokeStyle = withA(col, 0.75 - i * 0.18); g.beginPath(); g.arc(cx, cy, r, 0, 6.2832); g.stroke(); });
  g.restore();
}

function title(g, W, H, U, x, y, size, col, acc, align = 'center') {
  g.save(); g.textAlign = align; g.textBaseline = 'middle'; g.font = `800 ${size}px Baloo, sans-serif`;
  g.shadowColor = acc; g.shadowBlur = size * 0.35; g.fillStyle = '#fff'; g.fillText(TITLE, x, y);
  g.shadowBlur = 0; g.lineWidth = size * 0.05; g.strokeStyle = withA(col, 0.9); g.strokeText(TITLE, x, y); g.fillStyle = '#fbf8ff'; g.fillText(TITLE, x, y);
  g.restore();
}

// Layout per format. Pip is big: body >= 50 px wide at the 240x135 thumbnail (games playbook), with a light halo
// behind for contrast. a = anchor for Pip, b = anchor for the variant's second subject, t = title.
const L = {
  land: (W, H) => ({ U: H, a: [W * 0.3, H * 0.58], ps: H / 56, b: [W * 0.78, H * 0.62], bs: H / 70, t: [W * 0.72, H * 0.2], ts: H * 0.18 }),
  port: (W, H) => ({ U: W * 1.1, a: [W * 0.5, H * 0.66], ps: W / 46, b: [W * 0.76, H * 0.33], bs: W / 68, t: [W * 0.5, H * 0.12], ts: W * 0.19 }),
  sq:   (W, H) => ({ U: W, a: [W * 0.4, H * 0.63], ps: W / 50, b: [W * 0.82, H * 0.42], bs: W / 72, t: [W * 0.5, H * 0.13], ts: W * 0.17 }),
};
function backdrop(g, W, H, o, pal, opt = {}) {
  const [px, py] = o.a, U = o.U;
  const bg = g.createRadialGradient(px, py, U * 0.05, px, py, Math.hypot(W, H) * 0.8);
  bg.addColorStop(0, mix(pal.sonar, pal.bg, 0.15)); bg.addColorStop(0.2, mix(pal.sonar, pal.bg, 0.55)); bg.addColorStop(0.5, mix(pal.accent, pal.bg, 0.78)); bg.addColorStop(1, pal.bg);
  g.fillStyle = bg; g.fillRect(0, 0, W, H);
  g.drawImage(cave(W, H, U, pal, px, py, Math.max(W, H) * 1.2, { topY: opt.topY ?? 0.1, botY: opt.botY ?? 0.93, spikes: opt.spikes ?? 0.8 }), 0, 0);
  rings(g, px, py, U, mix(pal.sonar, '#ffffff', 0.4), opt.rings || [U * 0.42, U * 0.62, U * 0.86]);
}
function pip(g, o, skin, f, opts, rot = 0) {
  const [px, py] = o.a;
  g.save(); g.translate(px, py); g.rotate(rot);
  g.save(); g.globalCompositeOperation = 'lighter'; g.globalAlpha = 0.25; g.drawImage(glowSprite('#ffffff', 128), -o.ps * 30, -o.ps * 30, o.ps * 60, o.ps * 60); g.restore();
  drawBat(g, skin, f, Object.assign({ scale: o.ps }, opts)); g.restore();
}
function spider(g, x, y, s, top) {
  g.strokeStyle = 'rgba(235,255,230,0.85)'; g.lineWidth = s * 0.9; g.beginPath(); g.moveTo(x, top); g.lineTo(x, y - s * 6); g.stroke();
  g.lineCap = 'round'; g.strokeStyle = '#121a12'; g.lineWidth = s * 2.4;
  for (const d of [-1, 1]) for (let i = 0; i < 4; i++) { const a = -0.9 + i * 0.6; g.beginPath(); g.moveTo(x + d * s * 4, y); g.quadraticCurveTo(x + d * s * 14, y + Math.sin(a) * s * 10 - s * 7, x + d * s * 18, y + Math.sin(a) * s * 15 + s * 6); g.stroke(); }
  g.fillStyle = '#2b3a2a'; g.strokeStyle = '#e5ffe2'; g.lineWidth = s * 1.2;
  g.beginPath(); g.ellipse(x, y + s * 2, s * 9, s * 10, 0, 0, 6.29); g.fill(); g.stroke();
  g.fillStyle = '#3d5039'; g.beginPath(); g.ellipse(x, y - s * 6, s * 5.5, s * 5, 0, 0, 6.29); g.fill();
  g.save(); g.globalCompositeOperation = 'lighter'; g.drawImage(glowSprite('#ff5a6e', 64), x - s * 12, y - s * 18, s * 24, s * 24); g.restore();
  g.fillStyle = '#ff6a6a'; for (const d of [-1, 1]) { g.beginPath(); g.arc(x + d * s * 2.4, y - s * 6.5, s * 1.7, 0, 6.29); g.fill(); }
  g.fillStyle = '#fff'; for (const d of [-1, 1]) { g.beginPath(); g.arc(x + d * s * 2.4 - s * 0.5, y - s * 7, s * 0.55, 0, 6.29); g.fill(); }
}
function crystals(g, pts, s, pal) {
  for (const [x, y, k] of pts) { const q = s * k;
    g.save(); g.globalCompositeOperation = 'lighter'; g.drawImage(glowSprite(pal.accent, 80), x - q * 4, y - q * 4.5, q * 8, q * 8); g.restore();
    for (const [ox, h, w] of [[-0.7, 1.5, 0.45], [0, 2.4, 0.6], [0.7, 1.3, 0.4]]) { g.beginPath(); g.moveTo(x + (ox - w) * q, y); g.lineTo(x + ox * q, y - h * q); g.lineTo(x + (ox + w) * q, y); g.closePath(); g.fillStyle = mix(pal.accent, '#ffffff', 0.3); g.fill(); g.strokeStyle = '#fff'; g.lineWidth = q * 0.06; g.stroke(); } }
}

const VARIANTS = {
  // A: the core image. Pip shouts a ping and the dark cave answers in rings.
  ping(g, W, H, f) {
    const o = L[f](W, H), pal = WORLDS[0]; sd = 7;
    backdrop(g, W, H, o, pal);
    // extra sonar arcs travelling right, like the in-game ring front
    rings(g, o.a[0], o.a[1], o.U, '#ffffff', [o.U * 1.05, o.U * 1.25]);
    pip(g, o, SKINS[0], 1.1, { ping: 1 });
    title(g, W, H, o.U, o.t[0], o.t[1], o.ts, pal.accent, pal.sonar);
  },
  // B: the reward. Pip lunges for a big luna moth over glowing crystals.
  crystal(g, W, H, f) {
    const o = L[f](W, H), pal = WORLDS[2]; sd = 23;
    backdrop(g, W, H, o, pal, { spikes: 1.1, rings: [o.U * 0.5, o.U * 0.8] });
    crystals(g, f === 'land' ? [[W * 0.08, H * 0.95, 1.3], [W * 0.58, H * 0.97, 1], [W * 0.95, H * 0.96, 1.5]] : [[W * 0.12, H * 0.97, 1.4], [W * 0.88, H * 0.96, 1.2]], o.bs * 1.4, pal);
    const [bx, by] = o.b;
    g.save(); g.translate(bx, by); g.scale(o.bs * 2.2, o.bs * 2.2); g.globalCompositeOperation = 'lighter'; g.drawImage(glowSprite('#b8ffd8', 64), -40, -40, 80, 80); g.globalCompositeOperation = 'source-over'; drawMoth(g, 0.7, 1, true); g.restore();
    pip(g, o, SKINS.find(s => s.id === 'rose') || SKINS[0], -0.5, { ping: 1 }, -0.18);
    title(g, W, H, o.U, o.t[0], o.t[1], o.ts, pal.accent, pal.sonar);
  },
  // C: the threat. A spider drops into the ping light and Pip's eyes go wide.
  spider(g, W, H, f) {
    const o = L[f](W, H), pal = WORLDS[3]; sd = 41;
    backdrop(g, W, H, o, pal, { rings: [o.U * 0.45, o.U * 0.7] });
    const [bx, by] = o.b; spider(g, bx, by, o.bs * 1.2, 0);
    pip(g, o, SKINS[0], 0.25, { ping: 1, scared: 1 }, 0.1);
    title(g, W, H, o.U, o.t[0], o.t[1], o.ts, pal.accent, pal.sonar);
  },
};

window.renderCover = (v, f, W, H) => { const c = document.getElementById('c'); c.width = W; c.height = H; const g = c.getContext('2d'); VARIANTS[v](g, W, H, f); };
