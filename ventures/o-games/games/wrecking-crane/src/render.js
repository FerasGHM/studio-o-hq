// Draws one frame: cached background, crane, blocks, ball, particles, floating text.
import { INK, tileTex, roofTex, chunkTex, crackTex, ballTex, backgroundTex, setScale, PAINTS, THEMES, shade, propTex, drawWorker, drawKeepSign } from './art.js';
import { drawFx, shake, texts } from './fx.js';

export const cam = { scale: 40, ox: 0, oy: 0, W: 0, H: 0, dpr: 1 };
let bg = null, bgKey = '';

export function fitCamera(lv, W, H, dpr) {
  cam.W = W; cam.H = H; cam.dpr = dpr;
  const left = lv.minX - 2.6, right = lv.maxX + 0.8, top = lv.jibY + 2.6;
  const groundFrac = H > W * 1.2 ? 0.9 : 0.86;
  const u = Math.max(0.62, Math.min(1.25, Math.min(W / 900, H / 520)));
  const topPx = 62 * u; // keep the jib clear of the HUD
  let s = Math.min(W / (right - left), (H * groundFrac - topPx) / top);
  // portrait phones: fit the height (at least 13 m across) and follow the trolley sideways
  cam.follow = H > W * 1.2 && W / (right - left) < (H * groundFrac - topPx) / top * 0.8;
  if (cam.follow) s = Math.min((H * groundFrac - topPx) / top, W / 10);
  cam.scale = s; cam.left = left; cam.right = right;
  cam.ox = W / 2 - ((left + right) / 2) * s; // screen x = ox + x*s
  cam.tc = (lv.targetMinX + lv.targetMaxX) / 2;
  cam.tMin = lv.targetMinX; cam.tMax = lv.targetMaxX;
  // include the hanging ball at the start when the site and ball fit together
  if ((lv.targetMaxX + 1 - lv.startX + 1.3) * s <= W) cam.tMin = Math.min(cam.tMin, lv.startX - 0.3);
  if (cam.follow) cam.ox = Math.min(-left * s, Math.max(W - right * s, W / 2 - cam.tc * s));
  cam.oy = H * groundFrac + Math.max(0, (H * groundFrac - top * s) * 0.0);
  setScale(s * dpr);
  bgKey = '';
}
export function followCam(x, dt) {
  // lean towards the site so the building stays in view while the trolley swings past it
  const fx = x * 0.35 + cam.tc * 0.65;
  const s = cam.scale;
  let want = Math.min(-cam.left * s, Math.max(cam.W - cam.right * s, cam.W / 2 - fx * s));
  // keep the whole target site on screen whenever it fits
  const lo = -(cam.tMin - 1) * s, hi = cam.W - (cam.tMax + 1) * s;
  if (lo <= hi) want = Math.max(lo, Math.min(hi, want));
  cam.ox += (want - cam.ox) * Math.min(1, dt * 3);
}
export const toScreen = (x, y) => [cam.ox + x * cam.scale, cam.oy - y * cam.scale];
export const toWorld = (sx, sy) => [(sx - cam.ox) / cam.scale, (cam.oy - sy) / cam.scale];

// Static-layer cache: when the camera and shake are still and blocks are asleep, the background, crane mast,
// ground props, rubble and sleeping blocks are painted once into an opaque layer and blitted each frame.
let st = null, stG = null, stSig = '', stStable = 0, stValid = false;
function blockStatic(S, b) { return !b.removed && b.body.isSleeping() && !(b.protect && b.flash && S.t - b.flash < 0.25); }
function drawBlock(g, S, b, x, y, a, theme, now, s, dpr, marker) {
  const tex = b.kind === 'roof' ? roofTex(b) : b.kind === 'chunk' ? chunkTex(b) : b.kind === 'prop' ? propTex(Object.assign(b, { theme })) : tileTex(Object.assign(b, { theme }));
  g.save(); g.translate(x, y); g.rotate(a);
  const ow = tex.width / (s * dpr), oh = tex.height / (s * dpr);
  g.scale(1, -1);
  if (marker !== 'only') {
    g.drawImage(tex, -ow / 2, -oh / 2, ow, oh);
    if (b.kind === 'tile' || b.kind === 'roof') {
      if (b.mat !== 'g' && b.mat !== 'x') {
        const f = b.hp / b.maxHp;
        if (f < 0.75) g.drawImage(crackTex(b, f < 0.4 ? 2 : 1), -b.w / 2, b.kind === 'roof' ? -b.h / 2 + b.h * 0.4 : -b.h / 2, b.w, b.kind === 'roof' ? b.h * 0.6 : b.h);
      }
      if (b.kind === 'tile' && b.top && !b.protect && b.mat !== 'x') drawCrown(g, b, theme, now);
      if (b.protect && b.flash && S.t - b.flash < 0.25) { g.globalAlpha = 0.45; g.fillStyle = '#ff5a4a'; g.fillRect(-b.w / 2, -b.h / 2, b.w, b.h); g.globalAlpha = 1; }
    }
  }
  if (marker && b.target && !b.down && (b.kind === 'tile' || b.kind === 'roof')) {
    const k = 0.5 + 0.5 * Math.sin(now * 6);
    g.strokeStyle = `rgba(232,71,58,${0.75 + 0.25 * k})`; g.lineWidth = 0.16; g.setLineDash([0.35, 0.22]);
    g.strokeRect(-b.w / 2 + 0.12, -b.h / 2 + 0.12, b.w - 0.24, b.h - 0.24); g.setLineDash([]);
    g.fillStyle = '#e8473a'; g.strokeStyle = INK; g.lineWidth = 0.06;
    g.beginPath(); g.arc(0, 0, 0.42 + k * 0.06, 0, 7); g.fill(); g.stroke();
    g.strokeStyle = '#ffffff'; g.lineWidth = 0.1; g.beginPath(); g.moveTo(-0.18, -0.18); g.lineTo(0.18, 0.18); g.moveTo(0.18, -0.18); g.lineTo(-0.18, 0.18); g.stroke();
  }
  g.restore();
}
function drawDecals(g, S, s, dpr) {
  for (const d of S.decals) {
    const tex = chunkTex(d);
    g.save(); g.translate(d.x, d.y); g.rotate(d.a); g.scale(1, -1);
    const ow = tex.width / (s * dpr), oh = tex.height / (s * dpr);
    g.drawImage(tex, -ow / 2, -oh / 2, ow, oh); g.restore();
  }
}
export function invalidateStatic() { stValid = false; stSig = ''; stStable = 0; }

export function drawFrame(g, S, lv, theme, opts) {
  const { dpr } = cam, s = cam.scale;
  const Wp = cam.W * dpr, Hp = cam.H * dpr;
  const key = `${theme}${Wp}x${Hp}${lv.name}`;
  if (key !== bgKey) { bg = backgroundTex(theme, Wp, Hp, cam.oy * dpr, lv.name.length * 31 + lv.buildings.length); bgKey = key; stValid = false; }
  const paint = PAINTS[opts.paint || 0];
  const al = opts.alpha == null ? 1 : opts.alpha, now = opts.time || 0;
  const lerp = (a, b) => a + (b - a) * al;
  const lerpA = (a, b) => { let d = b - a; if (d > Math.PI) d -= Math.PI * 2; if (d < -Math.PI) d += Math.PI * 2; return a + d * al; };
  const still = Math.abs(shake.x) < 1e-3 && Math.abs(shake.y) < 1e-3 && Math.abs(shake.zoom) < 1e-4;
  // signature of what the static layer would hold
  let sig = '';
  if (S && still) {
    let n = 0, h = 0;
    for (const b of S.blocks) if (blockStatic(S, b)) { n++; h = (h * 31 + b.id * 7 + Math.round(b.hp)) % 1000000007; }
    const d0 = S.decals[0];
    sig = `${key}|${cam.ox.toFixed(1)}|${s}|${opts.paint || 0}|${n}|${h}|${S.decals.length}|${d0 ? d0.x.toFixed(2) : ''}`;
  }
  if (sig && sig === stSig) stStable++; else { stStable = 0; stSig = sig; stValid = false; }
  const worldT = (gg, sh) => { const z = sh ? 1 + shake.zoom : 1, sx = sh ? shake.x : 0, sy = sh ? shake.y : 0;
    gg.setTransform(dpr * s * z, 0, 0, -dpr * s * z, dpr * (cam.ox + sx * s + (1 - z) * cam.W / 2), dpr * (cam.oy + sy * s + (1 - z) * cam.oy)); };
  // build the layer once the scene has held still for a few frames
  if (sig && !stValid && stStable >= 6) {
    if (!st || st.width !== Wp || st.height !== Hp) { st = document.createElement('canvas'); st.width = Wp; st.height = Hp; stG = st.getContext('2d'); }
    stG.setTransform(1, 0, 0, 1, 0, 0); stG.drawImage(bg, 0, 0);
    worldT(stG, false);
    drawMast(stG, lv, paint, lv.skin, now);
    drawProps(stG, lv, theme);
    drawDecals(stG, S, s, dpr);
    for (const b of S.blocks) if (blockStatic(S, b)) { const p = b.body.translation(); drawBlock(stG, S, b, p.x, p.y, b.body.rotation(), theme, now, s, dpr, false); }
    stValid = true;
  }
  const cached = sig && stValid;
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.drawImage(cached ? st : bg, 0, 0);
  worldT(g, true);
  if (!cached) {
    drawMast(g, lv, paint, lv.skin, now);
    // ground props: construction fence at far left, cones
    drawProps(g, lv, theme);
  }
  // ball shadow
  if (S) {
    const bp = S.ball.body.translation(), h = Math.max(0, bp.y - S.ball.r);
    g.fillStyle = `rgba(30,20,50,${0.28 * Math.max(0, 1 - h / 14)})`;
    g.beginPath(); g.ellipse(bp.x, 0.02, S.ball.r * (1 + h * 0.05), 0.14, 0, 0, 7); g.fill();
  }
  // settled rubble
  if (S && !cached) drawDecals(g, S, s, dpr);
  // crew
  if (S && lv.crew !== false) {
    const bp = S.ball.body.translation();
    for (let i = 0; i < 3; i++) {
      const wx = lv.minX + 0.9 + i * 0.95;
      const near = Math.abs(bp.x - wx) < 2.6 && bp.y < 4.5;
      drawWorker(g, wx, i, now, near ? 2 : opts.cheer > now ? 1 : 0);
    }
  }
  // blocks (only the moving ones when the static layer is in use; target markers always pulse)
  if (S) for (const b of S.blocks) {
    if (b.removed) continue;
    const p = b.body.translation(), a0 = b.body.rotation();
    const x = lerp(b.px, p.x), y = lerp(b.py, p.y), a = lerpA(b.pa, a0);
    const inLayer = cached && blockStatic(S, b);
    drawBlock(g, S, b, x, y, a, theme, now, s, dpr, inLayer ? 'only' : true);
  }
  // keep signs over neighbours' buildings
  if (lv.keepSigns && S) for (const k of lv.keepSigns) if (!S.blocks.some(b => b.protect && b.b === k.bi && b.down)) drawKeepSign(g, k.x, k.y, now + k.x);
  drawFx(g, 'back');
  // cable, hook and ball
  if (S) drawCrane(g, S, lv, paint, opts);
  drawFx(g, 'front');
  drawJib(g, lv, paint, lv.skin, opts.time || 0, S ? S.trolley.px + (S.trolley.x - S.trolley.px) * (opts.alpha == null ? 1 : opts.alpha) : lv.startX);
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

function truss(g, x0, y0, x1, y1, w, col, dark, horizontal, xbrace) {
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
    for (let i = 0; i < n; i++) { line(P(i * seg, 0), P((i + 1) * seg, w)); line(P(i * seg, w), P(i * seg, 0)); if (xbrace) line(P(i * seg, w), P((i + 1) * seg, 0)); }
    line(P(L, 0), P(L, w));
    g.stroke();
  }
}
// each district has its own crane rig: crawler tracks, stone ballast, dock rails, a city pad with aviation lights
function craneBase(g, x, skin) {
  g.strokeStyle = INK; g.lineWidth = 0.08;
  if (skin === 'maple') {
    g.fillStyle = '#3a3f4b'; g.beginPath(); g.roundRect ? g.roundRect(x - 1.3, 0, 3.9, 0.75, 0.37) : g.rect(x - 1.3, 0, 3.9, 0.75); g.fill(); g.stroke();
    g.fillStyle = '#9097a3'; for (let i = 0; i < 5; i++) { g.beginPath(); g.arc(x - 0.95 + i * 0.8, 0.37, 0.22, 0, 7); g.fill(); g.stroke(); }
    g.fillStyle = '#ffd23f'; g.fillRect(x - 0.6, 0.75, 2.5, 0.35); g.strokeRect(x - 0.6, 0.75, 2.5, 0.35);
    return 1.1;
  }
  if (skin === 'old') {
    for (let r = 0; r < 2; r++) for (let i = 0; i < 3 - r; i++) {
      const bx = x - 1.0 + i * 1.15 + r * 0.57, by = r * 0.55;
      g.fillStyle = r ? '#b9a48a' : '#a48d72'; g.fillRect(bx, by, 1.1, 0.55); g.strokeRect(bx, by, 1.1, 0.55);
    }
    return 1.1;
  }
  if (skin === 'harbor') {
    g.fillStyle = '#5b6270'; g.fillRect(x - 2.2, 0, 5.4, 0.18);
    g.fillStyle = '#e2572b'; g.fillRect(x - 0.9, 0.18, 3.1, 0.55); g.strokeRect(x - 0.9, 0.18, 3.1, 0.55);
    g.fillStyle = '#3a3f4b'; for (const wx of [-0.5, 0.25, 1.05, 1.8]) { g.beginPath(); g.arc(x + wx, 0.24, 0.2, 0, 7); g.fill(); }
    g.fillStyle = '#ffd23f'; for (let i = 0; i < 4; i++) g.fillRect(x - 0.8 + i * 0.8, 0.55, 0.4, 0.12);
    return 0.75;
  }
  g.fillStyle = '#b8bcc6'; g.fillRect(x - 1.1, 0, 3.5, 0.7); g.strokeRect(x - 1.1, 0, 3.5, 0.7);
  g.fillStyle = '#ffd23f'; for (let i = 0; i < 4; i++) { g.beginPath(); g.moveTo(x - 1.0 + i * 0.85, 0.05); g.lineTo(x - 0.65 + i * 0.85, 0.05); g.lineTo(x - 0.35 + i * 0.85, 0.65); g.lineTo(x - 0.7 + i * 0.85, 0.65); g.fill(); }
  return 0.7;
}
function aviationLight(g, x, y, t, phase) {
  const on = Math.sin(t * 3 + phase) > 0.2;
  g.fillStyle = on ? '#ff4d4d' : '#7a2a2a'; g.strokeStyle = INK; g.lineWidth = 0.05;
  g.beginPath(); g.arc(x, y, 0.16, 0, 7); g.fill(); g.stroke();
  if (on) { g.fillStyle = 'rgba(255,80,80,0.25)'; g.beginPath(); g.arc(x, y, 0.5, 0, 7); g.fill(); }
}
// rooftop silhouettes per district, drawn on each building's top tiles so they fall with them
const CROWN = { old: ['#e9d9bd', '#b0412e'], harbor: ['#9aa6ad', '#e2572b'], down: ['#c9ced8', '#ffd97a'] };
function drawCrown(g, b, theme, now) {
  const C = CROWN[b.skin]; if (!C) return;
  const hw = b.w / 2, top = -b.h / 2, mid = Math.floor(b.cols / 2) === b.col, end = b.col === b.cols - 1, first = b.col === 0;
  g.strokeStyle = INK; g.lineWidth = 0.07;
  const box = (x, y, w, h, col) => { g.fillStyle = col; g.fillRect(x, y, w, h); g.strokeRect(x, y, w, h); };
  if (b.skin === 'old') {
    // shop-front cornice with dentils, and a tall arched false front over the middle bay
    box(-hw - 0.12, top - 0.32, b.w + 0.24, 0.32, C[0]);
    g.fillStyle = INK; for (let i = 0; i < 5; i++) g.fillRect(-hw + 0.12 + i * 0.4, top - 0.1, 0.18, 0.1);
    if (mid && b.mat !== 'g') {
      g.fillStyle = C[0]; g.beginPath(); g.moveTo(-hw + 0.1, top - 0.32); g.lineTo(-hw + 0.1, top - 0.9); g.lineTo(-0.55, top - 0.9);
      g.arc(0, top - 0.9, 0.55, Math.PI, 0); g.lineTo(hw - 0.1, top - 0.9); g.lineTo(hw - 0.1, top - 0.32); g.closePath(); g.fill(); g.stroke();
      g.fillStyle = C[1]; g.beginPath(); g.arc(0, top - 0.95, 0.24, 0, 7); g.fill(); g.stroke();
      g.fillStyle = '#fff7e6'; g.beginPath(); g.arc(0, top - 0.95, 0.1, 0, 7); g.fill();
    } else if (first || end) { box((first ? -hw + 0.25 : hw - 0.75), top - 0.85, 0.5, 0.53, '#9b5b46'); box((first ? -hw + 0.2 : hw - 0.8), top - 0.95, 0.6, 0.12, '#6e3e30'); }
  } else if (b.skin === 'harbor') {
    if (b.mat === 'g') {
      // rooftop plant room and radio mast on the dock offices
      box(-hw, top - 0.22, b.w, 0.22, C[0]);
      if (first) { box(-hw + 0.2, top - 1.1, 1.2, 0.88, '#7d8790'); g.fillStyle = INK; for (let i = 0; i < 3; i++) g.fillRect(-hw + 0.32, top - 0.98 + i * 0.25, 0.95, 0.07); }
      if (end) { g.strokeStyle = INK; g.lineWidth = 0.12; g.beginPath(); g.moveTo(hw - 0.4, top - 0.22); g.lineTo(hw - 0.4, top - 2.0); g.stroke(); g.fillStyle = C[1]; g.beginPath(); g.arc(hw - 0.4, top - 2.05, 0.14, 0, 7); g.fill(); g.stroke(); }
    } else if (b.mat === 'w' || b.mat === 'c') {
      // warehouse sawtooth roof with north lights
      g.fillStyle = C[0]; g.beginPath(); g.moveTo(-hw, top); g.lineTo(-hw, top - 1.1); g.lineTo(hw, top); g.closePath(); g.fill(); g.stroke();
      g.fillStyle = '#8fd2f5'; g.fillRect(-hw + 0.06, top - 0.98, 0.26, 0.85); g.strokeRect(-hw + 0.06, top - 0.98, 0.26, 0.85);
    }
  } else if (b.skin === 'down') {
    const tall = (b.floors || 0) >= 5;
    if (b.mat === 'g' && end) {
      // slanted glass crown
      g.fillStyle = '#6fa8d8'; g.beginPath(); g.moveTo(-hw, top); g.lineTo(hw, top); g.lineTo(hw, top - 1.4); g.closePath(); g.fill(); g.stroke();
    } else box(-hw, top - 0.34, b.w, 0.34, C[0]);
    if (mid && tall) {
      // art-deco setback with lit bands and a spire
      box(-0.85, top - 1.4, 1.7, 1.06, C[0]); box(-0.5, top - 2.3, 1.0, 0.9, C[0]);
      g.fillStyle = theme === 'night' ? C[1] : '#e4e6ea'; g.fillRect(-0.75, top - 1.05, 1.5, 0.18); g.fillRect(-0.4, top - 2.0, 0.8, 0.16);
      g.strokeStyle = INK; g.lineWidth = 0.12; g.beginPath(); g.moveTo(0, top - 2.3); g.lineTo(0, top - 3.6); g.stroke();
      g.fillStyle = Math.sin(now * 3 + b.b) > 0.2 ? '#ff4d4d' : '#7a2a2a'; g.beginPath(); g.arc(0, top - 3.65, 0.14, 0, 7); g.fill();
    }
  }
}
function drawMast(g, lv, paint, skin, t) {
  const x = lv.minX - 1.6, top = lv.jibY;
  const by = craneBase(g, x, skin);
  if (skin === 'harbor') {
    // dock portal: splayed legs carry the mast over the quay
    const ly = Math.min(4.2, top * 0.35);
    g.lineCap = 'round';
    for (const pass of [0, 1]) {
      g.strokeStyle = pass ? paint.a : INK; g.lineWidth = pass ? 0.2 : 0.36;
      g.beginPath(); g.moveTo(x - 0.8, by); g.lineTo(x, ly); g.moveTo(x + 2.1, by); g.lineTo(x + 1.3, ly);
      g.moveTo(x - 0.4, by + ly * 0.45); g.lineTo(x + 1.7, by + ly * 0.45); g.stroke();
    }
    truss(g, x, ly, x, top - 0.2, 1.3, paint.a, paint.b, false, true);
  } else truss(g, x, by, x, top - 0.2, 1.3, paint.a, paint.b, false, skin === 'old');
  // cab
  g.fillStyle = paint.a; g.strokeStyle = INK; g.lineWidth = 0.09;
  g.beginPath(); g.roundRect ? g.roundRect(x - 0.35, top - 1.9, 2.0, 1.5, 0.15) : g.rect(x - 0.35, top - 1.9, 2.0, 1.5); g.fill(); g.stroke();
  if (skin === 'old') {
    g.fillStyle = '#8a5a3b'; g.fillRect(x - 0.35, top - 1.9, 2.0, 1.5); g.strokeRect(x - 0.35, top - 1.9, 2.0, 1.5);
    g.fillStyle = '#b0412e'; g.beginPath(); g.moveTo(x - 0.55, top - 0.4); g.lineTo(x + 0.65, top + 0.35); g.lineTo(x + 1.85, top - 0.4); g.closePath(); g.fill(); g.stroke();
  }
  if (skin === 'down') { g.fillStyle = '#2b3350'; g.fillRect(x - 0.35, top - 1.9, 2.0, 1.5); g.strokeRect(x - 0.35, top - 1.9, 2.0, 1.5); }
  g.fillStyle = skin === 'down' ? '#ffd97a' : '#8fd2f5'; g.fillRect(x + 0.6, top - 1.65, 0.85, 0.85); g.strokeRect(x + 0.6, top - 1.65, 0.85, 0.85);
  g.fillStyle = 'rgba(255,255,255,0.5)'; g.fillRect(x + 0.7, top - 1.1, 0.15, 0.25);
}
// the jib's lattice is static, so it is painted once per level into a sprite
let jibSpr = null, jibKey = '';
function drawJib(g, lv, paint, skin, t, tx) {
  const x0 = lv.minX - 3.2, x1 = lv.maxX + 0.6, y = lv.jibY;
  const ax = lv.minX - 1.6 + 0.65;
  const k = cam.scale * cam.dpr, L = x0 - 0.6, T = y + 4, Wm = x1 - x0 + 1.2, Hm = 5.2;
  const key = `${lv.name}${skin}${paint.a}${k}`;
  if (key !== jibKey) {
    jibSpr = document.createElement('canvas'); jibSpr.width = Math.ceil(Wm * k); jibSpr.height = Math.ceil(Hm * k);
    const jg = jibSpr.getContext('2d'); jg.setTransform(k, 0, 0, -k, -L * k, T * k);
    jibStatic(jg, lv, paint, skin, x0, x1, y, ax); jibKey = key;
  }
  g.save(); g.translate(L, T); g.scale(1, -1); g.drawImage(jibSpr, 0, 0, Wm, Hm); g.restore();
  if (skin === 'down') { aviationLight(g, ax, y + 1.75, t, 0); aviationLight(g, x1 - 0.2, y + 0.55, t, 1.7); }
  // trolley
  g.fillStyle = shade(paint.a, -20); g.strokeStyle = INK; g.lineWidth = 0.08;
  g.fillRect(tx - 0.55, y - 0.35, 1.1, 0.45); g.strokeRect(tx - 0.55, y - 0.35, 1.1, 0.45);
  g.fillStyle = '#3a3f4b'; for (const dx of [-0.32, 0.32]) { g.beginPath(); g.arc(tx + dx, y + 0.12, 0.14, 0, 7); g.fill(); }
}
function jibStatic(g, lv, paint, skin, x0, x1, y, ax) {
  if (skin === 'down') {
    // flat-top hammerhead: a deeper double-chord jib and no tower peak
    truss(g, x0, y + 0.05, x1, y + 0.05, 0.9, paint.a, paint.b, true);
    truss(g, x0 + 0.6, y + 0.95, x1 - 1.2, y + 0.95, 0.6, paint.a, paint.b, true, true);
  } else truss(g, x0, y + 0.05, x1, y + 0.05, 0.9, paint.a, paint.b, true, skin === 'old');
  // apex and tie lines
  if (skin !== 'down') {
  g.strokeStyle = INK; g.lineWidth = 0.18; g.beginPath(); g.moveTo(ax - 0.6, y + 0.95); g.lineTo(ax, y + 2.4); g.lineTo(ax + 0.6, y + 0.95); g.stroke();
  g.strokeStyle = paint.a; g.lineWidth = 0.08; g.stroke();
  g.strokeStyle = INK; g.lineWidth = 0.05; g.beginPath(); g.moveTo(ax, y + 2.4); g.lineTo(x1 - 1, y + 0.95); g.moveTo(ax, y + 2.4); g.lineTo(x0 + 0.3, y + 0.95); g.stroke();
  }
  // counterweight
  g.fillStyle = '#9097a3'; g.fillRect(x0 + 0.1, y - 0.9, 1.4, 1.0); g.lineWidth = 0.08; g.strokeRect(x0 + 0.1, y - 0.9, 1.4, 1.0);
  g.fillStyle = '#ffd23f'; for (let i = 0; i < 3; i++) { g.beginPath(); g.moveTo(x0 + 0.2 + i * 0.45, y - 0.85); g.lineTo(x0 + 0.42 + i * 0.45, y - 0.85); g.lineTo(x0 + 0.62 + i * 0.45, y - 0.2); g.lineTo(x0 + 0.4 + i * 0.45, y - 0.2); g.fill(); }
  if (skin === 'harbor') { g.fillStyle = '#e2572b'; g.strokeStyle = INK; g.lineWidth = 0.06; g.beginPath(); g.moveTo(ax, y + 2.4); g.lineTo(ax, y + 3.4); g.stroke(); g.beginPath(); g.moveTo(ax, y + 3.4); g.lineTo(ax + 0.9, y + 3.15); g.lineTo(ax, y + 2.9); g.fill(); g.stroke(); }
}
function drawCrane(g, S, lv, paint, opts) {
  const tx = S.trolley.px + (S.trolley.x - S.trolley.px) * (opts.alpha == null ? 1 : opts.alpha), ty = lv.jibY - 0.3;
  const bq = S.ball.body.translation(), al = opts.alpha == null ? 1 : opts.alpha;
  const bp = { x: S.ball.px + (bq.x - S.ball.px) * al, y: S.ball.py + (bq.y - S.ball.py) * al }, r = S.ball.r;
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
  const x = lv.minX + 1.8;
  g.strokeStyle = INK; g.lineWidth = 0.07;
  for (const cx of [x + 1.3, lv.maxX - 1.5]) {
    g.fillStyle = '#ff7a2f'; g.beginPath(); g.moveTo(cx - 0.3, 0); g.lineTo(cx, 0.75); g.lineTo(cx + 0.3, 0); g.closePath(); g.fill(); g.stroke();
    g.fillStyle = '#ffffff'; g.fillRect(cx - 0.17, 0.28, 0.34, 0.12);
  }
  g.fillStyle = '#ffffff'; g.fillRect(x + 2, 0.5, 2.2, 0.38); g.strokeRect(x + 2, 0.5, 2.2, 0.38);
  g.save(); g.beginPath(); g.rect(x + 2, 0.5, 2.2, 0.38); g.clip(); g.fillStyle = '#e8473a';
  for (let i = 0; i < 6; i++) { g.beginPath(); g.moveTo(x + 2 + i * 0.45, 0.5); g.lineTo(x + 2.22 + i * 0.45, 0.5); g.lineTo(x + 2.42 + i * 0.45, 0.88); g.lineTo(x + 2.2 + i * 0.45, 0.88); g.fill(); }
  g.restore();
  g.fillStyle = '#7d8290'; g.fillRect(x + 2.2, 0, 0.12, 0.5); g.fillRect(x + 3.9, 0, 0.12, 0.5);
}
