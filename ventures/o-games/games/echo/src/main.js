// Echo: game shell. States, input, loop, screens, save, platform.
import { LEVELS, WORLDS, dailyLevel } from './levels.js';
import { newRun, start, step, ping, revive, progress, DT } from './sim.js';
import { STEP, idxOf } from './cave.js';
import { initRenderer, resize, setRun, draw, camOf, toScreen, toWorldAcross, drawTitleBackdrop, V } from './render.js';
import { makeFx } from './fx.js';
import { SKINS, drawBat, withA } from './art.js';
import * as A from './audio.js';
import * as P from './platform.js';

const $ = (s, r = document) => r.querySelector(s);
const ui = $('#ui'), canvas = $('#game');
const E2E = location.search.includes('e2e');
if (location.search.includes('lite')) V.lite = true;
const PROF = location.search.match(/off=([a-z,]+)/); window.__off = PROF ? PROF[1].split(',') : [];
const IC = {
  pause: '<svg viewBox="0 0 24 24"><rect x="6" y="5" width="4" height="14" rx="1.5"/><rect x="14" y="5" width="4" height="14" rx="1.5"/></svg>',
  play: '<svg viewBox="0 0 24 24"><path d="M8 5.5v13a1 1 0 0 0 1.5.9l10-6.5a1 1 0 0 0 0-1.7l-10-6.5A1 1 0 0 0 8 5.5z"/></svg>',
  retry: '<svg viewBox="0 0 24 24"><path d="M12 5a7 7 0 1 1-6.6 4.7l1.9.6A5 5 0 1 0 12 7v3L7.5 6 12 2z"/></svg>',
  map: '<svg viewBox="0 0 24 24"><path d="M4 6l5-2 6 2 5-2v14l-5 2-6-2-5 2zM9 6v12m6-10v12" stroke="currentColor" stroke-width="2" fill="none" stroke-linejoin="round"/></svg>',
  sfx: '<svg viewBox="0 0 24 24"><path d="M4 9h4l5-4v14l-5-4H4z"/><path d="M16 8.5a5 5 0 0 1 0 7M18.5 6a8.5 8.5 0 0 1 0 12" stroke="currentColor" stroke-width="2" fill="none" stroke-linecap="round"/></svg>',
  music: '<svg viewBox="0 0 24 24"><path d="M9 17.5V6l11-2.5v11.5"/><circle cx="6.5" cy="17.5" r="2.8"/><circle cx="17.5" cy="15" r="2.8"/><path d="M9 6l11-2.5v3L9 9z"/></svg>',
  star: '<svg viewBox="0 0 24 24"><path d="M12 2.8l2.8 5.9 6.4.8-4.7 4.4 1.2 6.4L12 17.2l-5.7 3.1 1.2-6.4-4.7-4.4 6.4-.8z"/></svg>',
  lock: '<svg viewBox="0 0 24 24"><path d="M7 10V8a5 5 0 0 1 10 0v2h1v11H6V10zm2 0h6V8a3 3 0 0 0-6 0z"/></svg>',
  left: '<svg viewBox="0 0 24 24"><path d="M15 5l-7 7 7 7" stroke="currentColor" stroke-width="2.6" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>',
  right: '<svg viewBox="0 0 24 24"><path d="M9 5l7 7-7 7" stroke="currentColor" stroke-width="2.6" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>',
  back: '<svg viewBox="0 0 24 24"><path d="M10 6l-6 6 6 6M4 12h16" stroke="currentColor" stroke-width="2.6" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg>',
  bat: '<svg viewBox="0 0 24 24"><path d="M12 8c1 0 1.6-1.6 2-3 .3 1.3.3 2.4 0 3.4 2.2-.4 5-2.2 8-1.4-2 1-2.6 3.6-2.6 3.6s-1.6-1-3.4 0c-.4 1.6-1.4 3-2.2 4.4-.6 1-1 2-1.8 3-.8-1-1.2-2-1.8-3-.8-1.4-1.8-2.8-2.2-4.4-1.8-1-3.4 0-3.4 0S4 8 2 7c3-.8 5.8 1 8 1.4-.3-1-.3-2.1 0-3.4.4 1.4 1 3 2 3z"/></svg>',
  moon: '<svg viewBox="0 0 24 24"><path d="M15 3a9 9 0 1 0 6 15.5A8 8 0 0 1 15 3z"/></svg>',
};

// ---------- save ----------
const fresh = () => ({ v: 1, lv: {}, skin: 'pip', sfx: true, music: true, daily: null, hints: {}, plays: 0 });
let save = Object.assign(fresh(), (E2E ? null : P.loadData()) || {});
const persist = () => { if (!E2E) P.saveData(save); };
const rec = id => save.lv[id] || (save.lv[id] = { best: 0, s: [0, 0, 0] });
const starsOf = id => (save.lv[id] ? save.lv[id].s.reduce((a, b) => a + b, 0) : 0);
const totalStars = () => LEVELS.reduce((a, L) => a + starsOf(L.id), 0);
const cleared = id => save.lv[id] && save.lv[id].best >= 100;
const worldOpen = w => w === 0 || cleared(`${w}-10`);
const levelOpen = L => worldOpen(L.w) && (L.i === 0 || cleared(`${L.w + 1}-${L.i}`));
const nextLevel = () => LEVELS.find(L => levelOpen(L) && !cleared(L.id)) || LEVELS[LEVELS.length - 1];
const skinObj = () => SKINS.find(s => s.id === save.skin && totalStars() >= s.stars) || SKINS[0];
let touchUI = matchMedia('(pointer:coarse)').matches; // set from the SDK device type once the SDK is up (boot)
const parOf = (L, S) => L.par || Math.ceil(S.cave.len / (L.speed * 2.1));

// ---------- state ----------
let state = 'boot', S = null, L = null, fx = makeFx(), world = WORLDS[0], skin = SKINS[0];
let acc = 0, last = performance.now(), deadAt = 0, wonAt = 0, attempts = 0, lastAd = performance.now(), levelsSinceAd = 0;
let target = 270, axis = 0, keyUp = false, keyDn = false, mouseMode = false, inputMode = 'none';
let adBusy = false, toastEl = null;
let lastFlap = 0, emptyShown = false, mapWorld = 0, titleT = 0, hudBump = 0, emptyShake = 0;

function setVars() {
  const u = Math.max(0.72, Math.min(1.35, Math.min(innerWidth / 760, innerHeight / 560)));
  document.documentElement.style.setProperty('--u', u.toFixed(3));
  document.documentElement.style.setProperty('--son', skin.sonar || world.sonar);
  document.documentElement.style.setProperty('--acc', world.accent);
}
function clearUI() { ui.innerHTML = ''; }
function toast(t) { if (toastEl) toastEl.remove(); toastEl = el(`<div class="toast">${t}</div>`); document.body.appendChild(toastEl); const me = toastEl; setTimeout(() => { me.classList.add('out'); setTimeout(() => me.remove(), 400); }, 2200); }
// A natural break that may show a midgame ad: the card stays up with every button inert until the ad ends or errors,
// so a double click, double tap or key can't start play under the ad.
async function breakTo(o, fn) {
  if (adBusy) return; adBusy = true;
  if (o) { o.querySelectorAll('button').forEach(b => { b.disabled = true; }); o.classList.add('busy'); }
  try { await maybeAd(); } finally { adBusy = false; }
  fn();
}
function el(html) { const d = document.createElement('div'); d.innerHTML = html.trim(); return d.firstChild; }
function on(root, sel, fn) { const n = root.querySelector(sel); if (n) n.addEventListener('click', e => { e.stopPropagation(); if (adBusy || n.disabled) return; A.unlock(); A.ui(); fn(e); }); }

// ---------- screens ----------
function showTitle() {
  state = 'title'; document.body.classList.add('menu'); P.gameplayStop(); clearUI();
  world = WORLDS[Math.min(3, nextLevel().w)]; skin = skinObj(); setVars();
  const nx = nextLevel(), first = !save.lv['1-1'];
  const d = dailyLevel(), dd = save.daily && save.daily.key === d.key ? save.daily : null;
  const o = el(`<div class="overlay title">
    <div class="logo disp">ECHO<span class="pip">PIP</span></div>
    <div class="tag">The cave is dark. Your voice is the light.</div>
    <div class="stack">
      <button class="btn main" id="play">${IC.play}${first ? 'Play' : `Play ${nx.id}`}</button>
      <div class="row"><button class="btn small" id="caves">${IC.map}Caves</button><button class="btn small" id="daily">${IC.moon}Daily${dd ? ` ${dd.best}%` : ''}</button><button class="btn small" id="bats">${IC.bat}Bats</button></div>
    </div>
    <div class="toggles">${toggles()}</div>
  </div>`);
  ui.appendChild(o);
  on(o, '#play', () => playLevel(nx));
  on(o, '#caves', () => showMap(nx.w));
  on(o, '#daily', () => playLevel(dailyLevel()));
  on(o, '#bats', showBats);
  wireToggles(o);
}
function toggles() { return `<button class="ibtn ${save.sfx ? '' : 'off'}" id="tsfx" aria-label="Sound">${IC.sfx}</button><button class="ibtn ${save.music ? '' : 'off'}" id="tmus" aria-label="Music">${IC.music}</button>`; }
function wireToggles(o) {
  on(o, '#tsfx', e => { save.sfx = !save.sfx; A.setSfx(save.sfx); e.currentTarget.classList.toggle('off', !save.sfx); persist(); });
  on(o, '#tmus', e => { save.music = !save.music; A.setMusic(save.music); e.currentTarget.classList.toggle('off', !save.music); persist(); });
}

function showMap(w = mapWorld) {
  state = 'map'; document.body.classList.add('menu'); P.gameplayStop(); clearUI(); mapWorld = w; world = WORLDS[w]; setVars();
  const W = WORLDS[w], open = worldOpen(w), nx = nextLevel();
  let cells = '';
  for (const L of LEVELS.filter(l => l.w === w)) {
    const r = save.lv[L.id], s = r ? r.s : [0, 0, 0], lock = !levelOpen(L);
    cells += `<button class="cave ${lock ? 'lock' : ''} ${cleared(L.id) ? 'done' : ''} ${L.id === nx.id ? 'next' : ''}" data-id="${L.id}">
      <span class="num">${lock ? IC.lock : L.i + 1}</span>
      <span class="st">${s.map(x => `<i class="${x ? 'on' : ''}">${IC.star}</i>`).join('')}</span>
      <span class="bp">${r && r.best ? (r.best >= 100 ? L.name : r.best + '%') : L.name}</span></button>`;
  }
  const o = el(`<div class="overlay map dim">
    <div class="top"><button class="ibtn" id="back" aria-label="Back">${IC.back}</button>
      <div><h3 style="text-align:center">World ${w + 1}</h3><div class="wname disp">${W.name}</div></div>
      <div class="total">${IC.star}${totalStars()}</div></div>
    <div class="row"><button class="ibtn" id="pw" ${w === 0 ? 'disabled style="opacity:.25"' : ''}>${IC.left}</button>
      <div class="dots">${WORLDS.map((_, i) => `<i class="${i === w ? 'on' : ''}"></i>`).join('')}</div>
      <button class="ibtn" id="nw" ${w === 3 ? 'disabled style="opacity:.25"' : ''}>${IC.right}</button></div>
    ${open ? `<div class="grid">${cells}</div>` : `<div class="wlock">${IC.lock}<div>Clear cave ${w}-10 to open</div></div>`}
  </div>`);
  ui.appendChild(o);
  on(o, '#back', showTitle);
  on(o, '#pw', () => w > 0 && showMap(w - 1));
  on(o, '#nw', () => w < 3 && showMap(w + 1));
  o.querySelectorAll('.cave').forEach(b => b.addEventListener('click', e => { e.stopPropagation(); A.unlock(); A.ui(); playLevel(LEVELS.find(l => l.id === b.dataset.id)); }));
}

function showBats() {
  state = 'bats'; clearUI(); const ts = totalStars();
  const o = el(`<div class="overlay map dim">
    <div class="top"><button class="ibtn" id="back" aria-label="Back">${IC.back}</button><div class="wname disp">Bats</div><div class="total">${IC.star}${ts}</div></div>
    <div class="skins">${SKINS.map(s => `<button class="skin ${s.id === skin.id ? 'sel' : ''} ${ts < s.stars ? 'lock' : ''}" data-id="${s.id}"><canvas width="220" height="160"></canvas><span class="nm">${s.name}</span><span class="req">${ts < s.stars ? IC.lock + s.stars + ' ' + IC.star : s.id === skin.id ? 'Flying' : 'Tap to fly'}</span></button>`).join('')}</div>
  </div>`);
  ui.appendChild(o);
  o.querySelectorAll('.skin').forEach(b => {
    const s = SKINS.find(x => x.id === b.dataset.id), c = b.querySelector('canvas'), g = c.getContext('2d');
    g.translate(110, 82); g.scale(2.2, 2.2); if (ts < s.stars) g.globalAlpha = 0.4; drawBat(g, s, 0.9, {});
    if (s.sonar || true) { g.globalAlpha = 0.5; g.strokeStyle = s.sonar || '#b7a6ff'; g.lineWidth = 1; g.beginPath(); g.arc(0, 0, 34, -0.5, 0.5); g.stroke(); g.beginPath(); g.arc(0, 0, 34, Math.PI - 0.5, Math.PI + 0.5); g.stroke(); }
    b.addEventListener('click', e => { e.stopPropagation(); A.unlock(); A.ui(); if (ts < s.stars) return; save.skin = s.id; persist(); skin = s; setVars(); showBats(); });
  });
  on(o, '#back', showTitle);
}

// ---------- play ----------
function playLevel(lv) {
  A.unlock(); A.startAir();
  L = lv; world = WORLDS[L.w]; skin = skinObj(); setVars();
  S = newRun(L); fx.reset(); setRun(S, world, skin);
  target = S.bat.v; acc = 0; emptyShown = false; lastFlap = 0;
  state = 'ready'; document.body.classList.remove('menu'); clearUI();
  ui.appendChild(el(`<div class="hud-r"><button class="ibtn" id="pause" aria-label="Pause">${IC.pause}</button></div>`));
  on(ui, '#pause', pause);
  ui.appendChild(el(`<div class="banner"><div class="n">${L.id === 'daily' ? 'Daily cave' : 'Cave ' + L.id}</div><div class="t disp">${L.name}</div></div>`));
  const h = firstHint(L);
  if (h) hint(h, true);
  A.music(L.w);
}
function firstHint(L) {
  if (L.id === '1-1' || !save.hints.ctl) return touchUI ? 'Tap to ping · Drag to steer' : '<span class="k">Click</span>to ping · Move to steer';
  const t = { '1-2': 'Catch the 3 luna moths', '1-4': 'Rocks split the path. Pick one', '1-7': 'One way is blocked. Ping early', '2-1': 'Pings shake loose rocks', '3-1': 'Crystals echo your ping', '4-1': 'Spiders hide in the dark' }[L.id];
  return t && !save.hints[L.id] ? t : null;
}
let hintEl = null;
function hint(text, stay = false) { if (hintEl) hintEl.remove(); hintEl = el(`<div class="hint disp ${stay ? 'stay' : ''}">${text}</div>`); ui.appendChild(hintEl); if (!stay) setTimeout(() => { if (hintEl && hintEl.textContent === hintEl.textContent) { } }, 3600); }
function dropHint(delay = 2600) { const h = hintEl; if (!h) return; setTimeout(() => { h.style.transition = 'opacity .5s'; h.style.opacity = '0'; setTimeout(() => h.remove(), 600); }, delay); hintEl = null; }

function begin() {
  if (state !== 'ready') return;
  state = 'play'; start(S); attempts++; save.plays++;
  const bn = ui.querySelector('.banner'); if (bn) { bn.style.animation = 'none'; bn.style.transition = 'opacity .25s'; bn.style.opacity = '0'; }
  if (!save.hints.ctl) save.hints.ctl = 1;
  if (L.id !== 'daily') save.hints[L.id] = 1;
  dropHint(L.id === '1-1' ? 4200 : 2600);
  P.gameplayStart();
}
function doPing() {
  if (state === 'ready') { begin(); return; }
  if (state !== 'play') return;
  ping(S);
}

function onDeath() {
  state = 'dead'; deadAt = performance.now(); P.gameplayStop();
  const pct = Math.floor(progress(S) * 100);
  let best = 0;
  if (L.id === 'daily') { const d = save.daily && save.daily.key === L.key ? save.daily : (save.daily = { key: L.key, best: 0 }); d.best = Math.max(d.best, pct); best = d.best; }
  else { const r = rec(L.id); r.best = Math.max(r.best, pct); best = r.best; }
  persist();
  setTimeout(() => {
    if (state !== 'dead') return;
    const canRevive = P.rewardedAvailable() && !S.revived && pct >= 30;
    const o = el(`<div class="overlay death">
      <div class="pct disp">${pct}%</div>
      <div class="best">${pct >= best && pct > 0 ? 'New best' : 'Best ' + best + '%'}</div>
      <div class="tap disp">${touchUI ? 'Tap' : 'Click or Space'} to retry</div>
      <div class="row"><button class="btn small" id="map">${IC.map}Caves</button>${canRevive ? `<button class="btn small ad" id="rev">${IC.play}Keep flying · ad</button>` : ''}</div>
    </div>`);
    clearUI(); ui.appendChild(o);
    o.addEventListener('pointerdown', e => { if (e.target.closest('button')) return; e.preventDefault(); retry(); });
    on(o, '#map', () => breakTo(o, toMap));
    on(o, '#rev', async () => {
      const rb = o.querySelector('#rev'); if (rb.disabled) return; rb.disabled = true; adBusy = true;
      const r = await P.rewardedAd(() => A.suspend(true), () => A.suspend(false));
      adBusy = false;
      if (!r.ok) { rb.remove(); if (state === 'dead') toast('No ad right now'); return; } // never reward, never leave a dead button
      if (state === 'dead') { revive(S); fx.reset(); clearUI(); ui.appendChild(el(`<div class="hud-r"><button class="ibtn" id="pause">${IC.pause}</button></div>`)); on(ui, '#pause', pause); state = 'play'; P.gameplayStart(); }
    });
  }, 420);
}
function retry() { if (adBusy || (state === 'dead' && performance.now() - deadAt < 380)) return; const wasDead = state === 'dead'; playLevel(L); if (wasDead) begin(); } // a retry flies at once

function onWin() {
  state = 'won'; wonAt = performance.now(); P.gameplayStop(); P.happytime();
  const par = parOf(L, S), lun = S.lunasGot === 3, pp = S.pingsUsed <= par;
  const got = [1, lun ? 1 : 0, pp ? 1 : 0];
  let isNew = [0, 0, 0];
  if (L.id === 'daily') { const d = save.daily && save.daily.key === L.key ? save.daily : (save.daily = { key: L.key, best: 0 }); d.best = 100; d.won = 1; }
  else { const r = rec(L.id); r.best = 100; isNew = got.map((g, i) => g && !r.s[i] ? 1 : 0); r.s = r.s.map((s, i) => s || got[i]); }
  levelsSinceAd++; persist();
  const idx = LEVELS.findIndex(l => l.id === L.id), nx = idx >= 0 && idx < LEVELS.length - 1 ? LEVELS[idx + 1] : null;
  setTimeout(() => {
    if (state !== 'won') return;
    clearUI();
    const o = el(`<div class="overlay dim"><div class="panel">
      <h3>${L.id === 'daily' ? 'Daily cave' : 'Cave ' + L.id}</h3><h2 class="disp">Out into the night</h2>
      <div class="stars">${[0, 1, 2].map(i => `<span class="s" data-i="${i}">${IC.star}</span>`).join('')}</div>
      <div class="stats">
        <div class="ok"><span>Found the exit</span><span>✓</span></div>
        <div class="${lun ? 'ok' : ''}"><span>Luna moths</span><span>${S.lunasGot} / 3</span></div>
        <div class="${pp ? 'ok' : ''}"><span>Pings (par ${par})</span><span>${S.pingsUsed}</span></div>
      </div>
      <div class="row"><button class="btn small" id="map">${IC.map}Caves</button><button class="btn small" id="again">${IC.retry}Again</button>${nx && L.id !== 'daily' ? `<button class="btn main" id="next">${IC.play}Next</button>` : ''}</div>
    </div></div>`);
    ui.appendChild(o);
    o.querySelectorAll('.s').forEach((s, i) => { if (got[i]) setTimeout(() => { s.classList.add('on'); A.star(i); }, 300 + i * 280); });
    on(o, '#map', () => breakTo(o, toMap));
    on(o, '#again', () => breakTo(o, () => playLevel(L)));
    on(o, '#next', () => breakTo(o, () => nx && levelOpen(nx) ? playLevel(nx) : showMap(nx ? nx.w : 3)));
  }, 1300);
}
function toMap() { showMap(L && L.id !== 'daily' ? L.w : mapWorld); }
async function maybeAd() {
  if (!P.adsAvailable()) return;
  if (performance.now() - lastAd < 180000 || levelsSinceAd < 2) return;
  lastAd = performance.now(); levelsSinceAd = 0;
  await P.midgameAd(() => A.suspend(true), () => A.suspend(false));
}

function pause() {
  if (state !== 'play' && state !== 'ready') return;
  const prev = state; state = 'paused'; P.gameplayStop(); A.suspend(true);
  const o = el(`<div class="overlay dim"><div class="panel"><h2 class="disp">Paused</h2>
    <div class="stack"><button class="btn main" id="res">${IC.play}Resume</button><button class="btn" id="rst">${IC.retry}Restart</button><button class="btn" id="map">${IC.map}Caves</button></div>
    <div class="toggles">${toggles()}</div></div></div>`);
  ui.appendChild(o);
  const resume = () => { o.remove(); A.suspend(false); state = prev; last = performance.now(); if (prev === 'play') P.gameplayStart(); };
  on(o, '#res', resume); on(o, '#rst', () => { A.suspend(false); playLevel(L); }); on(o, '#map', () => breakTo(o, () => { A.suspend(false); toMap(); }));
  wireToggles(o); pause.resume = resume;
}

// ---------- input ----------
let touches = new Map();
canvas.addEventListener('pointerdown', e => {
  A.unlock(); A.startAir();
  if (adBusy || state === 'title' || state === 'map' || state === 'bats') return;
  if (e.pointerType === 'mouse') { mouseMode = true; inputMode = 'mouse'; target = clampV(toWorldAcross(e.clientX, e.clientY)); doPing(); return; }
  inputMode = 'touch';
  touches.set(e.pointerId, { x: e.clientX, y: e.clientY, t: performance.now(), moved: 0 });
  if (touches.size > 1 || state === 'ready') doPing();
  try { canvas.setPointerCapture(e.pointerId); } catch (er) {}
});
canvas.addEventListener('pointermove', e => {
  if (e.pointerType === 'mouse') { mouseMode = true; if (inputMode !== 'keys' || Math.abs(e.movementX) + Math.abs(e.movementY) > 2) { inputMode = 'mouse'; target = clampV(toWorldAcross(e.clientX, e.clientY)); } return; }
  const t = touches.get(e.pointerId); if (!t) return;
  const dx = e.clientX - t.x, dy = e.clientY - t.y; t.x = e.clientX; t.y = e.clientY; t.moved += Math.abs(dx) + Math.abs(dy);
  if (touches.keys().next().value !== e.pointerId) return; // the first finger steers
  const d = (V.portrait ? dx : dy) / V.s * 1.35;
  target = clampV((S ? (Math.abs(target - S.bat.v) > 60 ? S.bat.v : target) : target) + d);
});
const endTouch = e => {
  const t = touches.get(e.pointerId); if (!t) return; touches.delete(e.pointerId);
  if (e.type === 'pointerup' && touches.size === 0 && performance.now() - t.t < 230 && t.moved < 16 && state === 'play') doPing();
};
canvas.addEventListener('pointerup', endTouch); canvas.addEventListener('pointercancel', endTouch);
function clampV(v) { return Math.max(10, Math.min(530, v)); }
addEventListener('keydown', e => {
  A.unlock();
  if (adBusy) { if (e.code === 'Space') e.preventDefault(); return; }
  if ((e.code === 'Enter' || e.code === 'Space') && e.target && e.target.closest && e.target.closest('button')) return; // a focused button handles its own key
  const k = e.code;
  if (k === 'ArrowUp' || k === 'KeyW' || (V.portrait && (k === 'ArrowLeft' || k === 'KeyA'))) { keyUp = true; inputMode = 'keys'; }
  else if (k === 'ArrowDown' || k === 'KeyS' || (V.portrait && (k === 'ArrowRight' || k === 'KeyD'))) { keyDn = true; inputMode = 'keys'; }
  else if (k === 'Space' || k === 'Enter' || k === 'KeyX' || k === 'KeyJ') {
    e.preventDefault(); if (e.repeat) return;
    if (state === 'dead') retry(); else if (state === 'won' && performance.now() - wonAt > 1400) { const b = $('#next') || $('#again'); b && b.click(); }
    else if (state === 'title' && k !== 'Space') { $('#play') && $('#play').click(); }
    else doPing();
  } else if (k === 'KeyP') { /* not Escape: the browser uses it to leave fullscreen (CrazyGames restricted key) */ if (state === 'paused' && pause.resume) pause.resume(); else pause(); }
  else if (k === 'KeyR' && (state === 'play' || state === 'dead')) playLevel(L);
});
addEventListener('keyup', e => { const k = e.code; if (k === 'ArrowUp' || k === 'KeyW' || k === 'ArrowLeft' || k === 'KeyA') keyUp = false; if (k === 'ArrowDown' || k === 'KeyS' || k === 'ArrowRight' || k === 'KeyD') keyDn = false; });
document.addEventListener('visibilitychange', () => { if (document.hidden) { if (state === 'play') pause(); A.suspend(true); } else if (state !== 'paused') A.suspend(false); });
addEventListener('resize', () => { resize(); setVars(); });
addEventListener('contextmenu', e => e.preventDefault());

// ---------- loop ----------
function events() {
  const cam = camOf(S);
  const pan = u => Math.max(-1, Math.min(1, (toScreen(u, 270, cam)[0] / V.w) * 2 - 1));
  for (const e of S.events) {
    switch (e.type) {
      case 'ping': A.ping(e.free); fx.burst(S.bat.u + 6, S.bat.v, 8, skin.sonar || world.sonar, 120, 0.35, { sz: 2 }); break;
      case 'echo': { const [x, y] = toScreen(e.u, e.v, cam); A.echo(e.n, Math.max(-1, Math.min(1, x / V.w * 2 - 1)), e.d, e.strength); break; }
      case 'crystal': A.crystal(Math.floor(e.u / 97), pan(e.u), L.w); fx.burst(e.u, e.v, 14, world.accent, 160, 0.6); break;
      case 'drip': { const d = Math.abs(e.u - S.bat.u); if (d < 900) { A.drip(pan(e.u), 1 - d / 900); fx.burst(e.u, e.v - 3, 5, '#bdefff', 70, 0.4, { vv: -60, grav: 300 }); } break; }
      case 'moth': A.moth(pan(e.u)); fx.burst(e.u, e.v, 16, '#ffd98a', 150, 0.6); hudBump = 1; break;
      case 'luna': A.luna(pan(e.u)); fx.burst(e.u, e.v, 30, '#b8ffd8', 220, 0.9); hudBump = 1; break;
      case 'empty': A.empty(); emptyShake = 0.3; if (!emptyShown && !save.hints.empty) { emptyShown = true; save.hints.empty = 1; hint('Catch moths to refill pings'); dropHint(2400); } break;
      case 'crack': A.crack(pan(e.u)); fx.burst(e.u, e.v + 4, 8, '#cbb89a', 60, 0.8, { grav: 400, add: false, sz: 2.5 }); break;
      case 'fall': A.fall(pan(e.u)); break;
      case 'spider': A.spider(pan(e.u)); break;
      case 'shatter': A.shatter(pan(e.u)); fx.burst(e.u, e.v - 6, 26, '#d8c8b0', 200, 0.9, { grav: 500, vv: -120, add: false, sz: 3 }); fx.shake = Math.max(fx.shake, 5); break;
      case 'die':
        A.die(); fx.shake = 16; fx.flash = 0.45; fx.flashCol = '#ff3a5a'; fx.hitstop = 0.09; fx.deathReveal = 1; fx.deadT = 0.001;
        fx.burst(e.u, e.v, 26, world.rim, 260, 0.8, { sz: 3 }); fx.burst(e.u, e.v, 14, '#8a7d9a', 180, 1, { grav: 600, add: false, sz: 3.5 });
        onDeath(); break;
      case 'win': A.win(); fx.flash = 0.35; fx.flashCol = '#e8f2ff'; onWin(); break;
    }
  }
  S.events.length = 0;
}

const ftS = [];
function frame(now) {
  const dt = Math.min(0.1, (now - last) / 1000); last = now;
  // Auto quality: if play runs slow, drop to 1x pixels, no vignette or far layer.
  if (state === 'play' && !V.lite && (!E2E || location.search.includes('autolite'))) { ftS.push(dt); if (ftS.length >= 120) { const m = ftS.slice().sort((a, b) => a - b)[60]; ftS.length = 0; if (m > 0.024) { V.lite = true; resize(); } } }
  if (state === 'title' || state === 'map' || state === 'bats' || state === 'boot') {
    titleT += dt; drawTitleBackdrop(titleT, world, skin, state === 'title' || state === 'boot');
  } else if (S) {
    if (state === 'play' || state === 'won') {
      if (fx.hitstop > 0) fx.hitstop -= dt;
      else {
        acc += dt;
        const input = inputMode === 'keys' ? { axis: (keyDn ? 1 : 0) - (keyUp ? 1 : 0) } : { target };
        while (acc >= DT) {
          acc -= DT;
          if (state === 'won') { S.bat.u += S.L.speed * DT; S.bat.v += (270 - S.bat.v) * DT * 2; S.bat.flap += DT * 16; S.t += DT; }
          else { step(S, input); if (S.events.length) { events(); if (state !== 'play') break; } }
        }
        if (inputMode === 'keys') target = S.bat.v;
      }
      // wing sound
      const fl = Math.floor(S.bat.flap / 6.2832); if (state === 'play' && fl !== lastFlap) { lastFlap = fl; A.flap(0); }
      // eyes widen near rock
      const c = S.cave, b = S.bat, k = idxOf(b.u + 20, c.n);
      fx.scared = Math.max(0, Math.min(1, 1 - (Math.min(b.v - c.top[k], c.bot[k] - b.v) - 10) / 20));
    } else if (state === 'dead') { if (fx.hitstop > 0) fx.hitstop -= dt; S.t += dt * 0.25; }
    fx.update(dt); hudBump = Math.max(0, hudBump - dt * 3); emptyShake = Math.max(0, emptyShake - dt);
    draw(S, fx, now / 1000);
    hud();
  }
  requestAnimationFrame(frame);
}

// HUD on the canvas: ping charges (left), progress with luna markers (top centre), pings vs par.
function hud() {
  if (state === 'paused' && false) return;
  const g = canvas.getContext('2d'), u = Math.max(0.75, Math.min(1.3, Math.min(V.w / 760, V.h / 560))), dpr = V.dpr;
  g.setTransform(dpr, 0, 0, dpr, 0, 0); g.globalAlpha = 1;
  const son = skin.sonar || world.sonar, top = Math.max(14, 14 * u);
  // charges
  const cx0 = 22 * u + (emptyShake > 0 ? Math.sin(emptyShake * 80) * 4 : 0);
  for (let i = 0; i < S.maxCharges; i++) {
    const f = Math.max(0, Math.min(1, S.charges - i)), x = cx0 + i * 30 * u + 12 * u, y = top + 14 * u, r = 11 * u * (1 + (f >= 1 ? hudBump * 0.25 : 0));
    g.lineWidth = 2 * u; g.strokeStyle = withA(son, 0.35); g.beginPath(); g.arc(x, y, r, 0, 6.2832); g.stroke();
    if (f > 0) {
      g.fillStyle = f >= 1 ? son : withA(son, 0.35); g.beginPath(); g.moveTo(x, y); g.arc(x, y, r - 3 * u, -Math.PI / 2, -Math.PI / 2 + f * 6.2832); g.closePath(); g.fill();
      if (f >= 1) { g.strokeStyle = '#fff'; g.lineWidth = 1.5 * u; g.beginPath(); g.arc(x - 2 * u, y, 4 * u, -0.8, 0.8); g.stroke(); g.beginPath(); g.arc(x - 2 * u, y, 7 * u, -0.7, 0.7); g.stroke(); }
    }
  }
  const par = parOf(L, S);
  g.font = `700 ${Math.max(13, 13 * u)}px Nunito, sans-serif`; g.textAlign = 'left'; g.fillStyle = S.pingsUsed > par ? 'rgba(255,255,255,.4)' : withA(son, 0.9);
  g.fillText(`Pings ${S.pingsUsed} / ${par}`, cx0, top + 44 * u);
  // progress bar
  const bw = Math.min(380 * u, V.w * (V.portrait ? 0.5 : 0.4)), bx = (V.w - bw) / 2, by = top + 10 * u, pr = progress(S);
  g.fillStyle = 'rgba(255,255,255,.1)'; rr(g, bx, by, bw, 5 * u, 3 * u); g.fill();
  g.fillStyle = son; rr(g, bx, by, Math.max(5 * u, bw * pr), 5 * u, 3 * u); g.fill();
  const best = L.id === 'daily' ? (save.daily && save.daily.key === L.key ? save.daily.best : 0) : (save.lv[L.id] ? save.lv[L.id].best : 0);
  if (best > 0 && best < 100) { g.fillStyle = 'rgba(255,255,255,.55)'; g.fillRect(bx + bw * best / 100 - 1, by - 4 * u, 2, 13 * u); }
  for (const m of S.cave.lunas) {
    const x = bx + bw * (m.u / S.cave.len), y = by + 2.5 * u;
    g.save(); g.translate(x, y); g.rotate(Math.PI / 4); g.fillStyle = m.got ? '#b8ffd8' : 'rgba(10,10,20,.9)'; g.strokeStyle = m.got ? '#fff' : 'rgba(184,255,216,.6)'; g.lineWidth = 1.5 * u;
    g.fillRect(-5 * u, -5 * u, 10 * u, 10 * u); g.strokeRect(-5 * u, -5 * u, 10 * u, 10 * u); g.restore();
  }
  g.textAlign = 'center'; g.fillStyle = 'rgba(233,228,255,.7)'; g.font = `800 ${Math.max(13, 13 * u)}px Baloo, sans-serif`;
  g.fillText(`${Math.floor(pr * 100)}%`, V.w / 2, by + 24 * u);
}
function rr(g, x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); }

// ---------- boot ----------
(async function boot() {
  await P.initPlatform();
  P.loadingStart();
  touchUI = P.touchDevice();
  if (P.sdkMuted()) A.setExternalMute(true);
  P.onSettings(s => A.setExternalMute(!!s.muteAudio));
  try { await document.fonts.ready; } catch (e) {}
  const d = !E2E && P.loadData(); if (d) save = Object.assign(fresh(), d);
  A.setSfx(save.sfx); A.setMusic(save.music);
  initRenderer(canvas); setVars();
  P.loadingStop();
  const b = $('#boot'); b.style.opacity = '0'; setTimeout(() => b.remove(), 450);
  showTitle();
  requestAnimationFrame(t => { last = t; frame(t); });
  window.__echo = {
    // test hooks: open each screen, force the end of a run, and make the next break due for a midgame ad
    showTitle, showMap, showBats, pause, begin, adStatus: P.adStatus, get adBusy() { return adBusy; },
    finish: (won = true) => { if (state === 'ready') begin(); S.bat.u = won ? S.cave.len + 1 : S.bat.u; S.done = won ? 'won' : 'dead'; S.lastHit = 'wall'; if (won) onWin(); else onDeath(); },
    adDue: () => { lastAd = -1e9; levelsSinceAd = 9; },
    get state() { return state; }, get S() { return S; }, playLevel, LEVELS, save: () => save, doPing, audio: { unlock: A.unlock, render: A.renderOffline }, setTarget: v => { target = v; inputMode = 'mouse'; } };
})();
