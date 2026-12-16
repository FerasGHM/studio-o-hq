// Store covers v3 (16 Dec, 10-point blind checklist): one dominant, clearly excited Kip (big eyes, raised brows,
// wide open mouth), smaller goal so Kip is the single focal point, same in-game art. Not shipped to players.
// Built by tools/covers3.mjs -> store/cover-{g,h}-{landscape,portrait,square}.png
import * as R from '../../src/render.js';

const q = new URLSearchParams(location.search);
const W = +q.get('w') || 1920, H = +q.get('h') || 1080, V = q.get('v') || 'g';
const cv = document.getElementById('c'); cv.width = W; cv.height = H;
const g = cv.getContext('2d');

function title(x, y, size) {
  g.save(); g.textAlign = 'center'; g.textBaseline = 'middle';
  g.font = `700 ${size}px Fredoka`; g.lineJoin = 'round';
  g.lineWidth = size * 0.2; g.strokeStyle = '#1b1530'; g.strokeText('Comet Kip', x, y + size * 0.06); g.strokeText('Comet Kip', x, y);
  const gr = g.createLinearGradient(0, y - size / 2, 0, y + size / 2);
  gr.addColorStop(0, '#fff7d6'); gr.addColorStop(0.55, '#ffd34d'); gr.addColorStop(1, '#ff9a3d');
  g.fillStyle = gr; g.fillText('Comet Kip', x, y);
  g.restore();
}
// Kip with an excited face: the game's own body and tail, a bigger expression drawn on top
function kip(x, y, sc, vx, vy, sk, trail, wm) {
  if (trail) R.drawTail(g, trail, sk, 0.6, wm);
  g.save(); g.translate(x, y); g.scale(sc, sc);
  R.drawComet(g, 0, 0, vx, vy, sk, 0.6, 0, false);
  // repaint the face area with the body colour, then draw the bigger face
  const body = g.createRadialGradient(-3.5, -4, 1, 0, 0, 11.5); body.addColorStop(0, '#ffffff'); body.addColorStop(1, sk.body);
  g.fillStyle = body; g.beginPath(); g.arc(0, 0, 11.5, 0, 7); g.fill();
  g.strokeStyle = 'rgba(27,21,48,0.9)'; g.lineWidth = 1.4; g.beginPath(); g.arc(0, 0, 11.6, 0, 7); g.stroke();
  const a = Math.atan2(vy, vx), lx = Math.cos(a) * 1.4, ly = Math.sin(a) * 1.4;
  // eyes: white, big dark pupils looking along travel, two highlights
  for (const s of [-1, 1]) {
    const ex = s * 4.2 + lx * 0.4, ey = -2.6 + ly * 0.3;
    g.fillStyle = '#ffffff'; g.beginPath(); g.ellipse(ex, ey, 3.1, 3.7, 0, 0, 7); g.fill();
    g.strokeStyle = '#1b1530'; g.lineWidth = 0.7; g.stroke();
    g.fillStyle = '#1b1530'; g.beginPath(); g.ellipse(ex + lx, ey + ly * 0.8, 2.1, 2.6, 0, 0, 7); g.fill();
    g.fillStyle = '#ffffff'; g.beginPath(); g.arc(ex + lx - 0.8, ey + ly * 0.8 - 1.1, 0.75, 0, 7); g.fill();
    g.beginPath(); g.arc(ex + lx + 0.7, ey + ly * 0.8 + 0.9, 0.35, 0, 7); g.fill();
    // raised brows
    g.strokeStyle = '#1b1530'; g.lineWidth = 1.1; g.lineCap = 'round';
    g.beginPath(); g.moveTo(ex - 2.2 * s, ey - 6.4); g.quadraticCurveTo(ex + 0.4 * s, ey - 7.6, ex + 2.8 * s, ey - 5.2); g.stroke();
  }
  // wide open "whee" mouth with tongue
  const mx = lx * 0.5, my = 3.6 + ly * 0.3;
  g.fillStyle = '#1b1530'; g.beginPath(); g.moveTo(mx - 4.6, my - 0.4); g.quadraticCurveTo(mx, my + 0.6, mx + 4.6, my - 0.4);
  g.quadraticCurveTo(mx + 4.2, my + 6.2, mx, my + 6.4); g.quadraticCurveTo(mx - 4.2, my + 6.2, mx - 4.6, my - 0.4); g.fill();
  g.fillStyle = '#ff6f86'; g.beginPath(); g.ellipse(mx, my + 4.6, 2.6, 1.6, 0, 0, 7); g.fill();
  // cheeks
  g.fillStyle = 'rgba(255,110,140,0.45)'; g.beginPath(); g.arc(-7.6, 2.6, 1.9, 0, 7); g.arc(7.6, 2.6, 1.9, 0, 7); g.fill();
  g.restore();
}
function arcPts(x0, y0, cx, cy, x1, y1, n) { const a = []; for (let k = 0; k <= n; k++) { const f = k / n, u = 1 - f; a.push([u * u * x0 + 2 * u * f * cx + f * f * x1, u * u * y0 + 2 * u * f * cy + f * f * y1]); } return a; }
function dots(pts, size) { g.fillStyle = '#ffffff'; pts.forEach((p, i) => { g.globalAlpha = 0.85 - 0.5 * i / pts.length; g.beginPath(); g.arc(p[0], p[1], size, 0, 7); g.fill(); }); g.globalAlpha = 1; }
function brighten(world) {
  const col = ['255,190,150', '255,150,220', '120,230,255'][world];
  const gr = g.createRadialGradient(W * 0.4, H * 0.58, 0, W * 0.4, H * 0.58, Math.max(W, H) * 0.7);
  gr.addColorStop(0, `rgba(${col},0.32)`); gr.addColorStop(1, `rgba(${col},0.05)`);
  g.save(); g.globalCompositeOperation = 'screen'; g.fillStyle = gr; g.fillRect(0, 0, W, H); g.restore();
}
async function draw() {
  await document.fonts.load('700 100px Fredoka');
  const portrait = H > W, square = W === H;
  const world = V === 'g' ? 1 : 2;
  const sk = R.SKINS[V === 'g' ? 3 : 1];
  g.drawImage(R.background(world, W, H, 1), 0, 0); brighten(world);
  R.drawStarfield(g, W, H, 0, 0, 1.3);
  const S = portrait ? W / 400 : square ? W / 540 : H / 380;
  const P = (x, y) => portrait ? [x * 0.55, y * 1.55 + 40] : square ? [x * 0.75, y * 1.1 + 30] : [x, y];
  g.save(); g.translate(W / 2, H / 2); g.scale(S, S);
  const planet = (x, y, r, o, goal, i) => { const [px, py] = P(x, y); const pl = { x: px, y: py, r, o, s: 1, goal }; R.drawRing(g, pl, px, py, world, 0.2, 'idle'); R.drawPlanet(g, pl, i, px, py, world, 0.3); return pl; };
  if (V === 'g') { // Dash v3: big excited Kip swoops up toward a smaller flag planet, mine beside the line
    planet(240, -15, 44, 74, true, 0);
    const [kx, ky] = P(-95, 60), [cx, cy] = P(70, -95), [tx, ty] = P(180, -40);
    dots(arcPts(kx + 55, ky - 45, cx, cy, tx, ty, 14), 5);
    const [mx, my] = P(95, 45); R.drawMine(g, mx, my, 20, 0.5);
    const [ax, ay] = P(-340, 210);
    kip(kx, ky, 6.0, 1, -0.75, sk, arcPts(ax, ay, kx - 130, ky + 15, kx, ky, 40), 5.4);
    const [sx, sy] = P(30, -70); R.drawStarPickup(g, sx, sy, 0.4, 0);
  } else { // Launch v3: Kip leaves a big planet's orbit, dotted arc to the flag past a black hole
    const big = planet(-260, 165, 90, 140, false, 1);
    planet(245, -95, 42, 72, true, 0);
    const [hx, hy] = P(80, 40); R.drawHole(g, { x: hx, y: hy, r: 24 }, 0.8);
    const [kx, ky] = P(-90, 10), [cx, cy] = P(60, -175), [tx, ty] = P(180, -110);
    dots(arcPts(kx + 60, ky - 50, cx, cy, tx, ty, 14), 5);
    const a0 = -2.0; const tr = arcPts(big.x + Math.cos(a0) * big.o, big.y + Math.sin(a0) * big.o, kx - 100, ky + 10, kx, ky, 40);
    kip(kx, ky, 5.8, 1, -0.9, sk, tr, 5.2);
  }
  g.restore();
  const ts = portrait ? W * 0.15 : square ? W * 0.12 : H * 0.12;
  title(portrait || square ? W / 2 : (V === 'h' ? W * 0.3 : W / 2), portrait ? H * 0.1 : H * 0.11, ts);
  document.title = 'ready';
}
draw();
