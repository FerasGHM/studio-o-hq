// Douse: game flow, input, HUD and menus.
import { createSim, gearFrom, STEP, CELL } from './sim.js';
import { LEVELS, WORLDS, prepLevel, dailyLevel } from './levels.js';
import { drawFrame, fitCamera, toWorld, cam, followCam, invalidateBuildings, setBgCanvas } from './render.js';
import { PAINTS, backgroundTex, THEMES } from './art.js';
import * as FX from './fx.js';
import { initAudio, sfx, setSfx, setMusic, startMusic, hardMute, setBeds, bedInfo } from './audio.js';
import * as PF from './platform.js';

// ---------------- icons (inline SVG, no emoji)
const I = {
  drive: '<svg viewBox="0 0 48 32"><path d="M2 22V12h20l5-7h9l6 9h4v8z" fill="#d33a2c" stroke="#22202e" stroke-width="3" stroke-linejoin="round"/><circle cx="12" cy="24" r="5" fill="#22202e"/><circle cx="36" cy="24" r="5" fill="#22202e"/><path d="M30 9h6l3 5h-9z" fill="#bfe9ff"/></svg>',
  star: '<svg viewBox="0 0 24 24"><path d="M12 2.5l2.9 6 6.6.8-4.9 4.5 1.3 6.5L12 17l-5.9 3.3 1.3-6.5L2.5 9.3l6.6-.8z"/></svg>',
  pause: '<svg viewBox="0 0 24 24"><rect x="5" y="4" width="5" height="16" rx="1.5"/><rect x="14" y="4" width="5" height="16" rx="1.5"/></svg>',
  play: '<svg viewBox="0 0 24 24"><path d="M7 4.5v15a1 1 0 001.5.9l12-7.5a1 1 0 000-1.8l-12-7.5A1 1 0 007 4.5z"/></svg>',
  retry: '<svg viewBox="0 0 24 24"><path d="M12 4a8 8 0 107.7 10h-2.9A5.3 5.3 0 1112 6.7c1.4 0 2.7.6 3.6 1.5L13 11h7V4l-2.4 2.4A8 8 0 0012 4z"/></svg>',
  next: '<svg viewBox="0 0 24 24"><path d="M5 5.2v13.6a1 1 0 001.6.8l9-6.8a1 1 0 000-1.6l-9-6.8a1 1 0 00-1.6.8zM17 5h2.5v14H17z"/></svg>',
  grid: '<svg viewBox="0 0 24 24"><rect x="3" y="3" width="7.5" height="7.5" rx="2"/><rect x="13.5" y="3" width="7.5" height="7.5" rx="2"/><rect x="3" y="13.5" width="7.5" height="7.5" rx="2"/><rect x="13.5" y="13.5" width="7.5" height="7.5" rx="2"/></svg>',
  wrench: '<svg viewBox="0 0 24 24"><path d="M21 7.5a5.5 5.5 0 01-7.6 5.1l-6.5 6.6a2.2 2.2 0 01-3.1-3.1l6.6-6.5A5.5 5.5 0 0116.5 2l-3.3 3.3.8 3.9 3.9.8z"/></svg>',
  snd: '<svg viewBox="0 0 24 24"><path d="M4 9h4l5-4.5v15L8 15H4zM16 8.5a5 5 0 010 7l-1.4-1.4a3 3 0 000-4.2zM18.5 6a8.5 8.5 0 010 12l-1.4-1.4a6.5 6.5 0 000-9.2z"/></svg>',
  mus: '<svg viewBox="0 0 24 24"><path d="M9 4.5l11-2v13.2a3 3 0 11-2-2.8V6.6l-7 1.3v9.8a3 3 0 11-2-2.8z"/></svg>',
  home: '<svg viewBox="0 0 24 24"><path d="M12 3l9 8h-2.5v9h-5v-6h-3v6h-5v-9H3z"/></svg>',
  check: '<svg viewBox="0 0 24 24"><path d="M9.5 16.2l-4.2-4.2-1.8 1.8 6 6L21 8.3l-1.8-1.8z"/></svg>',
  film: '<svg viewBox="0 0 24 24"><path d="M4 5h16v14H4zm2 2v2h2V7zm10 0v2h2V7zM6 11v2h2v-2zm10 0v2h2v-2zM6 15v2h2v-2zm10 0v2h2v-2zm-6-5v4l3.5-2z"/></svg>',
  lock: '<svg viewBox="0 0 24 24"><path d="M7 10V7.5a5 5 0 0110 0V10h1.5v11h-13V10zm2.5 0h5V7.5a2.5 2.5 0 00-5 0z"/></svg>',
  up: '<svg viewBox="0 0 24 24"><path d="M12 5l8 9h-5v6H9v-6H4z"/></svg>',
  down: '<svg viewBox="0 0 24 24"><path d="M12 19l-8-9h5V4h6v6h5z"/></svg>',
  cat: '<svg viewBox="0 0 24 24"><path d="M4 3l4.2 4.3a9 9 0 017.6 0L20 3v9a8 8 0 01-16 0z"/></svg>',
  flame: '<svg viewBox="0 0 24 24"><path d="M12 2c1 4 6 6.5 6 12a6 6 0 01-12 0c0-3 1.5-4.5 2.5-5.5.3 2 1.2 3 2.2 3.3C10.3 8.5 11 5 12 2z"/></svg>',
};
const NOZ_ICON = {
  jet: '<svg viewBox="0 0 48 48"><path d="M6 24h18" stroke="#2b2340" stroke-width="9" stroke-linecap="round"/><path d="M6 24h18" stroke="#c9a227" stroke-width="5" stroke-linecap="round"/><path d="M27 24h17" stroke="#8fd2f5" stroke-width="5" stroke-linecap="round"/><path d="M27 24h17" stroke="#fff" stroke-width="2" stroke-linecap="round"/></svg>',
  foam: '<svg viewBox="0 0 48 48"><path d="M5 24h14" stroke="#2b2340" stroke-width="9" stroke-linecap="round"/><path d="M5 24h14" stroke="#e8e8e8" stroke-width="5" stroke-linecap="round"/><g fill="#fff" stroke="#2b2340" stroke-width="2.5"><circle cx="27" cy="22" r="5"/><circle cx="36" cy="26" r="6"/><circle cx="33" cy="16" r="4"/></g></svg>',
  fog: '<svg viewBox="0 0 48 48"><path d="M5 24h12" stroke="#2b2340" stroke-width="9" stroke-linecap="round"/><path d="M5 24h12" stroke="#7fd3e8" stroke-width="5" stroke-linecap="round"/><path d="M20 24l22-12M20 24h24M20 24l22 12" stroke="#bfe9ff" stroke-width="4" stroke-linecap="round" opacity=".9"/></svg>',
};
const NOZ_NAME = { jet: 'Jet', foam: 'Foam', fog: 'Fog' };
const UP_ICON = {
  pressure: '<svg viewBox="0 0 48 48" style="width:1.3em;height:1.3em"><circle cx="24" cy="26" r="17" fill="#fff" stroke="#2b2340" stroke-width="3.5"/><path d="M11 30a13 13 0 0126 0" fill="none" stroke="#ffd23f" stroke-width="5"/><path d="M30 30a13 13 0 017 0" fill="none" stroke="#e8473a" stroke-width="5"/><path d="M24 30l8-9" stroke="#2b2340" stroke-width="3.5" stroke-linecap="round"/><circle cx="24" cy="30" r="3" fill="#2b2340"/></svg>',
  tank: '<svg viewBox="0 0 48 48" style="width:1.3em;height:1.3em"><rect x="9" y="6" width="30" height="36" rx="8" fill="#fff" stroke="#2b2340" stroke-width="3.5"/><path d="M11 24h26v10a6 6 0 01-6 6H17a6 6 0 01-6-6z" fill="#5fb6f0"/><path d="M14 22c3-2 6 2 10 0s7-2 10 0" stroke="#2b2340" stroke-width="2.5" fill="none"/></svg>',
  pump: '<svg viewBox="0 0 48 48" style="width:1.3em;height:1.3em"><circle cx="20" cy="26" r="14" fill="#e8473a" stroke="#2b2340" stroke-width="3.5"/><circle cx="20" cy="26" r="5" fill="#fff" stroke="#2b2340" stroke-width="3"/><path d="M30 18h12v8H30" fill="#9097a3" stroke="#2b2340" stroke-width="3.5" stroke-linejoin="round"/><path d="M20 12v6M20 34v6M6 26h6M28 26" stroke="#2b2340" stroke-width="3"/></svg>',
  ladder: '<svg viewBox="0 0 48 48" style="width:1.3em;height:1.3em"><path d="M12 44L30 4M24 44L42 4" stroke="#2b2340" stroke-width="5" stroke-linecap="round"/><path d="M12 44L30 4M24 44L42 4" stroke="#d6dbe3" stroke-width="2"/><path d="M15 37h12M19 28h12M23 19h12M27 10h12" stroke="#2b2340" stroke-width="3.5" stroke-linecap="round"/></svg>',
};
const HAND = '<svg viewBox="0 0 48 48" style="width:1.4em;height:1.4em"><path d="M18 26V9a3.5 3.5 0 0 1 7 0v12l9 2a5 5 0 0 1 4 6l-2 10a6 6 0 0 1-6 5H22a6 6 0 0 1-5-3l-6-9a3.5 3.5 0 0 1 6-4z" fill="#fff" stroke="#2b2340" stroke-width="3.5" stroke-linejoin="round"/></svg>';

// ---------------- save
const DEF = { v: 1, levels: [], cash: 0, up: { pressure: 0, tank: 0, pump: 0, ladder: 0 }, paint: 0, sfx: true, music: true, played: 0, daily: '', seen: {} };
let save = Object.assign({}, DEF, { up: Object.assign({}, DEF.up), seen: {} });
function persist() { PF.saveData(save); }
const starsTotal = () => save.levels.reduce((s, l) => s + ((l && l.stars) || 0), 0);
const unlocked = i => i === 0 || !!(save.levels[i - 1] && save.levels[i - 1].stars > 0);
const nextLevel = () => { for (let i = 0; i < LEVELS.length; i++) if (!(save.levels[i] && save.levels[i].stars > 0)) return i; return LEVELS.length - 1; };

export const UPGRADES = [
  { id: 'pressure', name: 'Pressure', icon: UP_ICON.pressure, max: 5, cost: [250, 700, 1500, 3000, 5600], eff: t => `${Math.round(15 + t * 1.6)} m/s stream, ${Math.round((1 + t * 0.15) * 100)}% knockdown` },
  { id: 'tank', name: 'Bigger Tank', icon: UP_ICON.tank, max: 4, cost: [300, 850, 1900, 3800], eff: t => `${100 + t * 28} L of water` },
  { id: 'pump', name: 'Faster Pump', icon: UP_ICON.pump, max: 4, cost: [300, 850, 1900, 3800], eff: t => `${(6 + t * 1.6).toFixed(1)} L/s refill` },
  { id: 'ladder', name: 'Quick Ladder', icon: UP_ICON.ladder, max: 3, cost: [400, 1200, 2800], eff: t => `${(4.2 + t * 0.9).toFixed(1)} m/s ladder` },
];

// ---------------- state
const canvas = document.getElementById('game');
const g = canvas.getContext('2d');
const bgCanvas = document.getElementById('bg');
setBgCanvas(bgCanvas);
const ui = document.getElementById('ui');
let W = 0, H = 0, DPR = 1, lowGfx = false;
let scene = 'boot', S = null, lv = null, li = 0, theme = 'dusk';
let paused = false, ended = false, endAt = 0, accum = 0, slowmo = 0, hitstop = 0;
let aim = null, keys = {}, spraying = false, pointerType = 'mouse', hoverSpot = -1;
let hudEl = null, lastAdAt = performance.now(), demo = false, isDaily = false, frameAvg = 16, arrivedAt = 0;
let starsLeft = 3, hinted = {}, lowRes = false, slowSince = 0;

function resize() {
  DPR = Math.min(lowGfx ? 1 : 2, window.devicePixelRatio || 1);
  W = innerWidth; H = innerHeight;
  // the dynamic canvas can drop to 70% resolution on slow devices; the static back canvas stays sharp
  cam.rs = lowRes ? 0.7 : 1;
  canvas.width = Math.round(W * DPR * cam.rs); canvas.height = Math.round(H * DPR * cam.rs);
  canvas.style.width = W + 'px'; canvas.style.height = H + 'px';
  bgCanvas.style.width = W + 'px'; bgCanvas.style.height = H + 'px';
  const portrait = H > W * 1.15;
  document.documentElement.style.setProperty('--u', (portrait ? Math.max(0.78, Math.min(1.1, W / 440)) : Math.max(0.62, Math.min(1.25, Math.min(W / 900, H / 520)))).toFixed(3));
  if (lv) { fitCamera(lv, W, H, DPR, hudTop()); if (S) followCam(S, 0, true); }
}
const hudTop = () => 64 * parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--u') || 1);
addEventListener('resize', resize);

// ---------------- level lifecycle
function loadLevel(i, asDemo = false, def = null, parked = false) {
  FX.clearFx();
  isDaily = !!def; li = def ? -1 : i; lv = prepLevel(def || LEVELS[i]); theme = WORLDS[lv.w].theme;
  S = createSim(lv, gearFrom(save.up), { seed: (Math.random() * 2147483646) | 0 });
  invalidateBuildings();
  paused = false; ended = false; endAt = 0; aim = null; spraying = false; demo = asDemo; hinted = {}; starsLeft = 3;
  // the engine rolls up to the first spot with lights on
  const roll = !(asDemo || parked);
  S.truck.x = lv.spots[0].x - (roll ? 11 : 0); S.truck.to = roll ? 0 : null; S.basket.x = S.truck.x + 5.3;
  S.ctl.ax = lv.buildings[0].x + 3; S.ctl.ay = 2.5;
  fitCamera(lv, W, H, DPR, hudTop());
  followCam(S, 0, true);
  if (!asDemo) startMusic(lv.w);
}
// a restart of the same call-out starts parked (spray within a moment); a new call-out drives in with the siren
let lastKey = '';
function startLevel(i, def = null) {
  const key = def ? 'daily:' + def.name + def.fires.map(f => f.at.toFixed(2)).join() : 'L' + i, again = key === lastKey && (scene === 'game' || scene === 'end');
  lastKey = key;
  loadLevel(i, false, def, again);
  scene = 'game';
  PF.gameplayStart();
  showHud();
  if (!again) { sfx.siren(); sfx.engine(); }
  arrivedAt = 0;
}

// ---------------- input
function worldAt(e) { const r = canvas.getBoundingClientRect(); return toWorld(e.clientX - r.left, e.clientY - r.top - (e.pointerType === 'touch' ? 36 : 0)); }
function spotAt(x, y) { if (!lv || y > 2.4) return -1; return lv.spots.findIndex((p, i) => i !== S.truck.spot && Math.abs(p.x - x) < 1.1); }
function catAt(x, y) { if (!S) return null; return S.cats.find(c => c.st === 'wait' && Math.abs(c.x - x) < 1.4 && y > c.y - 0.6 && y < c.y + 2.6) || null; }
canvas.addEventListener('pointerdown', e => {
  pointerType = e.pointerType;
  if (scene !== 'game' || ended || paused || !S) return;
  const r = canvas.getBoundingClientRect(), [x, y] = toWorld(e.clientX - r.left, e.clientY - r.top);
  const sp = spotAt(x, y); if (sp >= 0) { S.ctl.drive = sp; sfx.engine(); hint('drive'); return; }
  const c = catAt(x, y); if (c) { S.callTo(c); hint('cat'); return; }
  if (e.button !== 0 && e.pointerType === 'mouse') return;
  aim = worldAt(e); spraying = true;
  try { canvas.setPointerCapture(e.pointerId); } catch (_) { }
});
canvas.addEventListener('pointermove', e => {
  pointerType = e.pointerType;
  if (!S) return;
  if (e.pointerType === 'mouse' || spraying) aim = worldAt(e);
  if (e.pointerType === 'mouse') { const [x, y] = aim; hoverSpot = spotAt(x, y); canvas.style.cursor = hoverSpot >= 0 || catAt(x, y) ? 'pointer' : 'crosshair'; }
});
const up = () => { spraying = false; if (pointerType !== 'mouse') aim = aim; };
canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up);
canvas.addEventListener('contextmenu', e => e.preventDefault());
canvas.addEventListener('wheel', e => { if (S && scene === 'game') { S.ctl.goto = Math.max(S.basket.minY, Math.min(S.basket.maxY, (S.ctl.goto ?? S.basket.y) - Math.sign(e.deltaY) * 0.8)); } e.preventDefault(); }, { passive: false });
addEventListener('keydown', e => {
  if (['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown', ' '].includes(e.key)) e.preventDefault();
  keys[e.code] = true;
  if (scene !== 'game' || !S) return;
  // P pauses (and the on-screen button). Not Escape: the browser uses it to leave fullscreen (CrazyGames restricted keys).
  if (e.code === 'KeyP') { if (!ended) togglePause(); return; }
  if (ended || paused) return;
  if (e.code === 'KeyR') { isDaily ? startDaily() : startLevel(li); return; }
  if (e.code === 'Digit1' || e.code === 'Digit2' || e.code === 'Digit3') setNozzle(lv.nozzles[+e.code.slice(5) - 1]);
  if (e.code === 'KeyQ' || e.code === 'KeyE') { const n = lv.nozzles, i = n.indexOf(S.ctl.nozzle); setNozzle(n[(i + (e.code === 'KeyE' ? 1 : n.length - 1)) % n.length]); }
  if (e.code === 'KeyA' || e.code === 'ArrowLeft' || e.code === 'KeyD' || e.code === 'ArrowRight') {
    driveStep(e.code === 'KeyA' || e.code === 'ArrowLeft' ? -1 : 1);
  }
  if (e.code === 'KeyC' || e.code === 'Enter') { const c = S.cats.find(c => c.st === 'wait'); if (c) { S.callTo(c); hint('cat'); } }
});
addEventListener('keyup', e => { keys[e.code] = false; });
addEventListener('blur', () => { keys = {}; spraying = false; if (scene === 'game' && !ended && !paused) togglePause(); });
// drive to the next parking spot to the left (-1) or right (+1) of the current one
function driveStep(d) {
  if (!S || ended || paused) return;
  const cur = S.truck.to ?? S.truck.spot, order = lv.spots.map((sp, i) => i).sort((a, b) => lv.spots[a].x - lv.spots[b].x), nx = order[order.indexOf(cur) + d];
  if (nx != null) { S.ctl.drive = nx; sfx.engine(); hint('drive'); }
}
function setNozzle(n) {
  if (!n || !lv.nozzles.includes(n) || !S || S.ctl.nozzle === n) return;
  S.ctl.nozzle = n; sfx.nozzle();
  if (hudEl) hudEl.querySelectorAll('.noz').forEach(b => b.classList.toggle('on', b.dataset.n === n));
}
let ladderHold = 0;
function applyInput() {
  const kl = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0) || ladderHold;
  S.ctl.ky = kl;
  if (aim) { S.ctl.ax = aim[0]; S.ctl.ay = aim[1]; }
  S.ctl.spray = spraying || !!keys.Space;
}

// ---------------- events from the simulation
let lastMeow = 0;
function handleEvents() {
  for (const e of S.events) {
    switch (e.type) {
      case 'glass': FX.debris(e.x, e.y, 'g', 12, 4, e.side === 'L' ? -3 : 3, 0); sfx.glass(); FX.addTrauma(0.08); invalidateBuildings(); if (e.by === 'water') hint('glass'); break;
      case 'backdraft': FX.backdraft(e.x, e.y, e.dir); FX.addTrauma(0.6); sfx.backdraft(); FX.label(e.x, e.y + 2, 'BACKDRAFT!', '#ff8a3a', 1.1); slowmo = 0.5; hint('backdraft'); break;
      case 'steam': if (Math.random() < 0.6) FX.steam(e.x, e.y, e.out ? 3 : 1, e.out ? 1.2 : 0.8); sfx.steam(); break;
      case 'splash': if (Math.random() < 0.5) FX.splash(e.x, e.y, e.small); if (!e.small) sfx.splash(); break;
      case 'spatter': FX.sparks(e.x, e.y, 4); sfx.spatter(); if (lv.nozzles.includes('foam')) hint('foam'); break;
      case 'explode': FX.explosion(e.x, e.y, 2.5); FX.addTrauma(0.85); slowmo = 0.4; sfx.explode(); invalidateBuildings(); break;
      case 'burnthrough': FX.debris(e.x, e.y, 'r', 2, 2); if (Math.random() < 0.3) sfx.burnthrough(); break;
      case 'ember': FX.ember(e.x, e.y, e.tx, e.ty); break;
      case 'catMove': if (performance.now() - lastMeow > 1500) { sfx.meow(); lastMeow = performance.now(); } break;
      case 'catWindow': sfx.meow(); FX.label(e.x, e.y + 2.6, PF.touchDevice() ? 'Tap the cat!' : 'Click the cat!', '#ffffff', 0.8); break;
      case 'catSaved': sfx.saved(); FX.label(e.x - 1, e.y + 2.2, 'Saved!', '#7ee07a', 1); FX.steam(e.x, e.y + 0.6, 3, 0.6); break;
      case 'catLost': sfx.meow(true); FX.label(e.x, e.y + 2, 'Cat lost', '#ff7d6e', 0.9); FX.smoke(e.x, e.y + 0.5, 4, 0.7); break;
      case 'parked': sfx.park(); break;
      case 'out': break;
      case 'lost': break;
    }
  }
  S.events.length = 0;
}
// smoke curling out of open windows and burning roofs, embers drifting up
function ambientFx(dt) {
  const q = FX.quality.k;
  for (const w of S.windows) {
    if (!w.open) continue;
    const cp = S.comp[S.idx(w.c + (w.side === 'L' ? 1 : -1), w.r0 + 1)];
    const sm = cp >= 0 ? S.smoke[cp] : 0;
    if (sm > 0.15 && Math.random() < dt * 9 * sm * q) FX.smoke(w.x + (w.side === 'L' ? -0.3 : 0.3), w.y + 0.6, 1, sm, w.side === 'L' ? -0.8 : 0.8);
  }
  const NX = S.NX, N = NX * S.NY;
  for (let i = 0; i < 6 * q; i++) {
    const k = (Math.random() * N) | 0;
    if (S.burn[k] <= 0.3) continue;
    const above = k + NX < N ? S.type[k + NX] : 0;
    const x = S.x0 + (k % NX + 0.5) * CELL, y = ((k / NX | 0) + 1) * CELL;
    if (above === 0) { FX.smoke(x, y + 0.3, 1, 0.75); if (Math.random() < 0.3) FX.ember(x, y, x + (Math.random() - 0.5) * 3 + lv.wind * 1.5, y + 2 + Math.random() * 3); }
  }
}

// ---------------- loop
let lastT = performance.now();
// frame work time (ms) for perf probes: window.__work keeps the last 600 frames
const WORK = (window.__work = []);
function frame(now) {
  requestAnimationFrame(frame);
  const w0 = performance.now();
  frameBody(now);
  WORK.push(performance.now() - w0); if (WORK.length > 600) WORK.shift();
}
function frameBody(now) {
  let dt = Math.min(0.1, (now - lastT) / 1000); lastT = now;
  if (S && (scene === 'game' || scene === 'title' || scene === 'end') && !paused) {
    let simDt = dt;
    if (hitstop > 0) { hitstop -= dt; simDt = 0; }
    if (slowmo > 0) { slowmo -= dt; simDt *= 0.45; }
    if (scene === 'game' && !ended) {
      applyInput();
      if (!arrivedAt && S.truck.to == null) { arrivedAt = now; showGo(); }
      if (S.done && !endAt) { endAt = now + (S.lost ? 1400 : 1600); if (!S.lost) { FX.label(S.basket.x + 4, lv.topY + 1.2, 'FIRE OUT!', '#7ee07a', 1.4); sfx.out(); } }
      if (endAt && now >= endAt) finish();
    } else if (scene === 'title') demoInput();
    accum += simDt;
    let n = 0;
    while (accum >= STEP && n < 3) { S.step(); accum -= STEP; n++; }
    if (n === 3) accum = Math.min(accum, STEP);
    handleEvents();
    ambientFx(dt);
    FX.updateFx(dt * (slowmo > 0 ? 0.45 : 1));
    if (!window.__audioProbe) setBeds(S.spraying && scene !== 'title', Math.min(1, S.burning / 60) * (scene === 'title' ? 0.4 : 1), save.up.pressure | 0);
    if (scene === 'game') updateHud();
    followCam(S, dt);
  } else if (!window.__audioProbe) setBeds(false, 0);
  frameAvg = frameAvg * 0.95 + dt * 1000 * 0.05;
  FX.quality.k = frameAvg > 24 ? 0.5 : frameAvg > 19 ? 0.75 : 1;
  if (!lowGfx && frameAvg > 26 && now > 8000) { lowGfx = true; slowSince = now; resize(); }
  else if (lowGfx && !lowRes && frameAvg > 24 && now - slowSince > 1500) { lowRes = true; resize(); }
  if (lv && S) drawFrame(g, S, lv, theme, { paint: save.paint, now: now / 1000, hoverSpot, cover: !!window.__cover, aim: !window.__cover && scene === 'game' && !ended && (pointerType === 'mouse' || spraying) && S.truck.to == null, previewLen: lv.w >= 2 ? 0.4 : 0.6 });
}
// title: the truck fights the fire on its own
let demoT = 0;
function demoInput() {
  demoT -= STEP;
  if (demoT <= 0) {
    demoT = 0.6;
    let best = null, bs = -1e9; const N0 = S.nozzle();
    for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) { const x = S.x0 + (k % S.NX + 0.5) * CELL, y = ((k / S.NX | 0) + 0.5) * CELL; const sc = S.burn[k] - Math.abs(y - N0.y) * 0.3 - (x - N0.x) * 0.05; if (sc > bs) { bs = sc; best = [x, y]; } }
    if (best) { S.ctl.ax = best[0]; S.ctl.ay = best[1] + 0.6; }
  }
  S.ctl.spray = S.burning > 0 && S.tank > 20 || (S.spraying && S.tank > 2);
  if (S.done) { const n = nextLevel(); loadLevel(Math.min(n, LEVELS.length - 1), true); }
}

// ---------------- HUD
// can the jet hit this window from where the truck is parked (the ladder rises to follow the aim)?
function canHit(w) {
  const ny = S.basketFor(w.y, S.basket.y) + 1.15, p = S.preview(w.x, w.y, 'jet', ny);
  return !!(p && p.glass && Math.abs(p.x - w.x) < 0.8);
}
function hint(k) {
  if (save.seen[k] || hinted[k]) return;
  hinted[k] = true;
  const msg = { glass: 'Broken glass lets water in', backdraft: 'Spray glowing windows to cool them', foam: 'Oil fire? Switch to Foam', drive: 'No spraying while driving', cat: 'Ladder heading to the cat', smoky: 'Glowing window: spray to cool', smokyDrive: 'Glowing window: drive closer' }[k];
  if (!msg) return;
  save.seen[k] = 1; persist();
  toast(msg, 2600);
}
function showGo() {
  if (!hudEl) return;
  const go = document.createElement('div'); go.className = 'go'; go.textContent = lv.tip || 'Put the fire out!';
  hudEl.appendChild(go); setTimeout(() => go.remove(), 1500);
  sfx.go();
  if (li === 0 && !(save.levels[0] && save.levels[0].stars)) setTimeout(() => {
    if (!hudEl || scene !== 'game' || li !== 0) return;
    hudEl.querySelectorAll('.hint').forEach(e => e.remove());
    const h = document.createElement('div'); h.className = 'hint';
    h.innerHTML = `<span class="hand">${HAND}</span>${PF.touchDevice() ? 'Hold on the fire to spray' : 'Hold the mouse button to spray'}`;
    hudEl.appendChild(h);
    const kill = () => { h.remove(); canvas.removeEventListener('pointerdown', kill); };
    // the first press clears it; a player already holding the button when it appears has got it, so it fades after a beat
    canvas.addEventListener('pointerdown', kill); if (spraying) setTimeout(kill, 1200);
  }, 1300);
}
function showHud() {
  ui.innerHTML = '';
  hudEl = document.createElement('div'); hudEl.className = 'hud';
  // each star marker sits exactly on its line; the middle one hangs below the bar so neighbours never overlap
  const ticks = lv.stars.map((s, i) => `<span class="tick${i === 1 ? ' low' : ''}" data-i="${i}" style="left:${s}%">${I.star}</span>`).join('');
  const cats = S.cats.map((c, i) => `<span class="cat" data-i="${i}">${I.cat}</span>`).join('');
  const noz = lv.nozzles.length > 1 ? `<div class="nozzles">${lv.nozzles.map((n, i) => `<button class="noz ${n === S.ctl.nozzle ? 'on' : ''}" data-n="${n}" aria-label="${NOZ_NAME[n]}">${NOZ_ICON[n]}<small>${PF.touchDevice() ? NOZ_NAME[n] : `${i + 1} ${NOZ_NAME[n]}`}</small></button>`).join('')}</div>` : '';
  hudEl.innerHTML = `
    <div class="hud-l">
      <div class="lvl"><span class="badge">${isDaily ? 'Daily' : `${lv.w + 1}-${(li % 10) + 1}`}</span><span class="lname">${lv.name}</span></div>
      <div class="meter"><div class="lim" style="width:${100 - lv.limit}%"></div><div class="fill"></div><div class="pct">100% saved</div>${ticks}</div>
      ${S.cats.length ? `<div class="cats">${cats}</div>` : ''}
    </div>
    <div class="hud-r"><button class="ibtn" data-a="pause" aria-label="Pause">${I.pause}</button></div>
    <div class="hud-b">
      <div class="tank"><div class="tfill"></div><span class="tl">Water</span></div>
      ${noz}
    </div>
    ${lv.spots.length > 1 ? `<button class="drv" data-d="-1" aria-label="Drive left">${I.drive}</button><button class="drv" data-d="1" aria-label="Drive right">${I.drive}</button>` : ''}
    ${PF.touchDevice() ? `<div class="ladder"><button class="lbtn" data-l="1" aria-label="Ladder up">${I.up}</button><button class="lbtn" data-l="-1" aria-label="Ladder down">${I.down}</button></div>` : `<div class="keys">Hold mouse: spray · W/S: ladder · A/D: drive${lv.nozzles.length > 1 ? ' · 1-3: nozzle' : ''}</div>`}`;
  ui.appendChild(hudEl);
  last = {};
  hudEl.querySelector('[data-a=pause]').onclick = () => { sfx.ui(); togglePause(); };
  hudEl.querySelectorAll('.noz').forEach(b => b.onclick = () => setNozzle(b.dataset.n));
  // a waiting cat's icon is a rescue button: it sends the truck and ladder to that cat's window
  hudEl.querySelectorAll('.cats .cat').forEach(el => el.onpointerdown = e => { e.preventDefault(); e.stopPropagation(); const c = S.cats[+el.dataset.i]; if (c && c.st === 'wait' && !ended && !paused) { S.callTo(c); sfx.ui(); hint('cat'); } });
  hudEl.querySelectorAll('.drv').forEach(b => b.onpointerdown = e => { e.preventDefault(); e.stopPropagation(); driveStep(+b.dataset.d); });
  hudEl.querySelectorAll('.lbtn').forEach(b => {
    const v = +b.dataset.l;
    b.onpointerdown = e => { e.preventDefault(); ladderHold = v; b.setPointerCapture(e.pointerId); };
    b.onpointerup = b.onpointercancel = () => { ladderHold = 0; };
  });
}
let last = {};
function updateHud() {
  if (!hudEl) return;
  // rounded like the result screen, except just under the loss line (= star 1), where 55.6% must not read "56%"
  const p = shownPct(S, lv);
  const lostN = S.cats.filter(c => c.st === 'lost').length;
  const raw = S.saved() * 100, lostB = !!S.lost;
  if (p !== last.p || lostN !== last.lostN || lostB !== last.lost || (raw < lv.stars[0] && !last.below)) {
    last.p = p; last.lostN = lostN; last.lost = lostB; last.below = raw < lv.stars[0];
    hudEl.querySelector('.fill').style.width = p + '%';
    hudEl.querySelector('.pct').textContent = p + '% saved';
    hudEl.querySelector('.meter').classList.toggle('danger', p < 100 - lv.limit + 8);
    // the lit ticks are exactly the stars the result screen would give right now (same rule as scoreOf)
    // star 1 is the loss line, so it uses the unrounded value (55.6% shows as "56%" but loses); a lost building has no stars
    const byPct = raw < lv.stars[0] ? 0 : lv.stars.filter(s => p >= s).length, lit = S.lost || byPct === 0 ? 0 : Math.max(1, byPct - lostN);
    lv.stars.forEach((s, i) => { const t = hudEl.querySelector(`.tick[data-i="${i}"]`); if (i >= lit && !t.classList.contains('gone')) { t.classList.add('gone'); sfx.starLost(); } });
  }
  if (!hinted.smoky && S.truck.to == null && (li !== 0 || S.t > 7)) {
    // only tell the player to spray a glowing window the jet can actually reach from here; otherwise tell them to drive
    const glow = S.windows.filter(w => S.winRisk(w) > 0.6);
    if (glow.some(canHit)) hint('smoky'); else if (glow.length && lv.spots.length > 1) hint('smokyDrive');
  }
  // drive buttons: which way are the other spots, and is there fire off-screen that way?
  const dl = hudEl.querySelector('.drv[data-d="-1"]'), dr = hudEl.querySelector('.drv[data-d="1"]');
  if (dl) {
    const cur = S.truck.to ?? S.truck.spot, vx0 = cam.x, vx1 = cam.x + cam.W / cam.scale;
    let fl = 0, fr = 0; for (let k = 0; k < S.NX * S.NY; k += 1) if (S.burn[k] > 0) { const x = S.x0 + (k % S.NX + 0.5) * CELL; if (x < vx0) fl++; else if (x > vx1) fr++; }
    const key = `${cur}|${S.driving}|${fl > 0}|${fr > 0}`;
    if (key !== last.drv) {
      last.drv = key;
      const order = lv.spots.map((sp, i) => i).sort((a, b) => lv.spots[a].x - lv.spots[b].x), pos = order.indexOf(cur);
      dl.disabled = pos <= 0; dr.disabled = pos >= order.length - 1;
      dl.classList.toggle('fire', fl > 0 && !dl.disabled); dr.classList.toggle('fire', fr > 0 && !dr.disabled);
    }
  }
  const tk = Math.round(S.tank / S.gear.tank * 100);
  if (tk !== last.tk) { last.tk = tk; const t = hudEl.querySelector('.tank'); t.querySelector('.tfill').style.height = tk + '%'; t.classList.toggle('low', tk < 15); }
  if (S.ctl.spray && S.tank < 1 && !S.driving) sfx.empty();
  const cs = S.cats.map(c => c.st).join();
  if (cs !== last.cs) { last.cs = cs; S.cats.forEach((c, i) => { const el = hudEl.querySelector(`.cat[data-i="${i}"]`); if (el) { el.className = 'cat ' + c.st; } }); }
}

// ---------------- pause / results
function togglePause() {
  if (ended) return;
  paused = !paused; spraying = false;
  if (paused) {
    if (hudEl) hudEl.querySelectorAll('.go').forEach(e => e.remove());
    PF.gameplayStop();
    const o = overlay(`<div class="card"><h2>Paused</h2>
      <div class="row"><button class="btn primary big" data-a="resume">${I.play}Resume</button></div>
      <div class="row"><button class="btn" data-a="restart">${I.retry}Restart</button><button class="btn" data-a="levels">${I.grid}Levels</button></div>
      <div class="row">${soundBtns()}</div></div>`);
    o.querySelector('[data-a=resume]').onclick = () => { sfx.ui(); o.remove(); togglePause(); };
    o.querySelector('[data-a=restart]').onclick = () => { sfx.ui(); o.remove(); paused = false; isDaily ? startDaily() : startLevel(li); };
    o.querySelector('[data-a=levels]').onclick = () => { sfx.ui(); paused = false; showMap(lv.w); };
    wireSound(o);
  } else { PF.gameplayStart(); const o = ui.querySelector('.overlay'); if (o) o.remove(); lastT = performance.now(); }
}
// the % the HUD and the result card both show: rounded, except just under the loss line (= star 1), where 55.6% must
// not read "56%" next to "Keep more than 56% standing"
function shownPct(S, lv) { const p0 = S.saved() * 100; return p0 < lv.stars[0] ? Math.min(lv.stars[0] - 1, Math.round(p0)) : Math.round(p0); }
export function scoreOf(S, lv) {
  const saved = Math.round(S.saved() * 100), catsLost = S.cats.filter(c => c.st === 'lost').length;
  const stars = S.lost ? 0 : Math.max(1, lv.stars.filter(s => saved >= s).length - catsLost);
  return { saved, catsLost, stars };
}
function finish() {
  if (ended) return;
  ended = true; spraying = false;
  PF.gameplayStop();
  results();
}
function results() {
  const { saved, stars } = scoreOf(S, lv);
  const catsSaved = S.stats.saved;
  const base = S.lost ? 0 : Math.round(saved * (0.5 + lv.w * 0.3));
  const catBonus = catsSaved * (30 + lv.w * 15);
  const starBonus = stars * (20 + lv.w * 20) * (isDaily ? 3 : 1);
  const total = stars ? base + catBonus + starBonus : Math.round(catBonus * 0.5);
  const prev = isDaily ? { stars: 0, best: 0 } : save.levels[li] || { stars: 0, best: 0 };
  if (!isDaily) save.levels[li] = { stars: Math.max(prev.stars, stars), best: Math.max(prev.best, stars ? saved : 0) };
  else if (stars && save.daily !== today()) { const y = new Date(Date.now() - 864e5).toISOString().slice(0, 10); save.streak = save.daily === y ? (save.streak | 0) + 1 : 1; save.daily = today(); }
  save.cash += total; save.played++;
  persist();
  scene = 'end';
  const title = S.lost ? 'Building lost' : stars === 3 ? 'Perfect save!' : stars === 2 ? 'Fire out!' : 'Fire out';
  const lostCats = S.cats.filter(c => c.st === 'lost').length;
  const sub = S.lost ? `Keep more than ${100 - lv.limit}% standing.` : lostCats ? `Each lost cat costs a star` : isDaily ? `Daily bonus paid${save.streak > 1 ? ` · ${save.streak} day streak` : ''}. New one tomorrow!` : '';
  const canNext = !isDaily && li < LEVELS.length - 1 && unlocked(li + 1);
  const affordable = UPGRADES.some(u => (save.up[u.id] | 0) < tierCap(u) && save.cash >= u.cost[save.up[u.id] | 0]);
  const o = overlay(`<div class="card">
    <h2 class="${stars ? '' : 'bad'}">${title}</h2>
    <div class="bigstars">${[0, 1, 2].map(i => `<span class="bstar ${i < stars ? 'got' : ''}" style="animation-delay:${0.25 + i * 0.28}s">${I.star}</span>`).join('')}</div>
    ${sub ? `<div class="sub">${sub}</div>` : ''}
    <div class="stats"><span>Property saved</span><span>${shownPct(S, lv)}%</span>
      ${S.cats.length ? `<span>Cats rescued</span><span>${catsSaved}/${S.cats.length}</span>` : ''}
      ${stars ? `<span>Saved property</span><span>$${base}</span>` : ''}
      ${catBonus ? `<span>Cat bonus</span><span>$${stars ? catBonus : Math.round(catBonus * 0.5)}</span>` : ''}
      ${stars ? `<span>Star bonus</span><span>$${starBonus}</span>` : ''}
      <span class="tot">Total</span><span class="tot">$<b class="count">0</b></span></div>
    <div class="row">
      <button class="btn" data-a="retry">${I.retry}Retry</button>
      <button class="btn ${affordable ? 'primary' : ''}" data-a="garage">${I.wrench}Garage</button>
      ${stars && canNext ? `<button class="btn green big" data-a="next">${I.next}Next</button>` : ''}
    </div>
    ${PF.rewardedAvailable() && total > 0 ? `<button class="btn" data-a="double">${I.film}Watch ad: +$${total}</button>` : ''}
    <div class="row"><button class="ibtn" data-a="levels" aria-label="Levels">${I.grid}</button><div class="money"><span class="coin"></span><span class="bal">$${save.cash}</span></div></div>
  </div>`, 'clear');
  const cnt = o.querySelector('.count'); const c0 = performance.now();
  const tick = () => { const k = Math.min(1, (performance.now() - c0) / 900); cnt.textContent = Math.round(total * (1 - Math.pow(1 - k, 3))); if (k < 1) requestAnimationFrame(tick); };
  tick();
  for (let i = 0; i < stars; i++) setTimeout(() => sfx.star(i), 250 + i * 280);
  if (stars) { sfx.win(); PF.happytime(); } else sfx.lose();
  if (stars && !prev.stars && li === LEVELS.length - 1) toast('Every call-out answered!');
  // a break with a possible midgame ad: the card stays up with every button inert until the ad ends or errors, so a double
  // click/tap/key can't start play under the ad or request a second ad (CrazyGames ad rules)
  let leaving = false;
  const leave = fn => { if (leaving) return; leaving = true; sfx.ui(); o.querySelectorAll('button').forEach(b => { b.disabled = true; }); o.classList.add('busy'); afterBreak(() => { o.remove(); fn(); }); };
  o.querySelector('[data-a=retry]').onclick = () => leave(() => isDaily ? startDaily() : startLevel(li));
  o.querySelector('[data-a=garage]').onclick = () => { if (leaving) return; sfx.ui(); showGarage(() => isDaily ? showTitle() : startLevel(stars && canNext ? li + 1 : li)); };
  o.querySelector('[data-a=levels]').onclick = () => { if (leaving) return; sfx.ui(); showMap(isDaily ? null : lv.w); };
  const nx = o.querySelector('[data-a=next]'); if (nx) nx.onclick = () => leave(() => startLevel(li + 1));
  const db = o.querySelector('[data-a=double]');
  if (db) db.onclick = async () => {
    if (leaving) return;
    db.disabled = true;
    const r = await PF.rewardedAd(() => hardMute(true), () => hardMute(false));
    if (r.ok) { save.cash += total; persist(); o.querySelector('.bal').textContent = '$' + save.cash; db.remove(); sfx.buy(); toast(`+$${total} added`); }
    else { db.remove(); toast('No ad now. Try later.'); } // never reward, never leave a dead button
  };
}
// midgame ads only between call-outs and at most every 3 minutes
async function afterBreak(fn) {
  if (PF.adsAvailable() && performance.now() - lastAdAt > 180000) { lastAdAt = performance.now(); await PF.midgameAd(() => hardMute(true), () => hardMute(false)); }
  fn();
}
const today = () => new Date().toISOString().slice(0, 10);
function startDaily() { startLevel(-1, dailyLevel(today())); }

// ---------------- menus
function overlay(html, cls = '') {
  const o = document.createElement('div'); o.className = 'overlay ' + cls; o.innerHTML = html;
  const prev = ui.querySelector('.overlay'); if (prev) prev.remove();
  ui.appendChild(o); return o;
}
function soundBtns() {
  return `<button class="ibtn ${save.sfx ? '' : 'off'}" data-a="sfx" aria-label="Sound">${I.snd}</button><button class="ibtn ${save.music ? '' : 'off'}" data-a="music" aria-label="Music">${I.mus}</button>`;
}
function wireSound(o) {
  o.querySelector('[data-a=sfx]').onclick = e => { save.sfx = !save.sfx; setSfx(save.sfx); e.currentTarget.classList.toggle('off', !save.sfx); persist(); sfx.ui(); };
  o.querySelector('[data-a=music]').onclick = e => { save.music = !save.music; setMusic(save.music); e.currentTarget.classList.toggle('off', !save.music); persist(); sfx.ui(); };
}
function showTitle() {
  scene = 'title'; hudEl = null;
  loadLevel(Math.min(nextLevel(), LEVELS.length - 1), true);
  ui.innerHTML = '';
  const o = overlay(`
    <div class="logo"><div class="l1">DOUSE</div><div class="drip"></div><div class="l2">Firefighting with a ladder truck</div></div>
    <div class="row" style="margin-top:calc(18px*var(--u))"><button class="btn primary big" data-a="play">${I.play}${save.played ? 'Continue' : 'Play'}</button></div>
    <div class="row"><button class="btn" data-a="levels">${I.grid}Call-outs</button><button class="btn" data-a="garage">${I.wrench}Garage</button>${save.played ? `<button class="btn ${save.daily === today() ? '' : 'primary'} daily" data-a="daily">${I.star}${save.daily === today() ? `Daily done${save.streak > 1 ? ` · ${save.streak} day streak` : ''}` : 'Daily x3'}</button>` : ''}</div>
    <div class="tbar">${soundBtns()}</div>
    ${save.cash ? `<div class="tbar l"><div class="money"><span class="coin"></span>$${save.cash}</div></div>` : ''}`, 'title');
  o.querySelector('[data-a=play]').onclick = () => { sfx.ui(); startLevel(nextLevel()); };
  o.querySelector('[data-a=levels]').onclick = () => { if (leaving) return; sfx.ui(); showMap(); };
  o.querySelector('[data-a=garage]').onclick = () => { if (leaving) return; sfx.ui(); showGarage(); };
  const dl = o.querySelector('[data-a=daily]'); if (dl) dl.onclick = () => { sfx.ui(); if (save.daily === today()) toast('Come back tomorrow for a new one'); else startDaily(); };
  wireSound(o);
}
function showMap(world) {
  scene = 'map'; PF.gameplayStop();
  if (world == null) world = LEVELS[nextLevel()].w;
  const worldStars = w => LEVELS.reduce((s, L, i) => s + (L.w === w && save.levels[i] ? save.levels[i].stars : 0), 0);
  const worldOpen = w => { const i = LEVELS.findIndex(L => L.w === w); return i >= 0 && unlocked(i); };
  const cur = nextLevel();
  const nodes = LEVELS.map((L, i) => [L, i]).filter(([L]) => L.w === world).map(([L, i]) => {
    const st = (save.levels[i] && save.levels[i].stars) || 0, open = unlocked(i);
    return `<button class="node ${open ? '' : 'locked'} ${i === cur && open ? 'cur' : ''}" data-i="${i}" ${open ? '' : 'disabled'} title="${L.name}">
      ${open ? `<img class="th" alt="" src="${thumb(L)}">` : ''}<span class="num">${open ? (i % 10) + 1 : ''}</span>${open && save.levels[i] && save.levels[i].best ? `<span class="best">${save.levels[i].best}%</span>` : ''}${open ? '' : `<span style="font-size:1.4em">${I.lock}</span>`}
      <span class="ns">${[0, 1, 2].map(k => `<span class="${k < st ? 'got' : ''}">${I.star}</span>`).join('')}</span></button>`;
  }).join('');
  const o = overlay(`
    <div class="head"><button class="ibtn" data-a="home" aria-label="Home">${I.home}</button><h1>Call-outs</h1>
      <div class="money"><span class="coin"></span>$${save.cash}</div></div>
    <div class="tabs">${WORLDS.map((w, i) => `<button class="tab ${i === world ? 'on' : ''} ${worldOpen(i) ? '' : 'locked'}" data-w="${i}">
      <div class="tname">${w.name}</div><div class="tsub">${worldOpen(i) ? `${I.star}${worldStars(i)}/${LEVELS.filter(L => L.w === i).length * 3}` : `${I.lock} Locked`}</div></button>`).join('')}</div>
    <div class="grid">${nodes}</div>
    <div class="row"><button class="btn primary" data-a="garage">${I.wrench}Garage</button></div>`, 'page');
  o.style.background = `url(${panorama(world)}) center bottom / cover no-repeat, #2e2a5c`;
  o.querySelector('[data-a=home]').onclick = () => { sfx.ui(); showTitle(); };
  o.querySelector('[data-a=garage]').onclick = () => { if (leaving) return; sfx.ui(); showGarage(() => showMap(world)); };
  o.querySelectorAll('.tab').forEach(t => t.onclick = () => { sfx.ui(); if (!t.classList.contains('locked')) showMap(+t.dataset.w); else toast('Finish the last district first'); });
  o.querySelectorAll('.node:not(.locked)').forEach(n => n.onclick = () => { sfx.ui(); startLevel(+n.dataset.i); });
}
const panos = {};
function panorama(w) {
  if (panos[w]) return panos[w];
  const c = backgroundTex(WORLDS[w].theme, 1280, 720, 640, 11 + w * 7);
  return (panos[w] = c.toDataURL('image/jpeg', 0.82));
}
// upgrade tiers open district by district so gear keeps pace with the call-outs
const districtsOpen = () => WORLDS.filter((w, i) => { const k = LEVELS.findIndex(L => L.w === i); return k >= 0 && unlocked(k); }).length;
const tierCap = u => Math.min(u.max, districtsOpen() + (u.max === 5 && districtsOpen() >= 4 ? 1 : 0));
// level thumbnails: the call-out's buildings in silhouette with the fire marked
const thumbs = {};
const MATC = { wood: '#c9d8e8', brick: '#c0553f', concrete: '#b7bcc7' };
function thumb(L) {
  if (thumbs[L.name]) return thumbs[L.name];
  const lvp = prepLevel(L), c = document.createElement('canvas'); c.width = 240; c.height = 144;
  const g2 = c.getContext('2d'); g2.scale(2, 2);
  const T = THEMES[WORLDS[L.w].theme];
  const gr = g2.createLinearGradient(0, 0, 0, 72); gr.addColorStop(0, T.sky[0]); gr.addColorStop(1, T.sky[2]); g2.fillStyle = gr; g2.fillRect(0, 0, 120, 72);
  const x0 = lvp.buildings[0].x - 1, x1 = Math.max(...lvp.buildings.map(b => b.x + b.w)) + 1, top = lvp.topY + 1;
  const k = Math.min(112 / (x1 - x0), 58 / top), ox = 60 - (x0 + x1) / 2 * k, gy = 66;
  g2.fillStyle = T.ground; g2.fillRect(0, gy, 120, 6);
  for (const b of lvp.buildings) {
    const h = b.floors.length * 3;
    g2.fillStyle = MATC[b.mat]; g2.fillRect(ox + b.x * k, gy - h * k, b.w * k, h * k);
    g2.fillStyle = 'rgba(255,214,140,.8)';
    for (let f = 0; f < b.floors.length; f++) for (let x = b.x + 1; x < b.x + b.w - 1; x += 2) g2.fillRect(ox + x * k, gy - (f * 3 + 2.2) * k, k * 0.9, k * 1.2);
    if (b.roof === 'gable') { g2.fillStyle = b.mat === 'brick' ? '#7a3d3a' : '#5a4f8a'; g2.beginPath(); g2.moveTo(ox + (b.x - 0.4) * k, gy - h * k); g2.lineTo(ox + (b.x + b.w / 2) * k, gy - (h + b.w / 2.6) * k); g2.lineTo(ox + (b.x + b.w + 0.4) * k, gy - h * k); g2.fill(); }
  }
  for (const f of L.fires) { const b = lvp.buildings[f.b]; const fx = ox + (b.x + f.at) * k, fy = gy - (f.f * 3 + 1) * k; g2.fillStyle = '#ff7a1f'; g2.beginPath(); g2.moveTo(fx, fy - 6); g2.quadraticCurveTo(fx + 4, fy - 1, fx, fy + 2); g2.quadraticCurveTo(fx - 4, fy - 1, fx, fy - 6); g2.fill(); g2.fillStyle = '#ffd23f'; g2.beginPath(); g2.arc(fx, fy, 1.6, 0, 7); g2.fill(); }
  return (thumbs[L.name] = c.toDataURL());
}
function showGarage(back) {
  scene = 'garage'; PF.gameplayStop();
  const st = starsTotal();
  const render = () => {
    const o = overlay(`
      <div class="head"><button class="ibtn" data-a="back" aria-label="Back">${I.home}</button><h1>Garage</h1>
        <div class="money"><span class="coin"></span>$${save.cash}</div></div>
      <div class="ups">${UPGRADES.map(u => {
        const t = save.up[u.id] | 0, cap = tierCap(u), max = t >= u.max, capped = !max && t >= cap, cost = u.cost[t];
        return `<div class="up"><div class="ic">${u.icon}</div><div><div class="nm">${u.name}</div><div class="ef">${u.eff(t)}${max ? '' : ` <span class="nx">next: ${u.eff(t + 1).split(',')[0]}</span>`}</div></div>
          <button class="btn ${!max && !capped && save.cash >= cost ? 'primary' : ''}" data-u="${u.id}" ${max || capped || save.cash < cost ? 'disabled' : ''}>${max ? 'MAX' : capped ? `${I.lock}<small style="font-size:.7em">${WORLDS[Math.min(3, districtsOpen())].name}</small>` : `<span class="coin"></span>${cost}`}</button>
          <div class="pips" style="grid-column:2">${Array.from({ length: u.max }, (_, k) => `<span class="pip ${k < t ? 'on' : ''}"></span>`).join('')}</div></div>`;
      }).join('')}</div>
      <div class="sect">Truck paint</div>
      <div class="paints">${PAINTS.map((p, i) => `<button class="paint ${save.paint === i ? 'on' : ''} ${st >= p.stars ? '' : 'locked'}" data-p="${i}">
        <span class="sw" style="background:linear-gradient(135deg,${p.a} 50%,${p.b} 50%)">${st >= p.stars ? (save.paint === i ? I.check : '') : `<span class="lk">${I.lock}</span>`}</span>
        <span>${st >= p.stars ? p.name : `${p.stars} stars`}</span></button>`).join('')}</div>
      <div class="sub" style="margin-top:4px">Stars: ${st}</div>
      ${back ? `<div class="row"><button class="btn green big" data-a="go">${I.play}Play</button></div>` : ''}`, 'page');
    o.querySelector('[data-a=back]').onclick = () => { sfx.ui(); showTitle(); };
    const go = o.querySelector('[data-a=go]'); if (go) go.onclick = () => { sfx.ui(); back(); };
    o.querySelectorAll('[data-u]').forEach(b => b.onclick = () => {
      const u = UPGRADES.find(x => x.id === b.dataset.u), t = save.up[u.id] | 0;
      if (t >= u.max || t >= tierCap(u) || save.cash < u.cost[t]) return;
      save.cash -= u.cost[t]; save.up[u.id] = t + 1; persist(); sfx.buy(); render();
    });
    o.querySelectorAll('[data-p]').forEach(b => b.onclick = () => {
      const i = +b.dataset.p; if (st < PAINTS[i].stars) { toast(`Earn ${PAINTS[i].stars} stars to unlock`); return; }
      save.paint = i; persist(); sfx.ui(); render();
    });
  };
  render();
}
let toastEl = null, toastT = 0;
function toast(s, ms = 1800) {
  if (!toastEl) { toastEl = document.createElement('div'); toastEl.className = 'toast'; document.body.appendChild(toastEl); }
  toastEl.textContent = s; toastEl.classList.toggle('low', !!ui.querySelector('.overlay .card')); toastEl.classList.add('on'); // over a card: below it, not on its top stripe clearTimeout(toastT); toastT = setTimeout(() => toastEl.classList.remove('on'), ms);
}

// ---------------- boot
async function boot() {
  resize();
  PF.loadingStart();
  await PF.initPlatform();
  const d = PF.loadData();
  if (d && d.v === 1) save = Object.assign({}, DEF, d, { up: Object.assign({}, DEF.up, d.up || {}), seen: Object.assign({}, d.seen || {}) });
  if (PF.sdkMuted()) save.sfx = save.music = false;
  PF.onSettings(s => { if (s && 'muteAudio' in s) { setSfx(!s.muteAudio && save.sfx); setMusic(!s.muteAudio && save.music); } });
  initAudio({ sfx: save.sfx, music: save.music });
  try { await document.fonts.load('20px "Lilita One"'); } catch (e) { }
  PF.loadingStop();
  const b = document.getElementById('boot'); b.style.opacity = 0; setTimeout(() => b.remove(), 300);
  if (!save.played) startLevel(0); else showTitle();
  requestAnimationFrame(frame);
}
boot();

// test hooks: local builds and automated tests only
if (location.protocol === 'file:' || /[?&]e2e/.test(location.search)) window.__game = {
  get scene() { return scene; }, get S() { return S; }, get lv() { return lv; }, get li() { return li; }, cam,
  save: () => save, startLevel, startDaily, finish, showMap, showGarage, showTitle, togglePause,
  setAim: (x, y, spray) => { aim = [x, y]; spraying = !!spray; pointerType = 'touch'; },
  audio: { sfx, setBeds, startMusic, setMusic, setSfx, bedInfo },
};
