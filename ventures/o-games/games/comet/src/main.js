import { createState, step, tap, canTap, posAt, ringActive, sweeperPos, bounds, DT } from './sim.js';
import { RANGE } from './sim.js';
import { LEVELS, WORLDS } from './levels.js';
import { createEndless, extendEndless } from './endless.js';
import * as R from './render.js';
import { initAudio, resumeAudio, sfx, setPrefs, setSdkMuted, setAdPause, playMusic } from './audio.js';
import * as PF from './platform.js';

const cv = document.getElementById('game'), g = cv.getContext('2d');
const ui = document.getElementById('ui');
let W = 0, H = 0, DPR = 1, ROT = false, VW = 0, VH = 0; // ROT: portrait plays the level turned 90 degrees (view only)
function resize() {
  DPR = Math.min(2, window.devicePixelRatio || 1);
  W = window.innerWidth; H = window.innerHeight;
  ROT = W < H * 0.8; VW = ROT ? H : W; VH = ROT ? W : H; R.VIEW.rot = ROT ? Math.PI / 2 : 0;
  cv.width = Math.round(W * DPR); cv.height = Math.round(H * DPR);
  cv.style.width = W + 'px'; cv.style.height = H + 'px';
  document.documentElement.style.setProperty('--u', Math.max(0.72, Math.min(1.25, Math.min(W / 900, H / 520))).toFixed(3));
}
window.addEventListener('resize', resize); resize();

// ---------------- save ----------------
const DEFAULT = { v: 1, levels: {}, skin: 'spark', endlessBest: 0, sfx: true, music: true, seenTut: false, lastLevel: 0 };
let save = { ...DEFAULT };
function persist() { PF.saveData(save); }
const levelRec = i => save.levels[i] || (save.levels[i] = { done: false, stars: [false, false, false], best: 0, tries: 0 });
const totalStars = () => Object.values(save.levels).reduce((n, l) => n + l.stars.filter(Boolean).length, 0);
const unlocked = i => i === 0 || !!(save.levels[i - 1] && save.levels[i - 1].done);
const worldOf = i => WORLDS.findIndex(w => i >= w.from && i < w.to);
const ENDLESS_AT = 4; // unlocked once level 1-5 is cleared
const endlessUnlocked = () => !!(save.levels[ENDLESS_AT] && save.levels[ENDLESS_AT].done);
const skinObj = () => R.SKINS.find(s => s.id === save.skin) || R.SKINS[0];

// ---------------- game state ----------------
let mode = 'play';          // play | endless
let scene = 'game';         // game | paused | clear | over | map | skins
let li = 0, lv, st, endless = null;
let world = 0;
let time = 0, realTime = 0;
let parts = [], trail = [], pops = [], shake = 0, squash = 0, slow = 1, flash = 0;
let deadT = 0, clearT = 0, fadeIn = 0, doomed = false, kipPx = 0; // doomed: this flight can no longer catch anything (miss); fast-forward it
let cam = { x: 0, y: 0, z: 1, init: false };
window.addEventListener('resize', () => { cam.init = false; });
let clearsSinceAd = 0, lastAd = 0, lastOffer = -1e9;
let tutorial = false;
let revived = false;
let onStep = null; // test/recording hook

function startLevel(i, { instant = false } = {}) {
  mode = 'play'; endless = null;
  li = Math.max(0, Math.min(LEVELS.length - 1, i));
  lv = LEVELS[li]; st = createState(lv);
  world = worldOf(li);
  save.lastLevel = li; persist();
  resetFx();
  tutorial = li === 0 && !save.levels[0]?.done;
  hint = hintFor(li);
  if (hint && !levelRec(li).done) setTimeout(() => toast(hint, 4200), 250);
  if (!instant) cam.init = false;
  setScene('game');
  playMusic(world);
}
function startEndless() {
  mode = 'endless'; revived = false; tutorial = false; hint = null; endless = createEndless(); lv = endless.lv; st = endless.st; world = 2;
  resetFx(); cam.init = false; setScene('game'); playMusic(2);
}
function resetFx() { doomed = false; parts = []; trail = []; pops = []; deadT = 0; clearT = 0; slow = 1; fadeIn = 0.25; time = 0; }
function retry() {
  if (advancing) return;
  if (mode === 'endless') { startEndless(); return; }
  st = createState(lv); resetFx(); fadeIn = 0.2;
  setScene('game');
}

// ---------------- input ----------------
function press() {
  initAudio(); resumeAudio();
  if (scene === 'clear') { if (clearT > 0.35) nextLevel(); return; }
  if (scene !== 'game') return;
  if (st.dead || st.done) return;
  if (tap(lv, st)) { tutFreeze = false; tutGood = 0; PF.gameplayStart(); }
}
cv.addEventListener('pointerdown', e => { e.preventDefault(); press(); });
// iOS Safari unlocks audio only inside certain gestures (touchend/click), so resume on all of them.
for (const ev of ['pointerdown', 'touchend', 'click', 'keydown']) document.addEventListener(ev, () => { initAudio(); resumeAudio(); }, { capture: true, passive: true });
window.addEventListener('keydown', e => {
  if (e.repeat || advancing) return;
  if (e.code === 'Space' || e.code === 'ArrowUp' || e.code === 'KeyW' || e.code === 'Enter') {
    e.preventDefault();
    if (scene === 'game' || scene === 'clear') press();
    else if (scene === 'over' && e.code !== 'ArrowUp') retry();
  } else if (e.code === 'KeyP') {
    if (scene === 'game') pause(); else if (scene === 'paused') resume();
  } else if (e.code === 'KeyR' && scene === 'game' && mode === 'play') retry();
});
document.addEventListener('visibilitychange', () => { if (document.hidden && scene === 'game' && !st.dead && !st.done) pause(); });
window.addEventListener('blur', () => { if (scene === 'game' && st && !st.dead && !st.done) pause(); });
['contextmenu', 'selectstart', 'gesturestart'].forEach(ev => document.addEventListener(ev, e => e.preventDefault()));

// ---------------- events from the sim ----------------
function handleEvents() {
  const sk = skinObj();
  for (const ev of st.ev) {
    if (ev.e === 'launch') { doomed = mode === 'play' && missPredicted(); sfx.launch(); burst(ev.x, ev.y, sk.tail[0] === 'rainbow' ? '#ffffff' : sk.tail[0], 8, 90); }
    else if (ev.e === 'catch') {
      sfx.catch(ev.combo); squash = 1; shake = Math.max(shake, 2.5);
      burst(ev.x, ev.y, '#ffffff', 10, 120);
      if (mode === 'endless') { const sc = endlessScore(); if (sc > 0) pops.push({ x: ev.x, y: ev.y - 24, s: '' + sc, t: 0.8, c: '#fff' }); }
    }
    else if (ev.e === 'star') { sfx.star(ev.n); burst(ev.x, ev.y, R.STAR, 22, 200); pops.push({ x: ev.x, y: ev.y - 20, s: '★', t: 0.7, c: R.STAR }); }
    else if (ev.e === 'warp') { sfx.warp(); burst(ev.fx, ev.fy, '#c78cff', 16, 160); burst(ev.x, ev.y, '#8ff0ff', 16, 160); trail = []; }
    else if (ev.e === 'die') { onDie(ev); }
    else if (ev.e === 'clear') { onClear(); }
  }
  st.ev.length = 0;
}
function onDie(ev) {
  sfx.die(); shake = 12; flash = 0.25; deadT = 0.001;
  const sk = skinObj();
  burst(ev.x, ev.y, sk.tail[0] === 'rainbow' ? '#ffffff' : sk.tail[0], 30, 260); burst(ev.x, ev.y, '#ffffff', 14, 180);
  if (mode === 'play') {
    const rec = levelRec(li); rec.tries++; rec.best = Math.max(rec.best, Math.round(st.far * 100)); persist();
  } else {
    const sc = endlessScore();
    const isBest = sc > save.endlessBest;
    if (isBest) { save.endlessBest = sc; persist(); }
    PF.gameplayStop();
    setTimeout(() => setScene('over', { score: sc, best: save.endlessBest, isBest }), 650);
  }
}
function endlessScore() { return endless ? Math.max(0, endless.st.k) : 0; }
function onClear() {
  sfx.clear(); slow = 0.25; shake = 6;
  const [gx, gy] = posAt(lv.planets[st.goal], st.t);
  burst(gx, gy, '#a8ffcb', 50, 320); burst(gx, gy, R.STAR, 20, 220);
  const rec = levelRec(li);
  const before = totalStars();
  const firstClear = !rec.done;
  rec.done = true; rec.best = 100; rec.tries++;
  st.stars.forEach((s, i) => { if (s) rec.stars[i] = true; });
  persist();
  const after = totalStars();
  const newSkin = R.SKINS.find(s => s.need > before && s.need <= after);
  const worldDone = firstClear && li === WORLDS[world].to - 1;
  if (worldDone) PF.happytime();
  clearsSinceAd++;
  PF.gameplayStop();
  setTimeout(() => setScene('clear', { stars: st.stars.slice(), newSkin, worldDone }), 420);
}
// advancing: a break (and its midgame ad) is in progress. Every way off the card (Next, overlay tap, Space,
// Again, card icons) is ignored until the ad finishes or errors, so a second input can't start play under the ad.
let advancing = false;
async function nextLevel() {
  if (advancing) return;
  advancing = true; sfx.click();
  const next = li + 1;
  try { await maybeAd(); } finally { advancing = false; }
  if (next >= LEVELS.length) { setScene('map'); return; }
  startLevel(next);
}
async function againEndless(withAd) {
  if (advancing) return;
  advancing = true; sfx.click();
  try { if (withAd) { clearsSinceAd += 2; await maybeAd(); } } finally { advancing = false; }
  startEndless();
}
async function maybeAd() {
  const now = performance.now() / 1000;
  // ask at every natural break; the SDK itself enforces its 3-minute cap
  if (!PF.adsAvailable() || clearsSinceAd < 1 || now - lastAd < 60) return;
  clearsSinceAd = 0; lastAd = now;
  await PF.midgameAd(() => setAdPause(true), () => setAdPause(false));
  setAdPause(false);
}

// ---------------- aim prediction ----------------
function predict() {
  const c = structuredClone(st); c.ev = [];
  tap(lv, c);
  const pts = []; let n = 0;
  while (c.mode === 'fly' && !c.dead && n < 400) { step(lv, c); if (++n % 9 === 0) pts.push([c.x, c.y]); }
  return pts;
}

// ---------------- hints for new mechanics ----------------
const MECH = [
  ['mines', lv => (lv.mines || []).length, 'Spiky mines: don\'t touch'],
  ['rev', lv => lv.planets.some(p => p.rev), 'Arrow rings flip your spin'],
  ['move', lv => lv.planets.some(p => p.path), 'Moving planets: lead your shot'],
  ['sweep', lv => (lv.sweepers || []).length, 'Mines patrol some orbits'],
  ['pulse', lv => lv.planets.some(p => p.pulse), 'Blinking rings catch only when lit'],
  ['hole', lv => (lv.holes || []).length, 'Black holes bend your path'],
  ['worm', lv => (lv.worms || []).length, 'Wormholes jump you across'],
];
const FIRST = {}; MECH.forEach(([k, has]) => { FIRST[k] = LEVELS.findIndex(has); });
let hint = null;
function hintFor(i) { const m = MECH.find(([k]) => FIRST[k] === i); return m ? m[2] : null; }

// ---------------- toast ----------------
let toastEl = null, toastTimer = 0;
function toast(text, ms = 2600) {
  if (!toastEl) { toastEl = document.createElement('div'); toastEl.className = 'toast'; document.body.append(toastEl); }
  toastEl.textContent = text; toastEl.classList.add('on');
  clearTimeout(toastTimer); toastTimer = setTimeout(() => toastEl.classList.remove('on'), ms);
}

// ---------------- fx ----------------
function burst(x, y, c, n, sp) {
  for (let i = 0; i < n; i++) { const a = Math.random() * Math.PI * 2, v = sp * (0.25 + Math.random() * 0.9); parts.push({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, l: 0.5 + Math.random() * 0.5, m: 1, c, s: 2 + Math.random() * 3 }); }
}

// ---------------- camera ----------------
function camTarget() {
  const zMin = Math.min(VW / 1150, VH / 680), zMax = Math.min(VW / 620, VH / 400);
  let b;
  if (mode === 'play') {
    const lb = bounds(lv);
    const zFit = Math.min(VW / (lb.x1 - lb.x0 + 120), VH / (lb.y1 - lb.y0 + 150));
    if (zFit >= zMin) return { x: (lb.x0 + lb.x1) / 2, y: (lb.y0 + lb.y1) / 2 + 10 / zFit, z: Math.min(zMax, zFit) };
  }
  const k = st.mode === 'orbit' ? st.k : Math.max(0, st.last);
  const [cx, cy] = posAt(lv.planets[k], st.t);
  b = { x0: cx - lv.planets[k].o, y0: cy - lv.planets[k].o, x1: cx + lv.planets[k].o, y1: cy + lv.planets[k].o };
  const inc = (x, y, r) => { b.x0 = Math.min(b.x0, x - r); b.y0 = Math.min(b.y0, y - r); b.x1 = Math.max(b.x1, x + r); b.y1 = Math.max(b.y1, y + r); };
  lv.planets.forEach((p, j) => {
    if (j === k) return;
    const [px, py] = posAt(p, st.t);
    const near = mode === 'endless' ? (j > k && j <= k + 2) : Math.hypot(px - cx, py - cy) < 640;
    if (near) inc(px, py, p.o);
  });
  inc(st.x, st.y, 60);
  const z = Math.max(zMin, Math.min(zMax, Math.min(VW / (b.x1 - b.x0 + 140), VH / (b.y1 - b.y0 + 160))));
  return { x: (b.x0 + b.x1) / 2, y: (b.y0 + b.y1) / 2, z };
}

// ---------------- loop ----------------
let acc = 0, last = performance.now();
function frame(now) {
  const dtReal = Math.min(0.05, (now - last) / 1000); last = now; realTime += dtReal;
  if (scene === 'game' || scene === 'clear' || scene === 'over') update(dtReal);
  draw(dtReal);
  requestAnimationFrame(frame);
}
function update(dtReal) {
  slow += (1 - slow) * Math.min(1, dtReal * 2.5);
  let dt = dtReal * slow;
  if (doomed && st.mode === 'fly' && st.ft > 0.4) dt *= 3; // a miss plays out fast: shorter fail-to-retry loop
  if (scene === 'game' && !st.dead && !st.done) {
    acc += dt;
    while (acc >= DT) { if (tutorialHold()) { acc = 0; break; } step(lv, st); if (onStep) onStep(st); acc -= DT; if (st.dead || st.done) { acc = 0; break; } }
    if (mode === 'endless' && !st.dead) extendEndless(endless);
    time = st.t;
    handleEvents();
  } else { time += dt; }
  if (st.dead && mode === 'play') { deadT += dtReal; if (deadT > 0.36) retry(); }
  if (scene === 'clear') clearT += dtReal;
  // trail
  if (!st.dead) { trail.push([st.x, st.y]); if (trail.length > 26) trail.shift(); }
  else if (trail.length) trail.shift();
  for (const p of parts) { p.x += p.vx * dtReal; p.y += p.vy * dtReal; p.vx *= 0.96; p.vy *= 0.96; p.l -= dtReal; }
  parts = parts.filter(p => p.l > 0);
  for (const p of pops) { p.t -= dtReal; p.y -= 30 * dtReal; }
  pops = pops.filter(p => p.t > 0);
  shake *= Math.pow(0.0015, dtReal); squash *= Math.pow(0.0005, dtReal); flash = Math.max(0, flash - dtReal); fadeIn = Math.max(0, fadeIn - dtReal);
  const tg = camTarget();
  if (!cam.init) { Object.assign(cam, tg); cam.init = true; }
  const k = 1 - Math.pow(0.02, dtReal);
  cam.x += (tg.x - cam.x) * k; cam.y += (tg.y - cam.y) * k; cam.z += (tg.z - cam.z) * k;
}

function draw() {
  g.setTransform(DPR, 0, 0, DPR, 0, 0);
  if (!lv) { g.fillStyle = '#0c1533'; g.fillRect(0, 0, W, H); return; }
  g.drawImage(R.background(world, W, H, DPR), 0, 0, W, H);
  R.drawStarfield(g, W, H, cam.x, cam.y, realTime);
  const sx = (Math.random() - 0.5) * shake, sy = (Math.random() - 0.5) * shake;
  g.save();
  g.translate(W / 2 + sx, H / 2 + sy); if (ROT) g.rotate(-Math.PI / 2); g.scale(cam.z, cam.z); g.translate(-cam.x, -cam.y);
  const t = st.t;
  // sweeper tracks
  for (const sw of lv.sweepers || []) { const [px, py] = posAt(lv.planets[sw.p], t); g.strokeStyle = 'rgba(255,63,108,0.16)'; g.lineWidth = 1.5; g.beginPath(); g.arc(px, py, sw.rad, 0, 7); g.stroke(); }
  // moving-path rails
  for (const p of lv.planets) if (p.path && !p.path.rad) { g.strokeStyle = 'rgba(255,255,255,0.08)'; g.lineWidth = 2; g.setLineDash([4, 8]); g.beginPath(); g.moveTo(p.x - (p.path.dx || 0), p.y - (p.path.dy || 0)); g.lineTo(p.x + (p.path.dx || 0), p.y + (p.path.dy || 0)); g.stroke(); g.setLineDash([]); }
  // worms link
  for (const w of lv.worms || []) { R.drawWorm(g, w.ax, w.ay, w.r, realTime, false); R.drawWorm(g, w.bx, w.by, w.r, realTime, true); }
  for (const h of lv.holes || []) R.drawHole(g, h, realTime);
  const cur = st.mode === 'orbit' ? st.k : -1;
  const vis = (x, y, r) => Math.abs(x - cam.x) < VW / cam.z / 2 + r + 40 && Math.abs(y - cam.y) < VH / cam.z / 2 + r + 40;
  lv.planets.forEach((p, i) => { const [x, y] = posAt(p, t); if (vis(x, y, p.o + 30)) R.drawRing(g, p, x, y, world, t, i === cur ? 'current' : 'idle'); });
  lv.planets.forEach((p, i) => { const [x, y] = posAt(p, t); if (vis(x, y, p.r * 2.2)) R.drawPlanet(g, p, i, x, y, world, realTime); });
  (lv.stars || []).forEach((s, i) => { if (!st.stars[i]) R.drawStarPickup(g, s[0], s[1], realTime, i); });
  for (const m of lv.mines || []) { const [x, y] = posAt(m, t); if (vis(x, y, m.r * 2)) R.drawMine(g, x, y, m.r, realTime, m.x * 0.01); }
  for (const sw of lv.sweepers || []) { const [x, y] = sweeperPos(lv, sw, t); R.drawMine(g, x, y, sw.r, realTime, 1); }
  // aim guide in world 1 and the tutorial
  const sk = skinObj();
  const showAim = mode === 'play' && canTap(st) && (world === 0 || (hint && !levelRec(li).done));
  if (showAim) R.drawPath(g, predict(), realTime, world === 0 ? 0.55 : 0.4);
  R.drawTail(g, trail, sk, realTime);
  if (!st.dead) {
    const vx = st.mode === 'fly' ? st.vx : -Math.sin(st.a) * st.dir, vy = st.mode === 'fly' ? st.vy : Math.cos(st.a) * st.dir;
    const blink = (realTime % 3.4) < 0.12;
    g.globalAlpha = 1 - fadeIn / 0.25;
    const ks = Math.max(1, 8 / (11 * cam.z)); // never draw Kip under 8 px radius on small screens
    kipPx = 11 * cam.z * ks;
    if (ks > 1) { g.save(); g.translate(st.x, st.y); g.scale(ks, ks); R.drawComet(g, 0, 0, vx, vy, sk, realTime, squash, blink); g.restore(); }
    else R.drawComet(g, st.x, st.y, vx, vy, sk, realTime, squash, blink);
    g.globalAlpha = 1;
  }
  for (const p of parts) { g.globalAlpha = Math.max(0, Math.min(1, p.l * 2)); g.fillStyle = p.c; g.beginPath(); g.arc(p.x, p.y, p.s, 0, 7); g.fill(); }
  g.globalAlpha = 1;
  g.textAlign = 'center'; g.font = '700 22px Fredoka, system-ui, sans-serif';
  for (const p of pops) { g.globalAlpha = Math.min(1, p.t * 2); g.fillStyle = p.c; upText(p.s, p.x, p.y); }
  g.globalAlpha = 1;
  if (st.dead && mode === 'play') {
    g.font = '700 30px Fredoka, system-ui, sans-serif'; g.fillStyle = '#ffffff'; g.globalAlpha = Math.min(1, deadT * 6);
    upText(Math.round(st.far * 100) + '%', st.x, st.y, -26); g.globalAlpha = 1;
  }
  g.restore();
  drawGoalMarker();
  if (flash > 0) { g.fillStyle = `rgba(255,80,110,${flash * 0.5})`; g.fillRect(0, 0, W, H); }
  if (tutorial && canTap(st) && scene === 'game') drawTutorial();
  updateHud();
}

// off-screen goal: an edge marker on the line from the screen centre to the goal, pointing at it
let goalMark = null;
function drawGoalMarker() {
  goalMark = null;
  if (!lv || mode !== 'play' || st.done || st.goal == null) return;
  const gp = lv.planets[st.goal]; const [gx, gy] = posAt(gp, st.t);
  const dx = (gx - cam.x) * cam.z, dy = (gy - cam.y) * cam.z;
  const sx = W / 2 + (ROT ? dy : dx), sy = H / 2 + (ROT ? -dx : dy), rr = gp.r * cam.z;
  const top = 64, bot = 34, m = 30, mtop = H < 500 ? 72 : 104; // mtop: keep the marker clear of the HUD and hint toasts
  const on = (sx > m && sx < W - m && sy > 24 && sy < H - bot) || (sx + rr > m && sx - rr < W - m && sy + rr > top && sy - rr < H - bot);
  goalMark = { on, x: sx, y: sy };
  if (on) return;
  const cx = W / 2, cy = (top + H - bot) / 2, vx = sx - cx, vy = sy - cy;
  const kx = vx ? ((vx > 0 ? W - m : m) - cx) / vx : Infinity, ky = vy ? ((vy > 0 ? H - bot - 6 : mtop) - cy) / vy : Infinity;
  const k = Math.min(kx, ky), mx = cx + vx * k, my = cy + vy * k, a = Math.atan2(vy, vx);
  goalMark = { on, x: sx, y: sy, mx, my };
  const pulse = 1 + 0.08 * Math.sin(realTime * 5);
  g.save(); g.translate(mx, my); g.scale(pulse, pulse);
  g.fillStyle = 'rgba(12,20,48,0.72)'; g.beginPath(); g.arc(0, 0, 17, 0, 7); g.fill();
  g.strokeStyle = R.GOAL[1]; g.lineWidth = 3; g.beginPath(); g.arc(0, 0, 17, 0, 7); g.stroke();
  g.save(); g.rotate(a); g.fillStyle = R.GOAL[0]; g.beginPath(); g.moveTo(25, 0); g.lineTo(17, -7); g.lineTo(17, 7); g.closePath(); g.fill(); g.restore();
  // flag glyph
  g.strokeStyle = '#ffffff'; g.lineWidth = 2; g.lineCap = 'round'; g.beginPath(); g.moveTo(-4, 8); g.lineTo(-4, -8); g.stroke();
  g.fillStyle = '#ffffff'; g.beginPath(); g.moveTo(-4, -8); g.lineTo(7, -4); g.lineTo(-4, 0); g.fill();
  g.restore();
}
// text drawn upright on screen even when the view is turned; oy is a screen-space offset
function upText(txt, x, y, oy = 0) { g.save(); g.translate(x, y); g.rotate(R.VIEW.rot); g.fillText(txt, 0, oy); g.restore(); }
function tapResult(lead) {
  const c = structuredClone(st); c.ev = [];
  for (let i = 0; i < lead; i++) step(lv, c);
  if (c.mode !== 'orbit' || c.dead) return null;
  tap(lv, c); let n = 0; while (c.mode === 'fly' && !c.dead && n++ < 400) step(lv, c);
  return c;
}
function missPredicted() { const c = structuredClone(st); c.ev = []; let n = 0; while (c.mode === 'fly' && !c.dead && n++ < 400) step(lv, c); return c.dead === 'lost'; }
function willCatchGoal(lead) { const c = tapResult(lead); return !!(c && c.done); }
// Tutorial assist (1-1 until first clear): the orbit holds still at a perfect 3-star launch point until the player taps,
// so following "TAP!" literally always works. Timing pressure starts on 1-2.
let tutFreeze = false, tutGood = 0;
function tutorialHold() {
  if (!tutorial || !canTap(st)) { tutFreeze = false; tutGood = 0; return false; }
  if (tutFreeze) return true;
  const c = tapResult(0);
  const perfect = c && c.done && c.stars.every(Boolean);
  tutGood = perfect ? tutGood + 1 : 0;
  if (tutGood >= 2) tutFreeze = true;
  return tutFreeze;
}
let tutReady = 0;
function drawTutorial() {
  // show the cue a quarter second early so a human reaction lands inside the window
  const aligned = tutFreeze || willCatchGoal(30) || willCatchGoal(12) || willCatchGoal(0);
  tutReady = aligned ? 0.35 : Math.max(0, tutReady - 1 / 60);
  const s = cam.z;
  const dx = (st.x - cam.x) * s, dy = (st.y - cam.y) * s;
  const hx = W / 2 + (ROT ? dy : dx), hy = H / 2 + (ROT ? -dx : dy);
  g.save(); g.textAlign = 'center';
  g.font = `600 ${Math.round(18 * Math.max(0.8, s))}px Fredoka, system-ui, sans-serif`;
  if (aligned || tutReady > 0) {
    const pulse = 1 + Math.sin(realTime * 12) * 0.08;
    g.translate(hx + 26, hy + 34); g.scale(pulse, pulse);
    drawHand(g);
    g.restore(); g.save(); g.textAlign = 'center';
    g.font = `700 ${Math.round(24 * Math.max(0.8, s))}px Fredoka, system-ui, sans-serif`;
    g.fillStyle = '#ffffff'; g.fillText(PF.deviceType() === 'desktop' ? 'CLICK!' : 'TAP!', W / 2, H - 46);
  } else {
    g.fillStyle = 'rgba(255,255,255,0.75)'; g.fillText(PF.deviceType() === 'desktop' ? 'Click when dots reach the flag' : 'Tap when dots reach the flag', W / 2, H - 46);
  }
  g.restore();
}
function drawHand(g) {
  g.fillStyle = '#ffffff'; g.strokeStyle = '#1b1530'; g.lineWidth = 2.5;
  g.beginPath();
  g.moveTo(0, 0); g.lineTo(-4, 0); g.quadraticCurveTo(-8, -1, -8, -6); g.lineTo(-8, -26); g.quadraticCurveTo(-8, -31, -3.5, -31); g.quadraticCurveTo(1, -31, 1, -26);
  g.lineTo(1, -14); g.quadraticCurveTo(6, -17, 9, -13); g.quadraticCurveTo(14, -15, 16, -10); g.quadraticCurveTo(21, -11, 21, -5); g.lineTo(21, 4); g.quadraticCurveTo(21, 14, 11, 16); g.lineTo(2, 16); g.quadraticCurveTo(-4, 14, -6, 8); g.closePath();
  g.fill(); g.stroke();
}

// ---------------- DOM UI ----------------
const $ = (sel, root = document) => root.querySelector(sel);
function h(tag, attrs = {}, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) { if (k.startsWith('on')) el.addEventListener(k.slice(2), v); else if (k === 'class') el.className = v; else if (k === 'html') el.innerHTML = v; else el.setAttribute(k, v); }
  for (const kid of kids.flat()) if (kid != null) el.append(kid.nodeType ? kid : document.createTextNode(kid));
  return el;
}
const STAR_SVG = '<svg viewBox="0 0 24 24"><path d="M12 2.5l2.9 6.1 6.6.8-4.9 4.5 1.3 6.6L12 17.2l-5.9 3.3 1.3-6.6-4.9-4.5 6.6-.8z"/></svg>';
const ICON = {
  pause: '<svg viewBox="0 0 24 24"><rect x="6" y="5" width="4" height="14" rx="1.5"/><rect x="14" y="5" width="4" height="14" rx="1.5"/></svg>',
  play: '<svg viewBox="0 0 24 24"><path d="M8 5.5v13a1 1 0 0 0 1.5.9l10-6.5a1 1 0 0 0 0-1.7l-10-6.5A1 1 0 0 0 8 5.5z"/></svg>',
  retry: '<svg viewBox="0 0 24 24"><path d="M12 5a7 7 0 1 1-6.6 4.7" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round"/><path d="M4 4v6h6" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>',
  map: '<svg viewBox="0 0 24 24"><circle cx="5" cy="17" r="2.6"/><circle cx="12" cy="8" r="2.6"/><circle cx="19" cy="15" r="2.6"/><path d="M6.5 15l4-5M13.5 10l4 3" stroke="currentColor" stroke-width="2" fill="none"/></svg>',
  sfx: '<svg viewBox="0 0 24 24"><path d="M4 9h4l5-4v14l-5-4H4z"/><path d="M16 8.5a5 5 0 0 1 0 7M18.5 6a8.5 8.5 0 0 1 0 12" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>',
  music: '<svg viewBox="0 0 24 24"><path d="M9 17V6l10-2v11" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linejoin="round"/><circle cx="7" cy="17" r="2.8"/><circle cx="17" cy="15" r="2.8"/></svg>',
  comet: '<svg viewBox="0 0 24 24"><circle cx="15" cy="9" r="5.5"/><path d="M11 13L3 21M9.5 10.5L4 13M13.5 14.5L11 20" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/></svg>',
  lock: '<svg viewBox="0 0 24 24"><rect x="5" y="11" width="14" height="10" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 8 0v3" fill="none" stroke="currentColor" stroke-width="2.4"/></svg>',
  back: '<svg viewBox="0 0 24 24"><path d="M15 5l-7 7 7 7" fill="none" stroke="currentColor" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/></svg>',
  infinity: '<svg viewBox="0 0 24 24"><path d="M7 8.5a3.5 3.5 0 1 0 0 7c3 0 7-7 10-7a3.5 3.5 0 1 1 0 7c-3 0-7-7-10-7z" fill="none" stroke="currentColor" stroke-width="2.4"/></svg>',
};
const iconBtn = (name, label, on, cls = '') => h('button', { class: 'ibtn ' + cls, 'aria-label': label, title: label, html: ICON[name], onclick: e => { e.stopPropagation(); if (advancing) return; sfx.click(); on(); } });

// HUD
const hud = h('div', { class: 'hud' });
const hudLeft = h('div', { class: 'hud-left' });
const hudTitle = h('div', { class: 'hud-title' });
const hudStars = h('div', { class: 'hud-stars' }, [0, 1, 2].map(() => h('span', { class: 'hstar', html: STAR_SVG })));
const hudScore = h('div', { class: 'hud-score' });
hudLeft.append(hudTitle, hudStars, hudScore);
const hudRight = h('div', { class: 'hud-right' }, iconBtn('pause', 'Pause', () => pause()));
const progress = h('div', { class: 'progress', role: 'progressbar', 'aria-label': 'Distance to goal', 'aria-valuemin': '0', 'aria-valuemax': '100' }, h('div', { class: 'bar' }));
hud.append(hudLeft, progress, hudRight);
document.body.append(hud);
let hudCache = '';
function updateHud() {
  const show = scene === 'game' || scene === 'clear' || scene === 'over';
  hud.style.display = show ? '' : 'none';
  if (!show || !lv) return;
  const key = mode + li + st.stars.join() + (mode === 'endless' ? endlessScore() + ':' + save.endlessBest : '');
  if (key !== hudCache) {
    hudCache = key;
    if (mode === 'play') {
      hudTitle.textContent = `${world + 1}-${li - WORLDS[world].from + 1}  ${lv.name}`;
      hudStars.style.display = ''; hudScore.style.display = 'none'; progress.style.display = '';
      [...hudStars.children].forEach((s, i) => s.classList.toggle('got', !!st.stars[i]));
    } else {
      hudTitle.textContent = 'Endless'; hudStars.style.display = 'none'; progress.style.display = 'none';
      hudScore.style.display = ''; hudScore.textContent = `${endlessScore()}   best ${Math.max(save.endlessBest, endlessScore())}`;
    }
  }
  hudRight.style.visibility = scene === 'game' ? 'visible' : 'hidden';
  progress.firstChild.style.width = (st.far * 100).toFixed(1) + '%';
  progress.setAttribute('aria-valuenow', Math.round(st.far * 100));
}

function revive() {
  revived = true;
  const k = st.mode === 'orbit' ? st.k : Math.max(0, st.last);
  st.dead = null; st.mode = 'orbit'; st.k = k; st.ft = 0; st.a = Math.PI; st.combo = 0;
  st.ev.length = 0; trail = []; fadeIn = 0.25;
  setScene('game');
}
function pause() { if (scene !== 'game') return; PF.gameplayStop(); setScene('paused'); }
function resume() { setScene('game'); }

let panel = null;
function setScene(s, data = {}) {
  scene = s;
  if (panel) { panel.remove(); panel = null; }
  if (s === 'game') { if (st && st.mode === 'fly') PF.gameplayStart(); return; }
  PF.gameplayStop();
  if (s === 'paused') panel = pausePanel();
  else if (s === 'clear') { clearT = 0; panel = clearPanel(data); }
  else if (s === 'over') panel = overPanel(data);
  else if (s === 'map') panel = mapPanel(data.world ?? world);
  else if (s === 'skins') panel = skinsPanel();
  if (panel) ui.append(panel);
}

function toggles() {
  const sfxB = iconBtn('sfx', 'Sound effects', () => { save.sfx = !save.sfx; setPrefs(save.sfx, save.music); persist(); sfxB.classList.toggle('off', !save.sfx); sfxB.setAttribute('aria-pressed', save.sfx); });
  const musB = iconBtn('music', 'Music', () => { save.music = !save.music; setPrefs(save.sfx, save.music); persist(); musB.classList.toggle('off', !save.music); musB.setAttribute('aria-pressed', save.music); });
  sfxB.classList.toggle('off', !save.sfx); musB.classList.toggle('off', !save.music);
  sfxB.setAttribute('aria-pressed', save.sfx); musB.setAttribute('aria-pressed', save.music);
  return h('div', { class: 'row small' }, sfxB, musB);
}

function pausePanel() {
  return h('div', { class: 'overlay' }, h('div', { class: 'card' },
    h('h2', {}, 'Paused'),
    h('button', { class: 'btn primary big', onclick: () => { sfx.click(); resume(); } }, h('span', { html: ICON.play }), 'Resume'),
    h('div', { class: 'row' },
      mode === 'play' ? h('button', { class: 'btn', onclick: () => { sfx.click(); retry(); } }, h('span', { html: ICON.retry }), 'Restart') : null,
      h('button', { class: 'btn', onclick: () => { sfx.click(); setScene('map'); } }, h('span', { html: ICON.map }), 'Levels'),
      h('button', { class: 'btn', onclick: () => { sfx.click(); skinsFrom = 'paused'; setScene('skins'); } }, h('span', { html: ICON.comet }), 'Comets')),
    toggles()));
}

function clearPanel({ stars, newSkin, worldDone }) {
  const card = h('div', { class: 'card clear' },
    h('h2', {}, worldDone ? `${WORLDS[world].name} complete!` : 'Level clear!'),
    h('div', { class: 'bigstars' }, stars.map((s, i) => h('span', { class: 'bstar' + (s ? ' got' : ''), style: `animation-delay:${0.15 + i * 0.18}s`, html: STAR_SVG }))),
    newSkin ? h('div', { class: 'unlock' }, `New comet unlocked: ${newSkin.name}`) : null,
    h('div', { class: 'row' },
      iconBtn('map', 'Levels', () => setScene('map')),
      iconBtn('retry', 'Replay', () => retry()),
      h('button', { class: 'btn primary big', onclick: e => { e.stopPropagation(); nextLevel(); } }, li + 1 >= LEVELS.length ? 'Finish' : 'Next', h('span', { html: ICON.play }))));
  if (newSkin) setTimeout(() => sfx.unlock(), 500);
  const ov = h('div', { class: 'overlay soft', onpointerdown: e => { if (e.target === ov && clearT > 0.35) nextLevel(); } }, card);
  return ov;
}

function overPanel({ score, best, isBest }) {
  // rewarded continue only once an ad has played this session; no midgame on a card that offers it
  // capped: at most one offer per 3 minutes (not on every death)
  const now = performance.now() / 1000;
  const offer = !revived && PF.rewardedOffer() && now - lastOffer >= 180;
  if (offer) lastOffer = now;
  return h('div', { class: 'overlay' }, h('div', { class: 'card' },
    h('h2', {}, isBest ? 'New best!' : 'Lost in space'),
    h('div', { class: 'score' }, String(score)),
    h('div', { class: 'sub' }, `Best ${best}`),
    offer ? h('button', { class: 'btn', 'data-a': 'rewarded', onclick: async e => { e.stopPropagation(); const btn = e.currentTarget; if (btn.disabled) return; btn.disabled = true; sfx.click(); const ok = await PF.rewardedAd(() => setAdPause(true), () => setAdPause(false)); setAdPause(false); if (ok) revive(); else btn.replaceWith(h('div', { class: 'sub', 'data-a': 'noad' }, 'No ad right now')); } }, h('span', { html: ICON.play }), 'Continue (watch ad)') : null,
    h('div', { class: 'row' },
      iconBtn('map', 'Levels', () => setScene('map')),
      h('button', { class: 'btn primary big', onclick: e => { e.stopPropagation(); againEndless(!offer); } }, h('span', { html: ICON.retry }), 'Again'))));
}

function mapPanel(wsel) {
  const wrap = h('div', { class: 'overlay solid' });
  const head = h('div', { class: 'maphead' },
    iconBtn('back', 'Back', () => { if (lv) setScene(st.dead || st.done ? 'map' : 'game'); if (!lv || st.done) startLevel(save.lastLevel); }),
    h('div', { class: 'tot' }, h('span', { class: 'hstar got', html: STAR_SVG }), `${totalStars()} / ${LEVELS.length * 3}`),
    iconBtn('comet', 'Comets', () => { skinsFrom = 'map'; setScene('skins'); }));
  const tabs = h('div', { class: 'tabs' }, WORLDS.map((w, i) => {
    const open = unlocked(w.from);
    const got = LEVELS.slice(w.from, w.to).reduce((n, _, j) => n + (save.levels[w.from + j]?.stars.filter(Boolean).length || 0), 0);
    return h('button', { class: `tab w${i}` + (i === wsel ? ' on' : '') + (open ? '' : ' locked'), onclick: () => { sfx.click(); wrap.replaceWith(panel = mapPanel(i)); } },
      h('div', { class: 'tname' }, w.name), h('div', { class: 'tsub', html: open ? `${STAR_SVG} ${got}/${(w.to - w.from) * 3}` : ICON.lock }));
  }), h('button', { class: 'tab endless' + (endlessUnlocked() ? '' : ' locked'), onclick: () => { if (!endlessUnlocked()) { sfx.deny(); toast('Clear 1-5 to unlock Endless'); return; } sfx.click(); startEndless(); } },
    h('div', { class: 'tname' }, 'Endless'), h('div', { class: 'tsub', html: endlessUnlocked() ? `best ${save.endlessBest}` : `${ICON.lock}<small>Clear 1-5</small>` })));
  const w = WORLDS[wsel];
  const grid = h('div', { class: `grid w${wsel}` });
  for (let i = w.from; i < w.to; i++) {
    const rec = save.levels[i], open = unlocked(i);
    grid.append(h('button', { class: 'node' + (open ? '' : ' locked') + (rec?.done ? ' done' : '') + (i === save.lastLevel ? ' cur' : ''),
      onclick: () => { if (!open) { sfx.deny(); toast('Clear the previous level first'); return; } sfx.click(); startLevel(i); } },
      h('div', { class: 'num', html: open ? String(i - w.from + 1) : ICON.lock }),
      open && rec && !rec.done && rec.best > 0 ? h('div', { class: 'best' }, `Best ${rec.best}%`)
        : h('div', { class: 'ns' }, [0, 1, 2].map(k => h('span', { class: 'hstar' + (rec?.stars[k] ? ' got' : ''), html: STAR_SVG })))));
  }
  wrap.append(head, tabs, grid, toggles());
  return wrap;
}

let skinsFrom = 'map';
function skinsPanel() {
  const wrap = h('div', { class: 'overlay solid' });
  const ts = totalStars();
  const head = h('div', { class: 'maphead' }, iconBtn('back', 'Back', () => setScene(skinsFrom)), h('div', { class: 'tot' }, h('span', { class: 'hstar got', html: STAR_SVG }), `${ts}`), h('div', { style: 'width:44px' }));
  const grid = h('div', { class: 'skins' });
  for (const s of R.SKINS) {
    const open = ts >= s.need;
    const c = document.createElement('canvas'); c.width = 160; c.height = 120;
    const gg = c.getContext('2d'); gg.scale(2, 2);
    const tr = []; for (let k = 0; k < 18; k++) tr.push([12 + k * 2.6, 44 - Math.sin(k * 0.25) * 6]);
    R.drawTail(gg, tr, s, 1); R.drawComet(gg, tr[tr.length - 1][0], tr[tr.length - 1][1], 1, -0.2, s, 1);
    grid.append(h('button', { class: 'skin' + (open ? '' : ' locked') + (s.id === save.skin ? ' on' : ''), onclick: () => {
      if (!open) { const need = s.need - ts; sfx.deny(); toast(`Need ${need} more stars`); return; } sfx.click(); save.skin = s.id; persist(); wrap.replaceWith(panel = skinsPanel());
    } }, c, h('div', { class: 'sname' }, s.name), open ? null : h('div', { class: 'need', html: `${STAR_SVG}${s.need}` })));
  }
  wrap.append(head, h('h2', {}, 'Comets'), grid);
  return wrap;
}

// ---------------- boot ----------------
async function boot() {
  PF.loadingStart();
  await PF.initPlatform();
  const loaded = PF.loadData();
  if (loaded && loaded.v === 1) save = { ...DEFAULT, ...loaded };
  setPrefs(save.sfx, save.music);
  setSdkMuted(PF.sdkMuted());
  PF.onSettings(s => setSdkMuted(!!s.muteAudio));
  try { await document.fonts.load('700 20px Fredoka'); } catch (e) {}
  const q = new URLSearchParams(location.search);
  const qLevel = q.has('level') ? +q.get('level') - 1 : -1;
  const start = qLevel >= 0 && (q.has('dev') || unlocked(qLevel)) ? qLevel : (save.levels[save.lastLevel]?.done && save.lastLevel + 1 < LEVELS.length ? save.lastLevel + 1 : save.lastLevel);
  startLevel(start);
  document.getElementById('boot')?.remove();
  PF.loadingStop();
  requestAnimationFrame(frame);
  window.__game = { get st() { return st; }, get lv() { return lv; }, get scene() { return scene; }, get cue() { return tutorial && tutReady > 0; }, get held() { return tutFreeze; }, get kipPx() { return kipPx; }, get goalMark() { return goalMark; }, audio: { setPrefs, sfx, playMusic }, startLevel, startEndless, save: () => save, press, set onStep(f) { onStep = f; } };
}
boot();
