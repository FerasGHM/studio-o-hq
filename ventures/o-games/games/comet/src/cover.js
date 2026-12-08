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

async function draw() {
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
