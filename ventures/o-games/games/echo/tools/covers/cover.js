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

// layouts per format: where Pip sits, how big, where the title goes
const L = {
  land: (W, H) => ({ U: H, px: W * 0.25, py: H * 0.55, ps: H / 84, tx: W * 0.735, ty: H * 0.4, ts: H * 0.21, talign: 'center' }),
  port: (W, H) => ({ U: W * 1.15, px: W * 0.5, py: H * 0.6, ps: W / 92, tx: W * 0.5, ty: H * 0.2, ts: W * 0.2, talign: 'center' }),
  sq:   (W, H) => ({ U: W, px: W * 0.5, py: H * 0.6, ps: W / 100, tx: W * 0.5, ty: H * 0.2, ts: W * 0.19, talign: 'center' }),
};

const VARIANTS = {
  // A: the core image, Pip pings and the dark cave answers
  ping(g, W, H, f) {
    const o = L[f](W, H), pal = WORLDS[0], U = o.U; sd = 7;
    g.fillStyle = pal.bg; g.fillRect(0, 0, W, H);
    g.drawImage(cave(W, H, U, pal, o.px, o.py, U * 0.95, { topY: f === 'land' ? 0.12 : 0.34, botY: 0.9 }), 0, 0);
    g.globalCompositeOperation = 'lighter'; g.drawImage(glowSprite(pal.sonar, 128), o.px - U * 0.3, o.py - U * 0.3, U * 0.6, U * 0.6); g.globalCompositeOperation = 'source-over';
    rings(g, o.px, o.py, U, pal.sonar, [U * 0.22, U * 0.42, U * 0.66]);
    for (const [dx, dy, l] of [[0.55, -0.2, 0], [0.75, 0.12, 1], [-0.45, -0.08, 0]]) { g.save(); g.translate(o.px + dx * U * (f === 'land' ? 1 : 0.5), o.py + dy * U); g.scale(o.ps * 0.55, o.ps * 0.55); g.globalCompositeOperation = 'lighter'; g.drawImage(glowSprite(l ? '#b8ffd8' : '#ffd98a', 48), -30, -30, 60, 60); g.globalCompositeOperation = 'source-over'; drawMoth(g, 0.4 + dx, dx * 3, !!l); g.restore(); }
    g.save(); g.translate(o.px, o.py); drawBat(g, SKINS[0], 0.9, { ping: 1, scale: o.ps }); g.restore();
    title(g, W, H, U, o.tx, o.ty, o.ts, pal.accent, pal.sonar, o.talign);
  },
  // B: crystal world, pink and bright, a luna moth to chase
  crystal(g, W, H, f) {
    const o = L[f](W, H), pal = WORLDS[2], U = o.U; sd = 23;
    g.fillStyle = pal.bg; g.fillRect(0, 0, W, H);
    g.drawImage(cave(W, H, U, pal, o.px, o.py, U * 1.05, { topY: f === 'land' ? 0.12 : 0.34, botY: 0.88, spikes: 1.3 }), 0, 0);
    // crystals on the floor that echo the ping
    const cr = f === 'land' ? [[0.62, 0.86], [0.83, 0.83], [0.12, 0.87]] : [[0.2, 0.88], [0.8, 0.86]];
    for (const [cx, cy] of cr) { const x = W * cx, y = H * cy, s = U * 0.05;
      g.save(); g.globalCompositeOperation = 'lighter'; g.drawImage(glowSprite(pal.accent, 80), x - s * 3, y - s * 3.4, s * 6, s * 6); g.restore();
      for (const [ox, h, w] of [[-0.6, 1.4, 0.45], [0, 2.2, 0.55], [0.6, 1.2, 0.4]]) { g.beginPath(); g.moveTo(x + ox * s - w * s, y); g.lineTo(x + ox * s, y - h * s); g.lineTo(x + ox * s + w * s, y); g.closePath(); g.fillStyle = mix(pal.accent, '#ffffff', 0.25); g.fill(); g.strokeStyle = '#fff'; g.lineWidth = U * 0.003; g.stroke(); } }
    rings(g, o.px, o.py, U, pal.sonar, [U * 0.3, U * 0.55]);
    const mx = o.px + (f === 'land' ? U * 0.42 : U * 0.18), my = o.py - U * 0.17;
    g.save(); g.translate(mx, my); g.scale(o.ps * 0.9, o.ps * 0.9); g.globalCompositeOperation = 'lighter'; g.drawImage(glowSprite('#b8ffd8', 64), -40, -40, 80, 80); g.globalCompositeOperation = 'source-over'; drawMoth(g, 0.7, 1, true); g.restore();
    g.save(); g.translate(o.px, o.py); g.rotate(-0.12); drawBat(g, SKINS.find(s => s.id === 'rose') || SKINS[0], -0.6, { scale: o.ps }); g.restore();
    title(g, W, H, U, o.tx, o.ty, o.ts, pal.accent, pal.sonar, o.talign);
  },
  // C: tension, Pip mid-ping with a spider's eyes waiting in the dark
  spider(g, W, H, f) {
    const o = L[f](W, H), pal = WORLDS[3], U = o.U; sd = 41;
    g.fillStyle = pal.bg; g.fillRect(0, 0, W, H);
    g.drawImage(cave(W, H, U, pal, o.px, o.py, U * 0.8, { topY: f === 'land' ? 0.13 : 0.34, botY: 0.9 }), 0, 0);
    rings(g, o.px, o.py, U, pal.sonar, [U * 0.2, U * 0.38]);
    // spider in the dark: silk thread and red eyes
    const sx = f === 'land' ? W * 0.84 : W * 0.8, sy = f === 'land' ? H * 0.68 : H * 0.42;
    g.strokeStyle = withA('#e8ffe5', 0.35); g.lineWidth = U * 0.003; g.beginPath(); g.moveTo(sx, 0); g.lineTo(sx, sy - U * 0.04); g.stroke();
    g.save(); g.globalCompositeOperation = 'lighter'; g.drawImage(glowSprite('#ff5a6e', 64), sx - U * 0.11, sy - U * 0.11, U * 0.22, U * 0.22); g.restore();
    g.fillStyle = '#ff6a6a'; for (const d of [-1, 1]) { g.beginPath(); g.arc(sx + d * U * 0.022, sy, U * 0.015, 0, 6.29); g.fill(); }
    g.fillStyle = '#fff'; for (const d of [-1, 1]) { g.beginPath(); g.arc(sx + d * U * 0.022 - U * 0.005, sy - U * 0.005, U * 0.005, 0, 6.29); g.fill(); }
    g.save(); g.translate(o.px, o.py); drawBat(g, SKINS[0], 0.2, { ping: 1, scared: 1, scale: o.ps }); g.restore();
    title(g, W, H, U, o.tx, o.ty, o.ts, pal.accent, pal.sonar, o.talign);
  },
};

window.renderCover = (v, f, W, H) => { const c = document.getElementById('c'); c.width = W; c.height = H; const g = c.getContext('2d'); VARIANTS[v](g, W, H, f); };
