// Draws one frame: cached background, crane, blocks, ball, particles, floating text.
import { INK, tileTex, roofTex, chunkTex, crackTex, ballTex, backgroundTex, setScale, PAINTS, THEMES, shade } from './art.js';
import { drawFx, shake, texts } from './fx.js';

export const cam = { scale: 40, ox: 0, oy: 0, W: 0, H: 0, dpr: 1 };
let bg = null, bgKey = '';

export function fitCamera(lv, W, H, dpr) {
  cam.W = W; cam.H = H; cam.dpr = dpr;
  const left = lv.minX - 2.6, right = lv.maxX + 0.8, top = lv.jibY + 2.6;
  const groundFrac = H > W ? 0.8 : 0.86;
  const u = Math.max(0.62, Math.min(1.25, Math.min(W / 900, H / 520)));
  const topPx = 62 * u; // keep the jib clear of the HUD
  const s = Math.min(W / (right - left), (H * groundFrac - topPx) / top);
  cam.scale = s;
  cam.ox = W / 2 - ((left + right) / 2) * s; // screen x = ox + x*s
  cam.oy = H * groundFrac + Math.max(0, (H * groundFrac - top * s) * 0.0);
  setScale(s * dpr);
  bgKey = '';
}
export const toScreen = (x, y) => [cam.ox + x * cam.scale, cam.oy - y * cam.scale];
export const toWorld = (sx, sy) => [(sx - cam.ox) / cam.scale, (cam.oy - sy) / cam.scale];

export function drawFrame(g, S, lv, theme, opts) {
  const { dpr } = cam, s = cam.scale;
  const Wp = cam.W * dpr, Hp = cam.H * dpr;
  const key = `${theme}${Wp}x${Hp}${lv.name}`;
  if (key !== bgKey) { bg = backgroundTex(theme, Wp, Hp, cam.oy * dpr, lv.name.length * 31 + lv.buildings.length); bgKey = key; }
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.drawImage(bg, 0, 0);
  // world transform with shake
  const z = 1 + shake.zoom;
  g.setTransform(dpr * s * z, 0, 0, -dpr * s * z, dpr * (cam.ox + shake.x * s + (1 - z) * cam.W / 2), dpr * (cam.oy + shake.y * s + (1 - z) * cam.oy));
  const paint = PAINTS[opts.paint || 0];
  drawMast(g, lv, paint);
  // ground props: construction fence at far left, cones
  drawProps(g, lv, theme);
  // ball shadow
  if (S) {
    const bp = S.ball.body.translation(), h = Math.max(0, bp.y - S.ball.r);
    g.fillStyle = `rgba(30,20,50,${0.28 * Math.max(0, 1 - h / 14)})`;
    g.beginPath(); g.ellipse(bp.x, 0.02, S.ball.r * (1 + h * 0.05), 0.14, 0, 0, 7); g.fill();
  }
  // blocks
  if (S) for (const b of S.blocks) {
    if (b.removed) continue;
    const p = b.body.translation(), a = b.body.rotation();
    const tex = b.kind === 'roof' ? roofTex(b) : b.kind === 'chunk' ? chunkTex(b) : tileTex(Object.assign(b, { theme }));
    g.save(); g.translate(p.x, p.y); g.rotate(a);
    if (b.fading) g.globalAlpha = Math.max(0, 1 - (S.t - b.fading) / 1.2);
    const ow = tex.width / (s * dpr), oh = tex.height / (s * dpr);
    // body origin: centre for tiles/chunks; for roofs the collider is built around the origin too
    g.scale(1, -1);
    if (b.kind === 'roof') g.drawImage(tex, -ow / 2, -oh / 2 - 0, ow, oh);
    else g.drawImage(tex, -ow / 2, -oh / 2, ow, oh);
    if (b.kind !== 'chunk' && b.mat !== 'g' && b.mat !== 'x') {
      const f = b.hp / b.maxHp;
      if (f < 0.75) g.drawImage(crackTex(b, f < 0.4 ? 2 : 1), -b.w / 2, b.kind === 'roof' ? -b.h / 2 + b.h * 0.4 : -b.h / 2, b.w, b.kind === 'roof' ? b.h * 0.6 : b.h);
    }
    if (b.flash && S.t - b.flash < 0.08) { g.globalAlpha = 0.6; g.fillStyle = '#ffffff'; g.fillRect(-b.w / 2, -b.h / 2, b.w, b.h); }
    g.restore();
  }
  drawFx(g, 'back');
  // cable, hook and ball
  if (S) drawCrane(g, S, lv, paint, opts);
  drawFx(g, 'front');
  drawJib(g, lv, paint, S ? S.trolley.x : lv.startX);
  // aim reticle
  if (opts.aim && S) {
    const [ax, ay] = opts.aim;
    g.strokeStyle = 'rgba(255,255,255,0.75)'; g.lineWidth = 0.07; g.setLineDash([0.25, 0.2]);
    g.beginPath(); g.arc(ax, ay, 0.55, 0, 7); g.stroke(); g.setLineDash([]);
    g.fillStyle = 'rgba(255,255,255,0.85)'; g.beginPath(); g.arc(ax, ay, 0.1, 0, 7); g.fill();
  }
  // floating texts in screen space
  g.setTransform(dpr, 0, 0, dpr, 0, 0);
  for (const t of texts) {
    const [x, y] = toScreen(t.x, t.y);
    const k = t.t / t.life, pop = k < 0.15 ? 0.6 + k / 0.15 * 0.5 : k < 0.25 ? 1.1 - (k - 0.15) : 1;
    const size = (t.lbl ? 30 * (t.size || 1) : t.big ? 26 : 19) * Math.min(1.3, Math.max(0.7, cam.scale / 32)) * pop;
    g.globalAlpha = k > 0.75 ? (1 - k) / 0.25 : 1;
    g.font = `${size}px "Lilita One", "Fredoka", sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.lineWidth = size * 0.22; g.strokeStyle = INK; g.lineJoin = 'round'; g.strokeText(t.s, x, y);
    g.fillStyle = t.lbl ? (t.col || '#fff') : '#ffe066'; g.fillText(t.s, x, y);
    g.globalAlpha = 1;
  }
}

function truss(g, x0, y0, x1, y1, w, col, dark, horizontal) {
  // lattice girder between two points (axis-aligned)
  g.lineCap = 'round';
  g.strokeStyle = INK; g.lineWidth = 0.2;
  const L = horizontal ? x1 - x0 : y1 - y0, n = Math.max(1, Math.round(Math.abs(L) / w));
  const seg = L / n;
  const P = (u, v) => horizontal ? [x0 + u, y0 + v] : [x0 + v, y0 + u];
  const line = (a, b) => { g.moveTo(...a); g.lineTo(...b); };
  for (const pass of [0, 1]) {
    g.strokeStyle = pass ? col : INK; g.lineWidth = pass ? 0.09 : 0.2;
    g.beginPath();
    line(P(0, 0), P(L, 0)); line(P(0, w), P(L, w));
    for (let i = 0; i < n; i++) { line(P(i * seg, 0), P((i + 1) * seg, w)); line(P(i * seg, w), P(i * seg, 0)); }
    line(P(L, 0), P(L, w));
    g.stroke();
  }
}
function drawMast(g, lv, paint) {
  const x = lv.minX - 1.6, top = lv.jibY;
  // base
  g.fillStyle = '#7d8290'; g.fillRect(x - 0.5, 0, 2.3, 0.5); g.strokeStyle = INK; g.lineWidth = 0.08; g.strokeRect(x - 0.5, 0, 2.3, 0.5);
  truss(g, x, 0.5, x, top - 0.2, 1.3, paint.a, paint.b, false);
  // cab
  g.fillStyle = paint.a; g.strokeStyle = INK; g.lineWidth = 0.09;
  g.beginPath(); g.roundRect ? g.roundRect(x - 0.35, top - 1.9, 2.0, 1.5, 0.15) : g.rect(x - 0.35, top - 1.9, 2.0, 1.5); g.fill(); g.stroke();
  g.fillStyle = '#8fd2f5'; g.fillRect(x + 0.6, top - 1.65, 0.85, 0.85); g.strokeRect(x + 0.6, top - 1.65, 0.85, 0.85);
  g.fillStyle = 'rgba(255,255,255,0.5)'; g.fillRect(x + 0.7, top - 1.1, 0.15, 0.25);
}
function drawJib(g, lv, paint, tx) {
  const x0 = lv.minX - 3.2, x1 = lv.maxX + 0.6, y = lv.jibY;
  truss(g, x0, y + 0.05, x1, y + 0.05, 0.9, paint.a, paint.b, true);
  // apex and tie lines
  const ax = lv.minX - 1.6 + 0.65;
  g.strokeStyle = INK; g.lineWidth = 0.18; g.beginPath(); g.moveTo(ax - 0.6, y + 0.95); g.lineTo(ax, y + 2.4); g.lineTo(ax + 0.6, y + 0.95); g.stroke();
  g.strokeStyle = paint.a; g.lineWidth = 0.08; g.stroke();
  g.strokeStyle = INK; g.lineWidth = 0.05; g.beginPath(); g.moveTo(ax, y + 2.4); g.lineTo(x1 - 1, y + 0.95); g.moveTo(ax, y + 2.4); g.lineTo(x0 + 0.3, y + 0.95); g.stroke();
  // counterweight
  g.fillStyle = '#9097a3'; g.fillRect(x0 + 0.1, y - 0.9, 1.4, 1.0); g.lineWidth = 0.08; g.strokeRect(x0 + 0.1, y - 0.9, 1.4, 1.0);
  g.fillStyle = '#ffd23f'; for (let i = 0; i < 3; i++) { g.beginPath(); g.moveTo(x0 + 0.2 + i * 0.45, y - 0.85); g.lineTo(x0 + 0.42 + i * 0.45, y - 0.85); g.lineTo(x0 + 0.62 + i * 0.45, y - 0.2); g.lineTo(x0 + 0.4 + i * 0.45, y - 0.2); g.fill(); }
  // trolley
  g.fillStyle = shade(paint.a, -20); g.strokeStyle = INK; g.lineWidth = 0.08;
  g.fillRect(tx - 0.55, y - 0.35, 1.1, 0.45); g.strokeRect(tx - 0.55, y - 0.35, 1.1, 0.45);
  g.fillStyle = '#3a3f4b'; for (const dx of [-0.32, 0.32]) { g.beginPath(); g.arc(tx + dx, y + 0.12, 0.14, 0, 7); g.fill(); }
}
function drawCrane(g, S, lv, paint, opts) {
  const tx = S.trolley.x, ty = lv.jibY - 0.3;
  const bp = S.ball.body.translation(), r = S.ball.r;
  const dx = bp.x - tx, dy = bp.y - ty, d = Math.hypot(dx, dy) || 1;
  const ux = dx / d, uy = dy / d;
  // hook block sits 0.9 above the ball along the cable
  const hx = bp.x - ux * (r + 0.75), hy = bp.y - uy * (r + 0.75);
  g.strokeStyle = INK; g.lineWidth = 0.13; g.beginPath(); g.moveTo(tx - 0.12, ty); g.lineTo(hx - 0.1, hy); g.moveTo(tx + 0.12, ty); g.lineTo(hx + 0.1, hy); g.stroke();
  g.strokeStyle = '#d9dde6'; g.lineWidth = 0.045; g.stroke();
  // chain links
  const cx0 = hx, cy0 = hy, cx1 = bp.x - ux * r * 0.98, cy1 = bp.y - uy * r * 0.98;
  const n = 4;
  for (let i = 0; i < n; i++) {
    const t = (i + 0.5) / n, x = cx0 + (cx1 - cx0) * t, y = cy0 + (cy1 - cy0) * t;
    g.save(); g.translate(x, y); g.rotate(Math.atan2(uy, ux) + (i % 2 ? Math.PI / 2 : 0) * 0);
    g.strokeStyle = INK; g.lineWidth = 0.12; g.beginPath(); g.ellipse(0, 0, 0.17, i % 2 ? 0.05 : 0.1, 0, 0, 7); g.stroke();
    g.strokeStyle = '#a0a6b4'; g.lineWidth = 0.05; g.stroke(); g.restore();
  }
  // hook block
  g.save(); g.translate(hx, hy); g.rotate(Math.atan2(uy, ux) + Math.PI / 2);
  g.fillStyle = paint.a; g.strokeStyle = INK; g.lineWidth = 0.08;
  g.beginPath(); g.roundRect ? g.roundRect(-0.32, -0.25, 0.64, 0.5, 0.1) : g.rect(-0.32, -0.25, 0.64, 0.5); g.fill(); g.stroke();
  g.fillStyle = INK; g.fillRect(-0.32, -0.04, 0.64, 0.08);
  g.restore();
  // ball
  const tex = ballTex(r, opts.ballSkin || 0), sd = cam.scale * cam.dpr;
  g.save(); g.translate(bp.x, bp.y); g.rotate(S.ball.body.rotation()); g.scale(1, -1);
  g.drawImage(tex, -tex.width / sd / 2, -tex.height / sd / 2, tex.width / sd, tex.height / sd);
  g.restore();
  // speed streak
  const v = S.ball.body.linvel(), sp = Math.hypot(v.x, v.y);
  if (sp > 7) {
    g.globalAlpha = Math.min(0.5, (sp - 7) / 12); g.strokeStyle = '#ffffff'; g.lineWidth = r * 1.2; g.lineCap = 'round';
    g.beginPath(); g.moveTo(bp.x - v.x * 0.02, bp.y - v.y * 0.02); g.lineTo(bp.x - v.x * 0.07, bp.y - v.y * 0.07); g.stroke(); g.globalAlpha = 1;
  }
}
function drawProps(g, lv, theme) {
  // hazard barrier left of the site and a couple of cones
  const x = lv.minX + 0.4;
  g.strokeStyle = INK; g.lineWidth = 0.07;
  for (const cx of [x + 1.2, lv.maxX - 1.5]) {
    g.fillStyle = '#ff7a2f'; g.beginPath(); g.moveTo(cx - 0.3, 0); g.lineTo(cx, 0.75); g.lineTo(cx + 0.3, 0); g.closePath(); g.fill(); g.stroke();
    g.fillStyle = '#ffffff'; g.fillRect(cx - 0.17, 0.28, 0.34, 0.12);
  }
  g.fillStyle = '#ffffff'; g.fillRect(x + 2, 0.5, 2.2, 0.38); g.strokeRect(x + 2, 0.5, 2.2, 0.38);
  g.save(); g.beginPath(); g.rect(x + 2, 0.5, 2.2, 0.38); g.clip(); g.fillStyle = '#e8473a';
  for (let i = 0; i < 6; i++) { g.beginPath(); g.moveTo(x + 2 + i * 0.45, 0.5); g.lineTo(x + 2.22 + i * 0.45, 0.5); g.lineTo(x + 2.42 + i * 0.45, 0.88); g.lineTo(x + 2.2 + i * 0.45, 0.88); g.fill(); }
  g.restore();
  g.fillStyle = '#7d8290'; g.fillRect(x + 2.2, 0, 0.12, 0.5); g.fillRect(x + 3.9, 0, 0.12, 0.5);
}
