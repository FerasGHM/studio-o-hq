// Wrecking Crane: game flow, input, HUD and menus.
import R from '@dimforge/rapier2d-compat';
import { createSim, gearFrom, STEP } from './sim.js';
import { LEVELS, WORLDS, prepLevel, dailyLevel } from './levels.js';
import { drawFrame, fitCamera, toWorld, cam, followCam, invalidateStatic } from './render.js';
import { PAINTS, BALL_SKINS, backgroundTex } from './art.js';
import * as FX from './fx.js';
import { initAudio, sfx, setSfx, setMusic, startMusic, hardMute } from './audio.js';
import * as PF from './platform.js';

// ---------------- icons
const I = {
  star: '<svg viewBox="0 0 24 24"><path d="M12 2.5l2.9 6 6.6.8-4.9 4.5 1.3 6.5L12 17l-5.9 3.3 1.3-6.5L2.5 9.3l6.6-.8z"/></svg>',
  clock: '<svg viewBox="0 0 24 24"><path d="M12 3a9 9 0 110 18 9 9 0 010-18zm0 3a1.3 1.3 0 00-1.3 1.3V12c0 .4.2.8.5 1l3.2 2.4a1.3 1.3 0 101.6-2.1L13.3 11.4V7.3A1.3 1.3 0 0012 6z"/></svg>',
  pause: '<svg viewBox="0 0 24 24"><rect x="5" y="4" width="5" height="16" rx="1.5"/><rect x="14" y="4" width="5" height="16" rx="1.5"/></svg>',
  play: '<svg viewBox="0 0 24 24"><path d="M7 4.5v15a1 1 0 001.5.9l12-7.5a1 1 0 000-1.8l-12-7.5A1 1 0 007 4.5z"/></svg>',
  retry: '<svg viewBox="0 0 24 24"><path d="M12 4a8 8 0 107.7 10h-2.9A5.3 5.3 0 1112 6.7c1.4 0 2.7.6 3.6 1.5L13 11h7V4l-2.4 2.4A8 8 0 0012 4z"/></svg>',
  next: '<svg viewBox="0 0 24 24"><path d="M5 5.2v13.6a1 1 0 001.6.8l9-6.8a1 1 0 000-1.6l-9-6.8a1 1 0 00-1.6.8zM17 5h2.5v14H17z"/></svg>',
  grid: '<svg viewBox="0 0 24 24"><rect x="3" y="3" width="7.5" height="7.5" rx="2"/><rect x="13.5" y="3" width="7.5" height="7.5" rx="2"/><rect x="3" y="13.5" width="7.5" height="7.5" rx="2"/><rect x="13.5" y="13.5" width="7.5" height="7.5" rx="2"/></svg>',
  wrench: '<svg viewBox="0 0 24 24"><path d="M21 7.5a5.5 5.5 0 01-7.6 5.1l-6.5 6.6a2.2 2.2 0 01-3.1-3.1l6.6-6.5A5.5 5.5 0 0116.5 2l-3.3 3.3.8 3.9 3.9.8z"/></svg>',
  snd: '<svg viewBox="0 0 24 24"><path d="M4 9h4l5-4.5v15L8 15H4zM16 8.5a5 5 0 010 7l-1.4-1.4a3 3 0 000-4.2zM18.5 6a8.5 8.5 0 010 12l-1.4-1.4a6.5 6.5 0 000-9.2z"/></svg>',
  mus: '<svg viewBox="0 0 24 24"><path d="M9 4.5l11-2v13.2a3 3 0 11-2-2.8V6.6l-7 1.3v9.8a3 3 0 11-2-2.8z"/></svg>',
  home: '<svg viewBox="0 0 24 24"><path d="M12 3l9 8h-2.5v9h-5v-6h-3v6h-5v-9H3z"/></svg>',
  heart: '<svg viewBox="0 0 24 24"><path d="M12 21s-8.5-5.3-8.5-11.2A4.8 4.8 0 0112 7a4.8 4.8 0 018.5 2.8C20.5 15.7 12 21 12 21z"/></svg>',
  check: '<svg viewBox="0 0 24 24"><path d="M9.5 16.2l-4.2-4.2-1.8 1.8 6 6L21 8.3l-1.8-1.8z"/></svg>',
  film: '<svg viewBox="0 0 24 24"><path d="M4 5h16v14H4zm2 2v2h2V7zm10 0v2h2V7zM6 11v2h2v-2zm10 0v2h2v-2zM6 15v2h2v-2zm10 0v2h2v-2zm-6-5v4l3.5-2z"/></svg>',
  lock: '<svg viewBox="0 0 24 24"><path d="M7 10V7.5a5 5 0 0110 0V10h1.5v11h-13V10zm2.5 0h5V7.5a2.5 2.5 0 00-5 0z"/></svg>',
};

const UI_ICON = {
  ball: '<svg viewBox="0 0 48 48" style="width:1.3em;height:1.3em"><rect x="20" y="3" width="8" height="8" rx="2" fill="#3a3f4b" stroke="#2b2340" stroke-width="3"/><circle cx="24" cy="27" r="16" fill="#4b5160" stroke="#2b2340" stroke-width="3.5"/><ellipse cx="18" cy="21" rx="5" ry="3" fill="#fff" opacity=".55" transform="rotate(-35 18 21)"/></svg>',
  motor: '<svg viewBox="0 0 48 48" style="width:1.3em;height:1.3em"><path d="M4 14h40" stroke="#2b2340" stroke-width="4" stroke-linecap="round"/><rect x="13" y="17" width="24" height="13" rx="3" fill="#ffc531" stroke="#2b2340" stroke-width="3.5"/><circle cx="18" cy="15" r="4" fill="#3a3f4b" stroke="#2b2340" stroke-width="2.5"/><circle cx="32" cy="15" r="4" fill="#3a3f4b" stroke="#2b2340" stroke-width="2.5"/><path d="M25 30v12" stroke="#2b2340" stroke-width="3"/><path d="M3 22h7M5 28h6" stroke="#2b2340" stroke-width="3" stroke-linecap="round"/></svg>',
  time: '<svg viewBox="0 0 48 48" style="width:1.3em;height:1.3em"><rect x="19" y="3" width="10" height="6" rx="2" fill="#e8473a" stroke="#2b2340" stroke-width="3"/><circle cx="24" cy="27" r="16" fill="#fff" stroke="#2b2340" stroke-width="3.5"/><path d="M24 27V17M24 27l7 4" stroke="#2b2340" stroke-width="3.5" stroke-linecap="round"/><path d="M24 11a16 16 0 0 1 14 8L24 27z" fill="#ffc531" opacity=".7"/></svg>',
  payout: '<svg viewBox="0 0 48 48" style="width:1.3em;height:1.3em"><ellipse cx="24" cy="38" rx="15" ry="5" fill="#e09a12" stroke="#2b2340" stroke-width="3"/><path d="M9 38v-6M39 38v-6" stroke="#2b2340" stroke-width="3"/><ellipse cx="24" cy="31" rx="15" ry="5" fill="#ffc531" stroke="#2b2340" stroke-width="3"/><ellipse cx="24" cy="22" rx="15" ry="5" fill="#ffc531" stroke="#2b2340" stroke-width="3"/><ellipse cx="24" cy="13" rx="15" ry="5" fill="#ffe27a" stroke="#2b2340" stroke-width="3"/><path d="M9 13v9M39 13v9M9 22v9M39 22v9" stroke="#2b2340" stroke-width="3"/></svg>',
  hand: '<svg viewBox="0 0 48 48" style="width:1.4em;height:1.4em"><path d="M18 26V9a3.5 3.5 0 0 1 7 0v12l9 2a5 5 0 0 1 4 6l-2 10a6 6 0 0 1-6 5H22a6 6 0 0 1-5-3l-6-9a3.5 3.5 0 0 1 6-4z" fill="#fff" stroke="#2b2340" stroke-width="3.5" stroke-linejoin="round"/></svg>',
};

// ---------------- save
const DEF = { v: 1, levels: [], cash: 0, up: { ball: 0, motor: 0, time: 0, payout: 0 }, paint: 0, sfx: true, music: true, played: 0, daily: '' };
let save = Object.assign({}, DEF, { up: Object.assign({}, DEF.up) });
function persist() { PF.saveData(save); }
const starsTotal = () => save.levels.reduce((s, l) => s + ((l && l.stars) || 0), 0);
const unlocked = i => i === 0 || !!(save.levels[i - 1] && save.levels[i - 1].stars > 0);
const nextLevel = () => { for (let i = 0; i < LEVELS.length; i++) if (!(save.levels[i] && save.levels[i].stars > 0)) return i; return LEVELS.length - 1; };

export const UPGRADES = [
  { id: 'ball', name: 'Heavier Ball', icon: UI_ICON.ball, max: 5, cost: [300, 850, 1900, 3800, 7000], eff: t => `${['1', '1.2', '1.42', '1.68', '1.95', '2.25'][t]}x smashing power` },
  { id: 'motor', name: 'Turbo Trolley', icon: UI_ICON.motor, max: 5, cost: [250, 700, 1500, 3000, 5600], eff: t => `${(6 + t * 1.1).toFixed(1)} m/s trolley speed` },
  { id: 'time', name: 'Overtime', icon: UI_ICON.time, max: 4, cost: [400, 1100, 2400, 4600], eff: t => `+${t * 5}s on every contract` },
  { id: 'payout', name: 'Scrap Dealer', icon: UI_ICON.payout, max: 4, cost: [500, 1400, 3000, 5800], eff: t => `+${t * 15}% cash from rubble` },
];

// ---------------- state
const canvas = document.getElementById('game');
const g = canvas.getContext('2d');
const ui = document.getElementById('ui');
let W = 0, H = 0, DPR = 1, lowGfx = false;
let scene = 'boot', S = null, lv = null, li = 0, theme = 'day';
let timeLeft = 0, started = false, paused = false, ended = false, endAt = 0;
let hitstop = 0, slowmo = 0, slowK = 1, accum = 0;
let aim = null, keys = {}, pointerDown = false, pointerType = 'mouse';
let hudEl = null, firstHit = false, combo = { n: 0, t: 0 }, lastTick = 0, starsShown = 0, lastAdAt = performance.now(), demo = false, cheerUntil = 0, hitsDoneAt = 0, isDaily = false, frameAvg = 16;

function resize() {
  DPR = Math.min(lowGfx ? 1 : 2, window.devicePixelRatio || 1);
  W = innerWidth; H = innerHeight;
  canvas.width = Math.round(W * DPR); canvas.height = Math.round(H * DPR);
  canvas.style.width = W + 'px'; canvas.style.height = H + 'px';
  const portrait = H > W * 1.2;
  document.documentElement.style.setProperty('--u', (portrait ? Math.max(0.78, Math.min(1.1, W / 440)) : Math.max(0.62, Math.min(1.25, Math.min(W / 900, H / 520)))).toFixed(3));
  if (lv) fitCamera(lv, W, H, DPR);
}
addEventListener('resize', resize);

// ---------------- level lifecycle
function loadLevel(i, asDemo = false, def = null) {
  if (S) S.free();
  FX.clearFx();
  isDaily = !!def; li = def ? -1 : i; lv = prepLevel(def || LEVELS[i]); theme = WORLDS[lv.w].theme;
  const gear = gearFrom(save.up);
  S = createSim(R, lv, gear);
  invalidateStatic();
  timeLeft = lv.time + (save.up.time | 0) * 5;
  started = false; paused = false; ended = false; endAt = 0; firstHit = false; starsShown = 0;
  combo = { n: 0, t: 0 }; hitstop = 0; slowmo = 0; aim = null; demo = asDemo; hitsDoneAt = 0; cheerUntil = 0;
  fitCamera(lv, W, H, DPR);
  if (!asDemo) startMusic(lv.w);
}
function startLevel(i, def = null) {
  loadLevel(i, false, def);
  scene = 'game';
  PF.gameplayStart();
  showHud();
  const go = document.createElement('div'); go.className = 'go'; go.textContent = lv.tip || 'Wreck it!';
  hudEl.appendChild(go); setTimeout(() => go.remove(), 1200);
  sfx.go();
}

// ---------------- input
function setAimFromEvent(e) {
  const r = canvas.getBoundingClientRect();
  if (e.pointerType !== 'mouse' && drag && S) {
    // touch: relative drag, so the finger never has to cover the ball
    const k = (cam.follow ? 2 : 1.35) / cam.scale;
    aim = [drag.ax + (e.clientX - drag.sx) * k, drag.ay - (e.clientY - drag.sy) * k];
    return;
  }
  const [x, y] = toWorld(e.clientX - r.left, e.clientY - r.top);
  aim = [x, y];
}
let drag = null;
canvas.addEventListener('pointerdown', e => {
  pointerDown = true; pointerType = e.pointerType;
  if (e.pointerType !== 'mouse' && S) { const b = S.ball.body.translation(); drag = { sx: e.clientX, sy: e.clientY, ax: aim ? aim[0] : S.trolley.x, ay: aim ? aim[1] : b.y }; aim = [drag.ax, drag.ay]; }
  else setAimFromEvent(e);
  try { canvas.setPointerCapture(e.pointerId); } catch (_) { }
});
canvas.addEventListener('pointermove', e => { pointerType = e.pointerType; if (e.pointerType === 'mouse' || pointerDown) setAimFromEvent(e); });
const up = () => { pointerDown = false; drag = null; };
canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up);
canvas.addEventListener('contextmenu', e => e.preventDefault());
addEventListener('keydown', e => {
  if (['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown', ' '].includes(e.key)) e.preventDefault();
  keys[e.code] = true;
  if (scene === 'game' && (e.code === 'KeyP') && !ended) togglePause();
  if (scene === 'game' && e.code === 'KeyR' && !ended && !paused) isDaily ? startDaily() : startLevel(li);
});
addEventListener('keyup', e => { keys[e.code] = false; });
addEventListener('blur', () => { keys = {}; if (scene === 'game' && !ended && !paused && started) togglePause(); });

function applyInput() {
  const kx = (keys.ArrowRight || keys.KeyD ? 1 : 0) - (keys.ArrowLeft || keys.KeyA ? 1 : 0);
  const kl = (keys.ArrowDown || keys.KeyS ? 1 : 0) - (keys.ArrowUp || keys.KeyW ? 1 : 0);
  if (kx || kl) { S.ctl.tx = null; S.ctl.tl = null; S.ctl.kx = kx; S.ctl.kl = kl; aim = null; return true; }
  S.ctl.kx = 0; S.ctl.kl = 0;
  if (aim) {
    S.ctl.tx = aim[0];
    S.ctl.tl = Math.max(S.minLen, Math.min(S.maxLen, lv.jibY - aim[1]));
    return true;
  }
  S.ctl.tx = S.trolley.x; S.ctl.tl = S.trolley.len;
  return false;
}

// ---------------- events from the simulation
function handleEvents() {
  for (const e of S.events) {
    switch (e.type) {
      case 'ballHit': {
        const k = Math.min(1, e.v / 14);
        FX.addTrauma(0.12 + k * 0.4);
        if (e.v > 8) { hitstop = Math.max(hitstop, 0.035 + k * 0.04); FX.shake.zoom = Math.max(FX.shake.zoom, 0.015 * k); }
        FX.debris(e.x, e.y, e.mat, 3 + (k * 8 | 0), 3 + k * 6);
        if (e.mat === 's') FX.sparks(e.x, e.y, 10);
        FX.dust(e.x, e.y, e.mat, 2 + (k * 3 | 0), 0.8);
        sfx.ballHit(e.mat, e.v);
        if (!firstHit) { firstHit = true; const h = hudEl && hudEl.querySelector('.hint'); if (h) h.remove(); }
        break;
      }
      case 'ballGround': FX.groundDust(e.x, 6, 0.9); FX.addTrauma(0.1); sfx.ballHit('r', e.v * 0.6); break;
      case 'hit': if (e.source !== 'ball' && e.power > 0.2) FX.debris(e.x, e.y, e.mat, 2, 3); break;
      case 'break':
        FX.debris(e.x, e.y, e.mat, e.mat === 'g' ? 16 : 9, 5, e.vx, e.vy);
        FX.dust(e.x, e.y, e.mat, e.mat === 'g' ? 1 : 3, 1.1);
        sfx.breakBlock(e.mat);
        FX.addTrauma(0.08);
        break;
      case 'dust': FX.dust(e.x, e.y, e.mat, e.n, 0.9); break;
      case 'land': if (e.kind !== 'chunk' || e.v > 9) { FX.groundDust(e.x, e.kind === 'chunk' ? 2 : 5, e.kind === 'chunk' ? 0.6 : 1.2); sfx.land(e.mat, e.v); if (e.kind !== 'chunk') FX.addTrauma(0.06); } break;
      case 'explode': FX.explosion(e.x, e.y, e.r); FX.addTrauma(0.75); slowmo = 0.35; slowK = 0.35; FX.shake.zoom = 0.04; sfx.explode(); break;
      case 'cash': {
        FX.cash(e.x, e.y + 0.6, e.cash); sfx.cash();
        if (S.t - combo.t < 0.9) combo.n++; else combo.n = 1;
        combo.t = S.t;
        if (combo.n === 5 || combo.n === 10 || combo.n === 20) {
          const word = combo.n >= 20 ? 'MEGA COLLAPSE!' : combo.n >= 10 ? 'COLLAPSE!' : 'Nice chain!';
          FX.label(e.x, e.y + 2, word, combo.n >= 10 ? '#ffc531' : '#ffffff', combo.n >= 10 ? 1.3 : 1);
          sfx.collapse(combo.n >= 10); cheerUntil = performance.now() / 1000 + 1.6;
          const bonus = combo.n * 3; S.stats.cash += bonus;
        }
        break;
      }
      case 'target': FX.label(e.x, e.y + 1.2, e.left ? 'Target down!' : 'All targets down!', '#ffc531', e.left ? 0.8 : 1.1); sfx.target(); FX.addTrauma(0.15); break;
      case 'swing':
        if (lv.hits) { updateHits(); if (S.hits >= lv.hits && !hitsDoneAt) { hitsDoneAt = performance.now(); FX.label(S.ball.body.translation().x, lv.topY + 2, 'Last swing!', '#ffffff', 1); } }
        break;
      case 'protectHit': FX.label(e.x, e.y + 1.5, 'Careful!', '#ff7d6e', 0.8); sfx.protect(); break;
      case 'protectDown': FX.label(e.x, e.y + 1.5, 'Neighbour hit!', '#ff7d6e', 0.9); sfx.protect(); FX.addTrauma(0.2); break;
    }
  }
  S.events.length = 0;
}

// ---------------- loop
let lastT = performance.now();
function frame(now) {
  requestAnimationFrame(frame);
  let dt = Math.min(0.1, (now - lastT) / 1000); lastT = now;
  if (S && (scene === 'game' || scene === 'title' || scene === 'end') && !paused) {
    let simDt = dt;
    if (hitstop > 0) { hitstop -= dt; simDt = 0; }
    if (slowmo > 0) { slowmo -= dt; simDt *= slowK; }
    if (scene === 'game' && !ended) {
      const moved = applyInput();
      if (moved && !started && (aim || keys)) started = true;
      if (started) {
        if (timeLeft < 5.5 && Math.ceil(timeLeft) !== lastTick && timeLeft > 0) { lastTick = Math.ceil(timeLeft); sfx.tick(); }
        if (timeLeft <= 0) { timeLeft = 0; finish('time'); }
      }
      if (hitsDoneAt && performance.now() - hitsDoneAt > 2600) finish('hits');
      if (S.pct() >= 1 && targetsOk() && !endAt) { endAt = S.t + 1.3; cheerUntil = performance.now() / 1000 + 2.5; FX.label((lv.targetMinX + lv.targetMaxX) / 2, lv.topY + 2, 'FLATTENED!', '#ffc531', 1.4); }
      if (endAt && S.t >= endAt) finish('clear');
      if (S.stats.protHits >= 3) finish('prot');
    } else if (scene === 'title') demoInput(now / 1000);
    accum += simDt;
    let n = 0;
    // at most 3 physics steps per frame: a slow device slows the action slightly instead of stalling in a catch-up spiral
    while (accum >= STEP && n < 3) { S.step(); accum -= STEP; n++; }
    if (n === 3) accum = Math.min(accum, STEP);
    // the contract clock runs on simulated time, so a slow device never loses seconds to slowed physics
    if (scene === 'game' && started && !ended && !paused) timeLeft -= n * STEP;
    if (lowGfx) S.maxChunks = 70;
    handleEvents();
    // swing whoosh
    const v = S.ball.body.linvel(), sp = Math.hypot(v.x, v.y);
    if (sp > 10 && scene === 'game') sfx.whoosh(sp);
    if (Math.abs(S.trolley.lv) > 2 && scene === 'game') sfx.winch();
    FX.updateFx(dt * (slowmo > 0 ? slowK : 1));
    if (scene === 'game') updateHud();
  }
  frameAvg = frameAvg * 0.95 + dt * 1000 * 0.05;
  FX.quality.k = frameAvg > 24 ? 0.5 : frameAvg > 19 ? 0.75 : 1;
  // sustained slow frames on a low-end device: drop to 1x pixel density once
  if (!lowGfx && frameAvg > 26 && now > 8000) { lowGfx = true; resize(); }
  if (lv && cam.follow && S) followCam(S.trolley.x, dt);
  if (lv) drawFrame(g, S, lv, theme, { paint: save.paint, ballSkin: save.up.ball | 0, alpha: paused ? 1 : Math.min(1, accum / STEP), time: now / 1000, cheer: cheerUntil, aim: scene === 'game' && aim && pointerType === 'mouse' && !ended ? aim : null });
}
function demoInput(t) {
  // title screen: the crane swings lazily over the site
  const x0 = lv.targetMinX - 3, x1 = lv.targetMaxX + 1;
  S.ctl.tx = x0 + (x1 - x0) * (0.5 + 0.5 * Math.sin(t * 0.6));
  S.ctl.tl = Math.min(S.maxLen, lv.jibY - lv.topY - 1.2);
}

const targetsOk = () => !lv.targets || S.stats.targetsDone >= S.stats.targets;
function updateHits() {
  const el = hudEl && hudEl.querySelector('.hits'); if (!el) return;
  const left = Math.max(0, lv.hits - S.hits);
  el.querySelector('b').textContent = left;
  el.classList.toggle('low', left <= 2);
}
// ---------------- HUD
function showHud() {
  ui.innerHTML = '';
  hudEl = document.createElement('div'); hudEl.className = 'hud';
  const w = WORLDS[lv.w];
  const ticks = lv.stars.map((s, i) => `<span class="tick" data-i="${i}" style="left:${s}%">${I.star}</span>`).join('');
  const prot = lv.buildings.some(b => b.protect) ? `<div class="prot">${[0, 1, 2].map(i => `<span class="h" data-i="${i}">${I.heart}</span>`).join('')}<small>Neighbours</small></div>` : '';
  hudEl.innerHTML = `
    <div class="hud-l">
      <div class="lvl"><span class="badge">${isDaily ? 'Daily' : `${lv.w + 1}-${(li % 10) + 1}`}</span><span class="lname">${lv.name}</span></div>
      <div class="meter"><div class="fill"></div><div class="pct">0%</div>${ticks}</div>
      ${prot}
      ${lv.hits ? `<div class="chip hits"><span class="bi"></span><b>${lv.hits}</b><small>swings left</small></div>` : ''}
      ${lv.targets ? `<div class="chip tg"><span class="ti"></span><b>0/${lv.targets}</b><small>targets</small></div>` : ''}
    </div>
    <div class="hud-r">
      <div class="timer">${I.clock}<span>0</span></div>
      <button class="ibtn" aria-label="Pause">${I.pause}</button>
    </div>
    ${li === 0 && !(save.levels[0] && save.levels[0].stars) ? `<div class="hint"><span class="hand">${UI_ICON.hand}</span>${matchMedia('(pointer:coarse)').matches ? 'Drag left and right to swing' : 'Move the mouse to swing'}</div>` : ''}`;
  ui.appendChild(hudEl);
  lastPct = lastSec = lastProt = -1;
  hudEl.querySelector('[aria-label=Pause]').onclick = () => { sfx.ui(); togglePause(); };
  void w;
}
let lastPct = -1, lastSec = -1, lastProt = -1;
function updateHud() {
  if (!hudEl) return;
  const p = Math.floor(S.pct() * 100);
  if (p !== lastPct) {
    lastPct = p;
    hudEl.querySelector('.fill').style.width = p + '%';
    hudEl.querySelector('.pct').textContent = p + '%';
    lv.stars.forEach((s, i) => { const t = hudEl.querySelector(`.tick[data-i="${i}"]`); if (p >= s && !t.classList.contains('got')) { t.classList.add('got'); sfx.star(i); } });
    const got = lv.stars.filter(s => p >= s).length;
    const tg = hudEl.querySelector('.tg b'); if (tg) tg.textContent = `${S.stats.targetsDone}/${S.stats.targets}`;
    if (tg) tg.parentNode.classList.toggle('ok', targetsOk());
    if (got >= 1 && targetsOk() && !hudEl.querySelector('.done-btn') && !ended) {
      const b = document.createElement('button'); b.className = 'btn green done-btn'; b.innerHTML = `${I.check}Done`;
      b.onclick = () => { sfx.ui(); finish('done'); };
      hudEl.appendChild(b);
    }
  }
  const sec = Math.ceil(timeLeft);
  if (sec !== lastSec) { lastSec = sec; const t = hudEl.querySelector('.timer'); t.querySelector('span').textContent = sec; t.classList.toggle('low', sec <= 5 && started); }
  if (S.stats.protHits !== lastProt) { lastProt = S.stats.protHits; hudEl.querySelectorAll('.prot .h').forEach((h, i) => h.classList.toggle('lost', i >= 3 - S.stats.protHits)); }
}

// ---------------- pause / results
function togglePause() {
  if (ended) return;
  paused = !paused;
  if (paused) {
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
function finish(why) {
  if (ended) return;
  ended = true;
  PF.gameplayStop();
  const done = hudEl && hudEl.querySelector('.done-btn'); if (done) done.remove();
  // let the rubble settle a moment before the card
  setTimeout(() => results(why), why === 'clear' ? 300 : 1100);
}
function results(why) {
  const pct = Math.floor(S.pct() * 100);
  const failProt = why === 'prot', failTargets = !targetsOk();
  const stars = failProt || failTargets ? 0 : lv.stars.filter(s => pct >= s).length;
  const base = S.stats.cash;
  const starBonus = stars * (20 + lv.w * 20) * (isDaily ? 3 : 1);
  const timeBonus = why === 'clear' ? Math.round(timeLeft * 2) : 0;
  const total = stars ? base + starBonus + timeBonus : Math.round(base * 0.5);
  const prev = isDaily ? { stars: 0, best: 0 } : save.levels[li] || { stars: 0, best: 0 };
  if (!isDaily) save.levels[li] = { stars: Math.max(prev.stars, stars), best: Math.max(prev.best, pct) };
  else if (stars && save.daily !== today()) { const y = new Date(Date.now() - 864e5).toISOString().slice(0, 10); save.streak = save.daily === y ? (save.streak | 0) + 1 : 1; save.daily = today(); }
  save.cash += total; save.played++;
  persist();
  scene = 'end';
  const firstClear = stars > 0 && !prev.stars;
  const title = failProt ? 'Contract voided' : failTargets ? 'Targets missed' : stars === 3 ? 'Perfect wreck!' : stars ? 'Demolished!' : "Time's up!";
  const sub = failProt ? 'You wrecked the neighbours' : failTargets ? 'Knock down every marked block' : stars ? (isDaily ? `Daily bonus paid${save.streak > 1 ? ` · ${save.streak} day streak` : ''}. New one tomorrow!` : '') : `Reach ${lv.stars[0]}% to pass`;
  const canNext = !isDaily && li < LEVELS.length - 1 && unlocked(li + 1);
  const affordable = UPGRADES.some(u => (save.up[u.id] | 0) < tierCap(u) && save.cash >= u.cost[save.up[u.id] | 0]);
  const o = overlay(`<div class="card">
    <h2 class="${stars ? '' : 'bad'}">${title}</h2>
    <div class="bigstars">${[0, 1, 2].map(i => `<span class="bstar ${i < stars ? 'got' : ''}" style="animation-delay:${0.25 + i * 0.28}s">${I.star}</span>`).join('')}</div>
    ${sub ? `<div class="sub">${sub}</div>` : ''}
    <div class="stats"><span>Demolished</span><span>${pct}%</span>
      <span>Rubble cash</span><span>$${stars ? base : Math.round(base * 0.5)}</span>
      ${stars ? `<span>Star bonus</span><span>$${starBonus}</span>` : ''}
      ${timeBonus ? `<span>Time bonus</span><span>$${timeBonus}</span>` : ''}
      <span class="tot">Total</span><span class="tot">$<b class="count">0</b></span></div>
    <div class="row">
      <button class="btn" data-a="retry">${I.retry}Retry</button>
      <button class="btn ${affordable ? 'primary' : ''}" data-a="garage">${I.wrench}Garage</button>
      ${stars && canNext ? `<button class="btn green big" data-a="next">${I.next}Next</button>` : ''}
    </div>
    ${PF.adsAvailable() && total > 0 ? `<button class="btn" data-a="double">${I.film}Watch ad: +$${total}</button>` : ''}
    <div class="row"><button class="ibtn" data-a="levels" aria-label="Levels">${I.grid}</button><div class="money"><span class="coin"></span><span class="bal">$${save.cash}</span></div></div>
  </div>`, 'clear');
  // count-up and stars
  const cnt = o.querySelector('.count'); let c0 = performance.now();
  const tick = () => { const k = Math.min(1, (performance.now() - c0) / 900); cnt.textContent = Math.round(total * (1 - Math.pow(1 - k, 3))); if (k < 1) requestAnimationFrame(tick); };
  tick();
  for (let i = 0; i < stars; i++) setTimeout(() => sfx.star(i), 250 + i * 280);
  if (stars) { sfx.win(); PF.happytime(); } else sfx.lose();
  if (firstClear && li === LEVELS.length - 1) toast('Every contract complete!');
  o.querySelector('[data-a=retry]').onclick = () => { sfx.ui(); o.remove(); afterBreak(() => isDaily ? startDaily() : startLevel(li)); };
  o.querySelector('[data-a=garage]').onclick = () => { sfx.ui(); showGarage(() => isDaily ? showTitle() : startLevel(stars && canNext ? li + 1 : li)); };
  o.querySelector('[data-a=levels]').onclick = () => { sfx.ui(); showMap(isDaily ? null : lv.w); };
  const nx = o.querySelector('[data-a=next]'); if (nx) nx.onclick = () => { sfx.ui(); o.remove(); afterBreak(() => startLevel(li + 1)); };
  const db = o.querySelector('[data-a=double]');
  if (db) db.onclick = async () => {
    db.disabled = true;
    const ok = await PF.rewardedAd(() => hardMute(true), () => hardMute(false));
    if (ok) { save.cash += total; persist(); o.querySelector('.bal').textContent = '$' + save.cash; db.remove(); sfx.buy(); } else db.disabled = false;
  };
}
// midgame ad at a natural break: at most every third contract
async function afterBreak(fn) {
  // midgame ads at most every 3 minutes, only between contracts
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
    <div class="logo"><div class="l1">WRECKING</div><div class="stripe"></div><div class="l2">CRANE</div></div>
    <div class="row" style="margin-top:calc(18px*var(--u))"><button class="btn primary big" data-a="play">${I.play}${save.played ? 'Continue' : 'Play'}</button></div>
    <div class="row"><button class="btn" data-a="levels">${I.grid}Levels</button><button class="btn" data-a="garage">${I.wrench}Garage</button>${save.played ? `<button class="btn ${save.daily === today() ? '' : 'primary'} daily" data-a="daily">${I.star}${save.daily === today() ? `Daily done${save.streak > 1 ? ` · ${save.streak} day streak` : ''}` : 'Daily x3'}</button>` : ''}</div>
    <div class="tbar">${soundBtns()}</div>
    ${save.cash ? `<div class="tbar l"><div class="money"><span class="coin"></span>$${save.cash}</div></div>` : ''}`, 'title');
  o.querySelector('[data-a=play]').onclick = () => { sfx.ui(); startLevel(nextLevel()); };
  o.querySelector('[data-a=levels]').onclick = () => { sfx.ui(); showMap(); };
  o.querySelector('[data-a=garage]').onclick = () => { sfx.ui(); showGarage(); };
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
      ${open ? `<img class="th" alt="" src="${thumb(L)}">` : ''}<span class="num">${open ? (i % 10) + 1 : ''}</span>${open ? '' : `<span style="font-size:1.4em">${I.lock}</span>`}
      <span class="ns">${[0, 1, 2].map(k => `<span class="${k < st ? 'got' : ''}">${I.star}</span>`).join('')}</span></button>`;
  }).join('');
  const o = overlay(`
    <div class="head"><button class="ibtn" data-a="home" aria-label="Home">${I.home}</button><h1>Contracts</h1>
      <div class="money"><span class="coin"></span>$${save.cash}</div></div>
    <div class="tabs">${WORLDS.map((w, i) => `<button class="tab ${i === world ? 'on' : ''} ${worldOpen(i) ? '' : 'locked'}" data-w="${i}">
      <div class="tname">${w.name}</div><div class="tsub">${worldOpen(i) ? `${I.star}${worldStars(i)}/${LEVELS.filter(L => L.w === i).length * 3}` : `${I.lock} Locked`}</div></button>`).join('')}</div>
    <div class="grid">${nodes}</div>
    <div class="row"><button class="btn primary" data-a="garage">${I.wrench}Garage</button></div>`, 'page');
  o.style.background = `url(${panorama(world)}) center bottom / cover no-repeat, #5cc2f2`;
  o.querySelector('[data-a=home]').onclick = () => { sfx.ui(); showTitle(); };
  o.querySelector('[data-a=garage]').onclick = () => { sfx.ui(); showGarage(() => showMap(world)); };
  o.querySelectorAll('.tab').forEach(t => t.onclick = () => { sfx.ui(); if (!t.classList.contains('locked')) showMap(+t.dataset.w); else toast('Finish the last district first'); });
  o.querySelectorAll('.node:not(.locked)').forEach(n => n.onclick = () => { sfx.ui(); startLevel(+n.dataset.i); });
}
// the map sits on a painted skyline of the district being browsed
const panos = {};
function panorama(w) {
  if (panos[w]) return panos[w];
  const c = backgroundTex(WORLDS[w].theme, 1280, 720, 640, 11 + w * 7);
  const g = c.getContext('2d');
  g.fillStyle = ({ day: '#6cbf4a', golden: '#a87c55', harbor: '#8b939c', night: '#3b3f55' })[WORLDS[w].theme] || '#6cbf4a';
  g.fillRect(0, 640, 1280, 80);
  g.fillStyle = 'rgba(0,0,0,0.18)'; g.fillRect(0, 640, 1280, 6);
  return (panos[w] = c.toDataURL('image/jpeg', 0.82));
}
// upgrade tiers open up district by district, so gear keeps pace with the contracts
const districtsOpen = () => WORLDS.filter((w, i) => { const k = LEVELS.findIndex(L => L.w === i); return k >= 0 && unlocked(k); }).length;
const tierCap = u => Math.min(u.max, districtsOpen() + (u.max === 5 && districtsOpen() >= 4 ? 1 : 0));
// level thumbnails: a silhouette of the contract's buildings in its district colours
const thumbs = {};
const TH_COL = { w: '#e8c99a', b: '#c8553d', c: '#b9bdc6', g: '#7fc0ea', s: '#2f7f8f', x: '#e0473c' };
function thumb(L) {
  if (thumbs[L.name]) return thumbs[L.name];
  const lvp = prepLevel(L), c = document.createElement('canvas'); c.width = 240; c.height = 144;
  const g2 = c.getContext('2d'); g2.scale(2, 2);
  const sky = { day: ['#6cc6f2', '#d6f3ff'], golden: ['#ff9a6a', '#ffe2a8'], harbor: ['#7fb2c2', '#e3f0ea'], night: ['#1b2050', '#5a3f7f'] }[WORLDS[L.w].theme];
  const gr = g2.createLinearGradient(0, 0, 0, 72); gr.addColorStop(0, sky[0]); gr.addColorStop(1, sky[1]); g2.fillStyle = gr; g2.fillRect(0, 0, 120, 72);
  const x0 = lvp.minX + 6, x1 = lvp.maxX - 6, top = lvp.allTop + 0.8;
  const k = Math.min(112 / (x1 - x0), 60 / top), ox = 60 - (x0 + x1) / 2 * k, gy = 66;
  g2.fillStyle = '#4f9a36'; if (L.w > 1) g2.fillStyle = L.w === 2 ? '#7c8588' : '#2b2d3f'; g2.fillRect(0, gy, 120, 6);
  for (const b of lvp.buildings) {
    const n = b.rows.length;
    b.rows.forEach((row, ri) => [...row].forEach((ch, ci) => {
      const m = ch.toLowerCase(); if (!TH_COL[m]) return;
      g2.fillStyle = b.protect ? '#7cc76a' : ch !== m ? '#e8473a' : TH_COL[m];
      g2.fillRect(ox + (b.x + ci * 2) * k + 0.5, gy - (n - ri) * 2.4 * k + 0.5, 2 * k - 1, 2.4 * k - 1);
    }));
    if (b.roof === 'gable') { const w = b.rows[0].length * 2; g2.fillStyle = b.protect ? '#4c9f5a' : '#d4533b'; g2.beginPath(); g2.moveTo(ox + b.x * k, gy - n * 2.4 * k); g2.lineTo(ox + (b.x + w / 2) * k, gy - (n * 2.4 + 1.7) * k); g2.lineTo(ox + (b.x + w) * k, gy - n * 2.4 * k); g2.fill(); }
  }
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
        return `<div class="up"><div class="ic">${u.icon}</div><div><div class="nm">${u.name}</div><div class="ef">${max ? u.eff(t) : `${u.eff(t)} <span class="nx">→ ${u.eff(t + 1).split(' ')[0]}</span>`}</div></div>
          <button class="btn ${!max && !capped && save.cash >= cost ? 'primary' : ''}" data-u="${u.id}" ${max || capped || save.cash < cost ? 'disabled' : ''}>${max ? 'MAX' : capped ? `${I.lock}<small style="font-size:.7em">${WORLDS[Math.min(3, districtsOpen())].name}</small>` : `<span class="coin"></span>${cost}`}</button>
          <div class="pips" style="grid-column:2">${Array.from({ length: u.max }, (_, k) => `<span class="pip ${k < t ? 'on' : ''}"></span>`).join('')}</div></div>`;
      }).join('')}</div>
      <div class="sect">Crane paint</div>
      <div class="paints">${PAINTS.map((p, i) => `<button class="paint ${save.paint === i ? 'on' : ''} ${st >= p.stars ? '' : 'locked'}" data-p="${i}">
        <span class="sw" style="background:linear-gradient(135deg,${p.a} 50%,${p.b} 50%)">${st >= p.stars ? (save.paint === i ? I.check : '') : `<span class="lk">${I.lock}</span>`}</span>
        <span>${st >= p.stars ? p.name : `${p.stars}★`}</span></button>`).join('')}</div>
      <div class="sub" style="margin-top:4px">Ball: ${BALL_SKINS[save.up.ball | 0].name} · Stars: ${st}</div>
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
function toast(s) {
  if (!toastEl) { toastEl = document.createElement('div'); toastEl.className = 'toast'; document.body.appendChild(toastEl); }
  toastEl.textContent = s; toastEl.classList.add('on'); clearTimeout(toastT); toastT = setTimeout(() => toastEl.classList.remove('on'), 1800);
}

// ---------------- boot
async function boot() {
  resize();
  PF.loadingStart();
  await PF.initPlatform();
  const d = PF.loadData();
  if (d && d.v === 1) save = Object.assign({}, DEF, d, { up: Object.assign({}, DEF.up, d.up || {}) });
  if (PF.sdkMuted()) save.sfx = save.music = false;
  PF.onSettings(s => { if (s && 'muteAudio' in s) { setSfx(!s.muteAudio && save.sfx); setMusic(!s.muteAudio && save.music); } });
  initAudio({ sfx: save.sfx, music: save.music });
  await R.init();
  try { await document.fonts.load('20px "Lilita One"'); } catch (e) { }
  PF.loadingStop();
  const b = document.getElementById('boot'); b.style.opacity = 0; setTimeout(() => b.remove(), 300);
  // first visit lands straight in level 1; returning players see the title
  if (!save.played) startLevel(0); else showTitle();
  requestAnimationFrame(frame);
}
boot();

// test hooks: only for local builds and automated tests, never on a portal
if (location.protocol === 'file:' || /[?&]e2e/.test(location.search)) window.__cam = cam;
if (location.protocol === 'file:' || /[?&]e2e/.test(location.search)) window.__game = {
  get scene() { return scene; }, get S() { return S; }, get lv() { return lv; }, get li() { return li; },
  save: () => save, startLevel, startDaily, finish, showMap, showGarage, showTitle, get timeLeft() { return timeLeft; }, set timeLeft(v) { timeLeft = v; },
  setAim: (x, y) => { aim = [x, y]; pointerType = 'touch'; },
};
