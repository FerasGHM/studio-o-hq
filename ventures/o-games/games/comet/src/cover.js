// Store covers, drawn with the game's own renderer. cover.html?w=1920&h=1080&v=a
import * as R from './render.js';

const q = new URLSearchParams(location.search);
const W = +q.get('w') || 1920, H = +q.get('h') || 1080, V = q.get('v') || 'a';
const cv = document.getElementById('c'); cv.width = W; cv.height = H;
const g = cv.getContext('2d');

function title(x, y, size) {
  g.save(); g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = `700 ${size}px Fredoka`;
  g.lineJoin = 'round';
  g.lineWidth = size * 0.2; g.strokeStyle = '#1b1530'; g.strokeText('Comet Kip', x, y + size * 0.06);
  g.strokeText('Comet Kip', x, y);
  const gr = g.createLinearGradient(0, y - size / 2, 0, y + size / 2);
  gr.addColorStop(0, '#fff7d6'); gr.addColorStop(0.55, '#ffd34d'); gr.addColorStop(1, '#ff9a3d');
  g.fillStyle = gr; g.fillText('Comet Kip', x, y);
  g.restore();
}

// ---- v2 covers (2026-12-11 audit): big Kip, visible action, brighter, distinct layouts ----
function kip(x, y, sc, vx, vy, sk, trail, wm) {
  if (trail) R.drawTail(g, trail, sk, 0.6, wm);
  g.save(); g.translate(x, y); g.scale(sc, sc);
  R.drawComet(g, 0, 0, vx, vy, sk, 0.6, 0, false);
  const a = Math.atan2(vy, vx), lx = Math.cos(a) * 2.2, ly = Math.sin(a) * 2.2;
  g.strokeStyle = 'rgba(27,21,48,0.85)'; g.lineWidth = 1.4; g.beginPath(); g.arc(0, 0, 11.6, 0, 7); g.stroke();
  // excited open grin
  const mx = lx * 0.6, my = 2.6 + ly * 0.4;
  g.fillStyle = '#1b1530'; g.beginPath(); g.moveTo(mx - 3.6, my); g.quadraticCurveTo(mx, my + 0.6, mx + 3.6, my); g.quadraticCurveTo(mx + 3.2, my + 4.6, mx, my + 4.8); g.quadraticCurveTo(mx - 3.2, my + 4.6, mx - 3.6, my); g.fill();
  g.fillStyle = '#ff7a8a'; g.beginPath(); g.ellipse(mx, my + 3.4, 1.8, 1.1, 0, 0, 7); g.fill();
  g.restore();
}
function arcPts(x0, y0, cx, cy, x1, y1, n) { const a = []; for (let k = 0; k <= n; k++) { const f = k / n, u = 1 - f; a.push([u * u * x0 + 2 * u * f * cx + f * f * x1, u * u * y0 + 2 * u * f * cy + f * f * y1]); } return a; }
function dots(pts, size) { g.fillStyle = '#ffffff'; pts.forEach((p, i) => { g.globalAlpha = 0.85 - 0.5 * i / pts.length; g.beginPath(); g.arc(p[0], p[1], size, 0, 7); g.fill(); }); g.globalAlpha = 1; }
function brighten(world) {
  const col = ['255,190,150', '255,150,220', '120,230,255'][world];
  const gr = g.createRadialGradient(W * 0.45, H * 0.55, 0, W * 0.45, H * 0.55, Math.max(W, H) * 0.7);
  gr.addColorStop(0, `rgba(${col},0.30)`); gr.addColorStop(1, `rgba(${col},0.06)`);
  g.save(); g.globalCompositeOperation = 'screen'; g.fillStyle = gr; g.fillRect(0, 0, W, H); g.restore();
}
async function drawV2() {
  await document.fonts.load('700 100px Fredoka');
  const portrait = H > W, square = W === H;
  const world = V === 'd' ? 1 : V === 'e' ? 0 : 2;
  const sk = R.SKINS[V === 'd' ? 3 : V === 'e' ? 0 : 1];
  g.drawImage(R.background(world, W, H, 1), 0, 0); brighten(world);
  R.drawStarfield(g, W, H, 0, 0, 1.3);
  // world space: landscape is 676x380 units; portrait/square squeeze x and stretch y
  const S = portrait ? W / 400 : square ? W / 540 : H / 380;
  const P = (x, y) => portrait ? [x * 0.55, y * 1.55 + 30] : square ? [x * 0.75, y * 1.1 + 25] : [x, y];
  g.save(); g.translate(W / 2, H / 2); g.scale(S, S);
  const planet = (x, y, r, o, goal, i) => { const [px, py] = P(x, y); const pl = { x: px, y: py, r, o, s: 1, goal }; R.drawRing(g, pl, px, py, world, 0.2, 'idle'); R.drawPlanet(g, pl, i, px, py, world, 0.3); return pl; };
  if (V === 'd') { // Dash: Kip swoops from bottom-left toward the flag, mine beside the dotted line
    planet(215, 20, 62, 100, true, 0);
    const [kx, ky] = P(-120, 70), [cx, cy] = P(40, -60), [tx, ty] = P(130, -10);
    dots(arcPts(kx + 40, ky - 30, cx, cy, tx, ty, 14), 5);
    const [mx, my] = P(70, 55); R.drawMine(g, mx, my, 22, 0.5);
    const [ax, ay] = P(-330, 200);
    kip(kx, ky, 4.6, 1, -0.75, sk, arcPts(ax, ay, kx - 120, ky + 10, kx, ky, 40), 4.2);
    const [sx, sy] = P(0, -40); R.drawStarPickup(g, sx, sy, 0.4, 0);
  } else if (V === 'e') { // Near miss: Kip threads between two mines, flag planet ahead
    planet(275, -10, 70, 108, true, 0);
    const [kx, ky] = P(-30, 35);
    const [m1x, m1y] = P(70, -70), [m2x, m2y] = P(90, 120);
    R.drawMine(g, m1x, m1y, 24, 0.3); R.drawMine(g, m2x, m2y, 24, 0.9, 1);
    const [sx, sy] = P(110, 20), [s2x, s2y] = P(165, 10); R.drawStarPickup(g, sx, sy, 0.4, 0); R.drawStarPickup(g, s2x, s2y, 0.4, 1);
    const [ax, ay] = P(-340, 90);
    kip(kx, ky, 4.8, 1, -0.12, sk, arcPts(ax, ay, kx - 150, ky + 40, kx, ky, 40), 4.4);
  } else { // Launch: Kip leaves a big planet's orbit, dotted arc to the flag past a black hole
    const big = planet(-250, 150, 95, 150, false, 1);
    planet(235, -85, 55, 88, true, 0);
    const [hx, hy] = P(60, 40); R.drawHole(g, { x: hx, y: hy, r: 26 }, 0.8);
    const [kx, ky] = P(-110, 20), [cx, cy] = P(40, -170), [tx, ty] = P(160, -95);
    dots(arcPts(kx + 50, ky - 40, cx, cy, tx, ty, 14), 5);
    const a0 = -2.0; const tr = arcPts(big.x + Math.cos(a0) * big.o, big.y + Math.sin(a0) * big.o, kx - 90, ky + 10, kx, ky, 40);
    kip(kx, ky, 4.4, 1, -0.9, sk, tr, 4);
  }
  g.restore();
  const ts = portrait ? W * 0.15 : square ? W * 0.12 : H * 0.12;
  title(portrait ? W / 2 : square ? W / 2 : W * 0.28, portrait ? H * 0.12 : H * 0.12, ts);
  document.title = 'ready';
}

async function draw() {
  if ('def'.includes(V)) return drawV2();
  await document.fonts.load('700 100px Fredoka');
  const world = V === 'b' ? 1 : V === 'c' ? 2 : 0;
  g.drawImage(R.background(world, W, H, 1), 0, 0);
  R.drawStarfield(g, W, H, 0, 0, 1.3);
  const S = Math.min(W, H) / 380; // world-to-pixel scale for the scene
  const portrait = H > W;
  g.save();
  g.translate(W / 2, H * (portrait ? 0.6 : 0.56)); g.scale(S, S);
  const sk = R.SKINS[V === 'b' ? 3 : V === 'c' ? 1 : 0];
  // scene: start planet bottom-left, goal right, Kip mid-flight with a long tail
  const A = { x: -150, y: 60, r: 34, o: 80, s: 1 }, B = { x: 155, y: -30, r: 40, o: 92, s: 1, goal: true };
  if (portrait) { A.x = -70; A.y = 120; B.x = 70; B.y = -110; }
  R.drawRing(g, A, A.x, A.y, world, 0.2, 'idle');
  R.drawRing(g, B, B.x, B.y, world, 0.2, 'idle');
  R.drawPlanet(g, A, 1, A.x, A.y, world, 0.3);
  R.drawPlanet(g, B, 0, B.x, B.y, world, 0.3);
  if (V === 'c') R.drawHole(g, { x: portrait ? 90 : 20, y: portrait ? 60 : 95, r: 16 }, 0.8);
  else R.drawMine(g, portrait ? 95 : 10, portrait ? 40 : 90, 15, 0.5);
  // flight path from A's ring toward B's ring
  const sx = A.x + 40, sy = A.y - 70, ex = portrait ? 0 : -8, ey = portrait ? -5 : -28;
  const trail = []; for (let k = 0; k <= 40; k++) { const f = k / 40; trail.push([sx + (ex - sx) * f, sy + (ey - sy) * f + Math.sin(f * 3) * 4]); }
  const stars = portrait ? [[25, -40], [45, -70]] : [[40, -40], [80, -50]];
  stars.forEach((s, i) => R.drawStarPickup(g, s[0], s[1], 0.4, i));
  R.drawTail(g, trail, sk, 0.6, 2.3);
  g.save(); g.translate(ex, ey); g.scale(2.4, 2.4); R.drawComet(g, 0, 0, ex - sx, ey - sy, sk, 0.6, 0, false); g.restore();
  g.restore();
  const square = W === H;
  const ts = portrait ? W * 0.17 : square ? W * 0.135 : Math.min(W * 0.095, H * 0.16);
  title(W / 2, portrait ? H * 0.16 : H * 0.15, ts);
  document.title = 'ready';
}
draw();
