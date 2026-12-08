// Douse renderer: cached sky and building layers, soft per-cell overlays (char, heat, wet, smoke),
// sprite flames with additive glow, the water stream, truck and ladder, cats, particles and the aim preview.
import { INK, THEMES, backgroundTex, drawRoom, drawSlab, drawWallStrip, drawIWall, drawDoorFrame, drawRoofGable, drawRoofFlat, drawWindow, drawItem, flameSprite, glowSprite, drawCat, drawTruck, drawLadder, drawBasket } from './art.js';
import { drawFx, shake, texts } from './fx.js';
import { T, CELL } from './sim.js';

export const cam = { scale: 40, ox: 0, oy: 0, W: 0, H: 0, dpr: 1, x: 0 };
let bg = null, bgKey = '';
export function fitCamera(lv, W, H, dpr, hudTop = 60) {
  cam.W = W; cam.H = H; cam.dpr = dpr;
  cam.portrait = H > W * 1.15;
  const groundFrac = cam.portrait ? 0.84 : 0.88;
  const maxW = Math.max(...lv.buildings.map(b => b.w));
  const viewW = cam.portrait ? maxW + 4.5 : maxW + 13;
  const s = Math.min((H * groundFrac - hudTop) / (lv.topY + 2.2), W / viewW);
  cam.scale = s; cam.oy = H * groundFrac;
  cam.minX = lv.minX; cam.maxX = lv.maxX;
  bgKey = '';
}
// keep the basket and the building it faces in frame
export function camTarget(S) {
  const s = cam.scale, TK = S.truck, dir = TK.to != null ? S.lv.spots[TK.to].dir : TK.dir, tx = TK.to != null ? S.lv.spots[TK.to].x : TK.x;
  const vw = cam.W / s, m = cam.portrait ? -4 : 4.8; // portrait shows the basket at the edge, landscape the whole truck
  let left = dir > 0 ? tx - m : tx + m - vw;
  left = Math.max(cam.minX, Math.min(cam.maxX - cam.W / s, left));
  return left;
}
export function followCam(S, dt, snap) {
  const want = camTarget(S);
  cam.x = snap ? want : cam.x + (want - cam.x) * Math.min(1, dt * 2.6);
  cam.ox = -cam.x * cam.scale;
}
export const toScreen = (x, y) => [cam.ox + x * cam.scale, cam.oy - y * cam.scale];
export const toWorld = (sx, sy) => [(sx - cam.ox) / cam.scale, (cam.oy - sy) / cam.scale];

// ---------------- building layer (world cache)
let bl = null, blKey = '', blDirty = true;
export function invalidateBuildings() { blDirty = true; }
function buildLayer(S, lv) {
  const px = Math.min(56, Math.max(18, cam.scale * Math.min(cam.dpr, 1.5)));
  const x0 = lv.buildings[0].x - 1.5, x1 = Math.max(...lv.buildings.map(b => b.x + b.w)) + 1.5, y1 = lv.topY + 1.2;
  const w = Math.ceil((x1 - x0) * px), h = Math.ceil((y1 + 0.3) * px);
  if (!bl || bl.width !== w || bl.height !== h) { bl = document.createElement('canvas'); bl.width = w; bl.height = h; }
  const g = bl.getContext('2d');
  g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, w, h);
  g.setTransform(px, 0, 0, -px, -x0 * px, y1 * px);
  lv.buildings.forEach((b, bi) => {
    const fl = b.floors.length;
    for (let f = 0; f < fl; f++) {
      const F = b.floors[f], y = f * 3 + 0.5;
      let acc = 0;
      F.rooms.forEach((rw, ri) => { drawRoom(g, b.x + acc, y, rw, 2.5, (bi * 7 + f * 3 + ri * 2 + (lv.w || 0)) % 6); acc += rw; });
      drawSlab(g, b.x, f * 3, b.w, 0.5, b.mat);
      acc = 0;
      F.rooms.forEach((rw, ri) => { acc += rw; if (ri === F.rooms.length - 1) return; const cx = b.x + Math.round(acc / CELL) * CELL - CELL; if (F.doors === false) drawIWall(g, cx, y, CELL, 2.5); else { drawIWall(g, cx, y + 2, CELL, 0.5); drawDoorFrame(g, cx, y, CELL, 2); } });
      drawWallStrip(g, b.x, y, CELL, 2.5, b.mat); drawWallStrip(g, b.x + b.w - CELL, y, CELL, 2.5, b.mat);
    }
    const top = fl * 3;
    if (b.roof === 'gable') { drawSlab(g, b.x, top, b.w, 0.5, b.mat); drawRoofGable(g, b.x, top + 0.5, b.w, Math.round(b.w / CELL / 2.6) * CELL - 0.5, b.mat); }
    else drawRoofFlat(g, b.x, top, b.w, b.mat);
  });
  for (const it of S.items) if (!it.gone) drawItem(g, it);
  for (const wd of S.windows) drawWindow(g, wd.x - CELL / 2 + 0.05, wd.r0 * CELL + 0.05, CELL - 0.1, 3 * CELL - 0.1, wd.open ? (wd.brokeBy === 'open' || lv.buildings[wd.b].floors[wd.f].open ? 'open' : 'broken') : 'glass');
  bl.x0 = x0; bl.y1 = y1; bl.px = px;
  blDirty = false;
}

// ---------------- per-cell overlays (NX x NY images drawn with smoothing for soft edges)
let ov = null, ovG = null, ovImg = null, smk = null, smkG = null, smkImg = null, glo = null, gloG = null, gloImg = null, fir = null, firG = null, firImg = null;
let T8 = 0;
function overlays(S) {
  const NX = S.NX, NY = S.NY;
  if (!ov || ov.width !== NX || ov.height !== NY) {
    const mk = () => { const c = document.createElement('canvas'); c.width = NX; c.height = NY; return c; };
    ov = mk(); ovG = ov.getContext('2d'); ovImg = ovG.createImageData(NX, NY);
    smk = mk(); smkG = smk.getContext('2d'); smkImg = smkG.createImageData(NX, NY);
    glo = mk(); gloG = glo.getContext('2d'); gloImg = gloG.createImageData(NX, NY);
    fir = mk(); firG = fir.getContext('2d'); firImg = firG.createImageData(NX, NY);
  }
  const a = ovImg.data, sm = smkImg.data, gl = gloImg.data, fi = firImg.data;
  for (let r = 0; r < NY; r++) for (let c = 0; c < NX; c++) {
    const k = r * NX + c, p = ((NY - 1 - r) * NX + c) * 4, mf = S.maxFuel[k], t = S.type[k];
    // char and burn-through
    let ch = 0;
    if (mf > 0) { const f = 1 - S.fuel[k] / mf; ch = t === T.AIR || t === T.DOOR ? Math.min(0.85, f * 1.1) : f > 0.97 ? 1 : f * 0.8; }
    const wet = Math.min(1, S.wet[k]);
    if (ch > 0.02) { a[p] = 34; a[p + 1] = 24; a[p + 2] = 30; a[p + 3] = ch * 235; }
    else if (wet > 0.05) { a[p] = 110; a[p + 1] = 170; a[p + 2] = 235; a[p + 3] = wet * 70; }
    else a[p + 3] = 0;
    // smoke per compartment
    const cp = S.comp[k];
    const s = cp >= 0 ? S.smoke[cp] : 0;
    if (s > 0.02) { const d = 60 - s * 30; sm[p] = d; sm[p + 1] = d - 6; sm[p + 2] = d + 8; sm[p + 3] = Math.min(0.85, s * 0.95) * 255; } else sm[p + 3] = 0;
    // heat glow (additive)
    const h = Math.max(0, S.heat[k] - 0.35) + (S.burn[k] > 0 ? 0.25 : 0);
    if (h > 0.02) { gl[p] = 255; gl[p + 1] = 120 + Math.min(1, h) * 60; gl[p + 2] = 40; gl[p + 3] = Math.min(1, h) * 150; } else gl[p + 3] = 0;
    // fire body: hot yellow core fading to orange-red
    const b = S.burn[k];
    if (b > 0) {
      const d = ((k + NX < NX * NY && S.burn[k + NX] > 0) ? 0.5 : 0) + ((k + 2 * NX < NX * NY && S.burn[k + 2 * NX] > 0) ? 0.5 : 0);
      const fl = 0.85 + 0.15 * Math.sin(T8 + (k * 2.399));
      fi[p] = 255; fi[p + 1] = 70 + d * 150 * fl; fi[p + 2] = 25 + d * 70; fi[p + 3] = (0.45 + Math.min(1, b) * 0.4 + d * 0.15) * 255 * fl;
    } else fi[p + 3] = 0;
  }
  ovG.putImageData(ovImg, 0, 0); smkG.putImageData(smkImg, 0, 0); gloG.putImageData(gloImg, 0, 0); firG.putImageData(firImg, 0, 0);
}
function drawGrid(g, S, img) {
  // the image is NX x NY, flipped so row 0 is at the bottom: draw it un-flipped in a y-down frame
  g.save(); g.scale(1, -1);
  g.imageSmoothingEnabled = true;
  g.drawImage(img, S.x0, -S.NY * CELL, S.NX * CELL, S.NY * CELL);
  g.restore();
}

// ---------------- frame
const hash = k => { k = (k ^ 61) ^ (k >>> 16); k *= 9; k ^= k >>> 4; k *= 0x27d4eb2d; return (k ^ (k >>> 15)) >>> 0; };
export function drawFrame(g, S, lv, theme, o) {
  const { W, H, dpr, scale: s } = cam;
  const now = o.now;
  // sky (screen space, cached per size)
  const key = theme + W + 'x' + H + s.toFixed(2);
  if (key !== bgKey) { bg = backgroundTex(theme, Math.ceil(W * dpr), Math.ceil(H * dpr), cam.oy * dpr, (lv.w + 3) * 977); bgKey = key; blDirty = true; }
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.drawImage(bg, 0, 0);
  if (blDirty || blKey !== s.toFixed(2)) { buildLayer(S, lv); blKey = s.toFixed(2); }
  // world transform (y up) with shake
  const sx = shake.x * s, sy = shake.y * s;
  g.setTransform(dpr * s, 0, 0, -dpr * s, dpr * (cam.ox + sx), dpr * (cam.oy + sy));
  const L = cam.x - 1, R = cam.x + W / s + 1;
  // parking markers on the kerb
  for (let i = 0; i < lv.spots.length; i++) {
    const sp = lv.spots[i]; if (i === S.truck.spot && S.truck.to == null) continue;
    const px = sp.x, hl = o.hoverSpot === i;
    g.fillStyle = hl ? '#ffd23f' : 'rgba(255,255,255,.75)'; g.strokeStyle = INK; g.lineWidth = 0.06;
    g.beginPath(); g.roundRect ? g.roundRect(px - 0.55, 0.15, 1.1, 1.1, 0.2) : g.rect(px - 0.55, 0.15, 1.1, 1.1); g.fill(); g.stroke();
    g.save(); g.translate(px, 0.7); g.scale(1, -1); g.fillStyle = INK; g.font = '700 0.8px Fredoka, sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(sp.dir > 0 ? 'P' : 'P', 0, 0.04); g.restore();
    g.fillStyle = INK; g.fillRect(px - 0.05, -0.1, 0.1, 0.25);
  }
  // building layer
  g.save(); g.scale(1, -1); g.drawImage(bl, bl.x0, -bl.y1, bl.width / bl.px, bl.height / bl.px); g.restore();
  T8 = now * 8; overlays(S);
  drawGrid(g, S, ov);
  // cats (inside, under smoke)
  for (const c of S.cats) if (c.st !== 'saved' && c.st !== 'lost') drawCat(g, c.x, c.y + 0.02, c.coat, c.st === 'walk' ? 'walk' : c.st === 'wait' ? 'wait' : 'hide', c.face, now + c.coat);
  drawGrid(g, S, smk);
  // flames
  const NX = S.NX, N = S.NX * S.NY, flames = [];
  for (let k = 0; k < N; k++) if (S.burn[k] > 0) { const x = S.x0 + (k % NX + 0.5) * CELL; if (x > L && x < R) flames.push(k); }
  const step = flames.length > 260 ? 2 : 1;
  g.save(); g.globalCompositeOperation = 'lighter';
  g.globalAlpha = 0.9;
  const glw = glowSprite(64);
  for (let i = 0; i < flames.length; i += step * 2) { const k = flames[i], b = S.burn[k], x = S.x0 + (k % NX + 0.5) * CELL, y = ((k / NX | 0) + 0.3) * CELL, r = 1.2 + b * 1.6; g.drawImage(glw, x - r, y - r * 0.8, r * 2, r * 2); }
  g.globalAlpha = 1; drawGrid(g, S, glo); g.restore();
  drawGrid(g, S, fir);
  // flame tongues rise from the top edge of each burning patch
  for (let i = 0; i < flames.length; i++) {
    const k = flames[i], up = k + NX;
    if (up < N && S.burn[up] > 0) continue;
    const b = S.burn[k], hs = hash(k), ph = (hs % 100) / 16;
    if (step > 1 && hs % 2) continue;
    const x = S.x0 + (k % NX + 0.5) * CELL + Math.sin(now * 5 + ph) * 0.06, y = (k / NX | 0) * CELL + CELL * 0.35;
    const fl = 0.8 + 0.2 * Math.sin(now * (9 + (hs % 7)) + ph) + 0.1 * Math.sin(now * 21 + ph * 2);
    const w = 0.55 + b * 0.6 + (hs % 5) * 0.06, h = w * (1.5 + (hs % 3) * 0.25) * fl;
    const spr = flameSprite(hs % 3, 48);
    g.save(); g.translate(x, y); g.rotate(Math.sin(now * 3 + ph) * 0.08 - (S.lv.wind || 0) * 0.04); g.scale(1, -1); g.drawImage(spr, -w / 2, -h, w, h); g.restore();
  }
  // water stream
  drawWater(g, S);
  drawFx(g, 'back');
  // truck, ladder, basket
  const TK = S.truck, B = S.basket, dir = TK.dir, N0 = S.nozzle();
  const aimA = Math.atan2(S.ctl.ay - N0.y, S.ctl.ax - N0.x);
  g.save();
  if (dir < 0) { g.translate(TK.x * 2, 0); g.scale(-1, 1); }
  const tbx = TK.x - 0.9, tby = 2.4, bx = dir > 0 ? B.x : TK.x * 2 - B.x;
  drawLadder(g, tbx, tby, bx - 0.1, B.y + 0.1, o.paint);
  drawTruck(g, TK.x, now, o.paint, true);
  g.restore();
  // basket faces the building: mirror around the basket for the rear spot
  g.save(); if (dir < 0) { g.translate(B.x * 2, 0); g.scale(-1, 1); }
  drawBasket(g, B.x, B.y, dir < 0 ? Math.PI - aimA : aimA, now, S.spraying, o.paint);
  g.restore();
  drawFx(g, 'front');
  // aim preview and reticle
  if (o.aim && !S.done) drawAim(g, S, o);
  // floating text
  drawTexts(g, s);
}

function drawWater(g, S) {
  const D = S.drops; if (!D.length) return;
  g.lineCap = 'round';
  g.strokeStyle = 'rgba(120,190,255,.35)'; g.lineWidth = 0.2; g.beginPath();
  for (const d of D) if (!d.fog && !d.foam) { g.moveTo(d.px, d.py); g.lineTo(d.x, d.y); }
  g.stroke();
  g.strokeStyle = 'rgba(235,248,255,.95)'; g.lineWidth = 0.08; g.beginPath();
  for (const d of D) if (!d.fog && !d.foam) { g.moveTo(d.px, d.py); g.lineTo(d.x, d.y); }
  g.stroke();
  // foam: fat white blobs
  g.fillStyle = 'rgba(255,255,255,.9)'; g.beginPath();
  for (const d of D) if (d.foam) { g.moveTo(d.x + 0.13, d.y); g.arc(d.x, d.y, 0.13, 0, 7); }
  g.fill();
  // fog: soft mist
  g.fillStyle = 'rgba(220,240,255,.18)'; g.beginPath();
  for (const d of D) if (d.fog) { const r = 0.2 + (0.55 - d.life) * 0.9; g.moveTo(d.x + r, d.y); g.arc(d.x, d.y, r, 0, 7); }
  g.fill();
}

function drawAim(g, S, o) {
  const p = S.preview(S.ctl.ax, S.ctl.ay, S.ctl.nozzle);
  const n = Math.max(3, Math.floor(p.pts.length * (o.previewLen || 0.55)));
  for (let i = 1; i < n; i++) {
    const [x, y] = p.pts[i], a = 1 - i / n;
    g.fillStyle = `rgba(255,255,255,${0.75 * a})`; g.beginPath(); g.arc(x, y, 0.07 + 0.03 * a, 0, 7); g.fill();
  }
  // reticle at the aim point
  const x = S.ctl.ax, y = S.ctl.ay, t = o.now;
  g.strokeStyle = 'rgba(255,255,255,.9)'; g.lineWidth = 0.07;
  g.beginPath(); g.arc(x, y, 0.38 + Math.sin(t * 6) * 0.03, 0, 7); g.stroke();
  g.beginPath(); g.moveTo(x - 0.6, y); g.lineTo(x - 0.25, y); g.moveTo(x + 0.25, y); g.lineTo(x + 0.6, y); g.moveTo(x, y - 0.6); g.lineTo(x, y - 0.25); g.moveTo(x, y + 0.25); g.lineTo(x, y + 0.6); g.stroke();
}

function drawTexts(g, s) {
  for (const t of texts) {
    const k = t.t / t.life, a = k > 0.75 ? (1 - k) / 0.25 : 1, pop = k < 0.12 ? 0.6 + k / 0.12 * 0.5 : k < 0.22 ? 1.1 - (k - 0.12) * 1 : 1;
    g.save(); g.translate(t.x, t.y); g.scale(1, -1); g.globalAlpha = a;
    const size = (t.lbl ? 0.85 : t.big ? 1.15 : 0.8) * (t.size || 1) * pop;
    g.font = `${size}px "Lilita One", Fredoka, sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.lineJoin = 'round'; g.lineWidth = size * 0.22; g.strokeStyle = INK; g.strokeText(t.s, 0, 0);
    g.fillStyle = t.col || '#ffd23f'; g.fillText(t.s, 0, 0);
    g.restore();
  }
  void s;
}
export { THEMES };
