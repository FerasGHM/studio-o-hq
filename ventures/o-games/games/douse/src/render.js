// Douse renderer: cached sky and building layers, soft per-cell overlays (char, heat, wet, smoke),
// sprite flames with additive glow, the water stream, truck and ladder, cats, particles and the aim preview.
import { INK, THEMES, backgroundTex, drawRoom, drawSlab, drawWallStrip, drawIWall, drawDoorFrame, drawRoofGable, drawRoofFlat, drawWindow, drawItem, flameSprite, glowSprite, drawCat, drawTruck, drawLadder, drawBasket } from './art.js';
import { drawFx, shake, texts } from './fx.js';
import { T, CELL } from './sim.js';

export const cam = { scale: 40, ox: 0, oy: 0, W: 0, H: 0, dpr: 1, x: 0 };
let bgKey = '', bgEl = null;
export function setBgCanvas(el) { bgEl = el; bgKey = ''; }
// Portrait shows the front of the truck (cab, turntable, ladder), the basket and the whole building it faces;
// landscape shows the whole truck. The scale is the largest that fits that span and the tallest building.
const BACK_L = 4.8, BACK_P = -0.8, TRUCK_OFF = 7; // metres of road shown behind the truck's centre (portrait: from the cab)
export function fitCamera(lv, W, H, dpr, hudTop = 60) {
  cam.W = W; cam.H = H; cam.dpr = dpr;
  cam.portrait = H > W * 1.15;
  const maxW = Math.max(...lv.buildings.map(b => b.w));
  const viewW = (cam.portrait ? BACK_P + 0.5 : BACK_L + 1.2) + TRUCK_OFF + maxW, sceneH = lv.topY + 2.2;
  if (cam.portrait) {
    const ctrl = Math.max(170, H * 0.24);
    const s = Math.min((H - hudTop - ctrl) / sceneH, W / viewW);
    cam.scale = s;
    // centre the scene in the space between the top HUD and the control band; the street fills the rest
    cam.oy = H - ctrl - Math.max(0, (H - hudTop - ctrl - sceneH * s) * 0.35);
  } else {
    const groundFrac = 0.88, s = Math.min((H * groundFrac - hudTop) / sceneH, W / viewW);
    cam.scale = s; cam.oy = H * groundFrac;
  }
  cam.minX = lv.minX; cam.maxX = lv.maxX;
  bgKey = '';
}
// keep the truck's front, the basket and the building it faces in frame
export function camTarget(S) {
  const s = cam.scale, TK = S.truck, sp = TK.to != null ? S.lv.spots[TK.to] : null, dir = sp ? sp.dir : TK.dir, tx = sp ? sp.x : TK.x;
  const vw = cam.W / s, m = cam.portrait ? BACK_P : BACK_L;
  let left = dir > 0 ? tx - m : tx + m - vw;
  left = Math.max(cam.minX, Math.min(cam.maxX - vw, left));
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
  const span = Math.max(...lv.buildings.map(b => b.x + b.w)) - lv.buildings[0].x + 3;
  // 1:1 with the screen (crisp at any DPR) unless that would make the cached layer too big for a phone's GPU
  const ht = lv.topY + 1.5, px = Math.max(12, Math.min(cam.scale * cam.dpr, 4096 / span, 4096 / ht, Math.sqrt(9e6 / (span * ht))));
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

// ---------------- per-cell overlays: two NX x NY images (char+wet+smoke under, heat+fire body over),
// drawn with smoothing for soft edges and clipped to the cells that actually hold something
const mkOv = (NX, NY) => { const c = document.createElement('canvas'); c.width = NX; c.height = NY; const x = c.getContext('2d'); return { c, x, img: x.createImageData(NX, NY), bb: [0, 0, 0, 0], pbb: [0, 0, NX, NY] }; };
let ovA = null, ovB = null;
let T8 = 0;
function overlays(S) {
  const NX = S.NX, NY = S.NY;
  if (!ovA || ovA.c.width !== NX || ovA.c.height !== NY) { ovA = mkOv(NX, NY); ovB = mkOv(NX, NY); }
  const a = ovA.img.data, f = ovB.img.data;
  let a0 = NX, a1 = -1, ar0 = NY, ar1 = -1, b0 = NX, b1 = -1, br0 = NY, br1 = -1;
  for (let r = 0; r < NY; r++) {
    const pr = NY - 1 - r;
    for (let c = 0; c < NX; c++) {
      const k = r * NX + c, p = (pr * NX + c) * 4, mf = S.maxFuel[k], t = S.type[k];
      // char / wet, then smoke composited over it
      let cr = 0, cg = 0, cb = 0, ca = 0;
      if (mf > 0) { const q = 1 - S.fuel[k] / mf, ch = t === T.AIR || t === T.DOOR ? Math.min(0.85, q * 1.1) : q > 0.97 ? 1 : q * 0.8; if (ch > 0.02) { cr = 34; cg = 24; cb = 30; ca = ch * 0.92; } }
      if (ca === 0) { const wet = S.wet[k]; if (wet > 0.05) { cr = 110; cg = 170; cb = 235; ca = Math.min(1, wet) * 0.27; } }
      const cp = S.comp[k], sm = cp >= 0 ? S.smoke[cp] : 0;
      if (sm > 0.02) {
        const sa = Math.min(0.8, sm * 0.9), d = 60 - sm * 30, oa = sa + ca * (1 - sa);
        cr = (d * sa + cr * ca * (1 - sa)) / oa; cg = ((d - 6) * sa + cg * ca * (1 - sa)) / oa; cb = ((d + 8) * sa + cb * ca * (1 - sa)) / oa; ca = oa;
      }
      if (ca > 0) { a[p] = cr; a[p + 1] = cg; a[p + 2] = cb; a[p + 3] = ca * 255; if (c < a0) a0 = c; if (c > a1) a1 = c; if (pr < ar0) ar0 = pr; if (pr > ar1) ar1 = pr; } else a[p + 3] = 0;
      // heat tint and fire body (kept under 70% so the room and the cat still read through it)
      const bn = S.burn[k], h = Math.max(0, S.heat[k] - 0.4);
      if (bn > 0) {
        const d = ((k + NX < NX * NY && S.burn[k + NX] > 0) ? 0.5 : 0) + ((k + 2 * NX < NX * NY && S.burn[k + 2 * NX] > 0) ? 0.5 : 0);
        const fl = 0.85 + 0.15 * Math.sin(T8 + (k * 2.399));
        f[p] = 255; f[p + 1] = 80 + d * 120 * fl; f[p + 2] = 30 + d * 40; f[p + 3] = (0.3 + Math.min(1, bn) * 0.22 + d * 0.14) * 255 * fl;
      } else if (h > 0.03) { f[p] = 255; f[p + 1] = 110; f[p + 2] = 40; f[p + 3] = Math.min(0.45, h * 0.7) * 255; }
      else { f[p + 3] = 0; continue; }
      if (c < b0) b0 = c; if (c > b1) b1 = c; if (pr < br0) br0 = pr; if (pr > br1) br1 = pr;
    }
  }
  flush(ovA, a0, a1, ar0, ar1, NX, NY); flush(ovB, b0, b1, br0, br1, NX, NY);
}
function flush(o, c0, c1, r0, r1, NX, NY) {
  // upload the union of this and last frame's box (so cleared cells are cleared on the canvas too)
  const bb = c1 < 0 ? [0, 0, 0, 0] : [Math.max(0, c0 - 1), Math.max(0, r0 - 1), Math.min(NX, c1 + 2), Math.min(NY, r1 + 2)];
  const p = o.pbb, u0 = Math.min(bb[0], p[0]), u1 = Math.min(bb[1], p[1]), u2 = Math.max(bb[2], p[2]), u3 = Math.max(bb[3], p[3]);
  if (u2 > u0 && u3 > u1) o.x.putImageData(o.img, 0, 0, u0, u1, u2 - u0, u3 - u1);
  o.bb = bb; o.pbb = bb;
}
function drawGrid(g, S, o) {
  const [c0, r0, c1, r1] = o.bb; if (c1 <= c0 || r1 <= r0) return;
  // the image is flipped (row 0 at the bottom): draw the box un-flipped in a y-down frame
  g.save(); g.scale(1, -1);
  g.imageSmoothingEnabled = true;
  g.drawImage(o.c, c0, r0, c1 - c0, r1 - r0, S.x0 + c0 * CELL, -(S.NY - r0) * CELL, (c1 - c0) * CELL, (r1 - r0) * CELL);
  g.restore();
}

// ---------------- frame
const hash = k => { k = (k ^ 61) ^ (k >>> 16); k *= 9; k ^= k >>> 4; k *= 0x27d4eb2d; return (k ^ (k >>> 15)) >>> 0; };
export function drawFrame(g, S, lv, theme, o) {
  const { W, H, dpr, scale: s } = cam;
  const now = o.now;
  // sky (screen space, cached per size)
  const key = theme + W + 'x' + H + s.toFixed(2);
  if (key !== bgKey) {
    const bw = Math.ceil(W * dpr), bh = Math.ceil(H * dpr), tex = backgroundTex(theme, bw, bh, cam.oy * dpr, (lv.w + 3) * 977);
    if (bgEl) { bgEl.width = bw; bgEl.height = bh; bgEl.getContext('2d').drawImage(tex, 0, 0); }
    bgKey = key; blDirty = true;
  }
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.clearRect(0, 0, g.canvas.width, g.canvas.height);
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
  drawGrid(g, S, ovA);
  // flames
  const NX = S.NX, N = S.NX * S.NY, flames = [];
  for (let k = 0; k < N; k++) if (S.burn[k] > 0) { const x = S.x0 + (k % NX + 0.5) * CELL; if (x > L && x < R) flames.push(k); }
  // a few broad additive glows (budgeted: their cost is fill area, not count)
  if (flames.length) {
    const gstep = Math.max(2, Math.ceil(flames.length / 14)), gk = Math.sqrt(gstep / 2);
    g.save(); g.globalCompositeOperation = 'lighter'; g.globalAlpha = 0.55;
    const glw = glowSprite(64);
    for (let i = gstep >> 1; i < flames.length; i += gstep) { const k = flames[i], b = S.burn[k], x = S.x0 + (k % NX + 0.5) * CELL, y = ((k / NX | 0) + 0.3) * CELL, r = (1.1 + b * 1.2) * gk; g.drawImage(glw, x - r, y - r * 0.8, r * 2, r * 2); }
    g.restore();
  }
  drawGrid(g, S, ovB);
  // flame tongues rise from the top edge of each burning patch (budgeted)
  const tops = [];
  for (let i = 0; i < flames.length; i++) { const k = flames[i], up = k + NX; if (!(up < N && S.burn[up] > 0)) tops.push(k); }
  const tstep = tops.length > 70 ? tops.length / 70 : 1;
  for (let j = 0; j < tops.length; j += tstep) {
    const k = tops[j | 0], b = S.burn[k], hs = hash(k), ph = (hs % 100) / 16;
    const x = S.x0 + (k % NX + 0.5) * CELL + Math.sin(now * 5 + ph) * 0.06, y = (k / NX | 0) * CELL + CELL * 0.35;
    const fl = 0.78 + 0.22 * Math.sin(now * (9 + (hs % 7)) + ph) + 0.1 * Math.sin(now * 21 + ph * 2);
    const w = (0.55 + b * 0.6 + (hs % 5) * 0.06) * Math.sqrt(tstep), h = w * (1.45 + (hs % 4) * 0.22) * fl;
    const spr = flameSprite((hs >>> 3) % 6, 48);
    g.save(); g.translate(x, y); g.rotate(Math.sin(now * 3 + ph) * 0.1 - (S.lv.wind || 0) * 0.04); g.scale((hs & 1) ? 1 : -1, -1); g.drawImage(spr, -w / 2, -h, w, h); g.restore();
  }
  // smoke-logged windows: dark glass that throbs orange, so the player learns to cool them before they break
  for (const wd of S.windows) {
    const rk = S.winRisk(wd); if (rk <= 0) continue;
    const wx = wd.x - CELL / 2 + 0.05, wy = wd.r0 * CELL + 0.05, ww = CELL - 0.1, wh = 3 * CELL - 0.1, pu = 0.5 + 0.5 * Math.sin(now * 7 + wd.x);
    g.fillStyle = `rgba(40,30,36,${0.55 * rk})`; g.fillRect(wx, wy, ww, wh);
    g.fillStyle = `rgba(255,120,40,${(0.15 + 0.35 * pu) * rk})`; g.fillRect(wx, wy, ww, wh * (0.3 + 0.2 * pu));
    if (rk > 0.6) { g.save(); g.translate(wd.x, wy + wh + 0.45); g.scale(1, -1); g.font = '0.62px "Lilita One", sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineWidth = 0.14; g.strokeStyle = INK; g.strokeText('!', 0, 0); g.fillStyle = '#ffb02e'; g.fillText('!', 0, 0); g.restore(); }
  }
  // cats sit above the fire and smoke so the player can always see who is in trouble
  for (const c of S.cats) if (c.st !== 'saved' && c.st !== 'lost') drawCat(g, c.x, c.y + 0.02, c.coat, c.st === 'walk' ? 'walk' : c.st === 'wait' ? 'wait' : 'hide', c.face, now + c.coat, c.danger);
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
