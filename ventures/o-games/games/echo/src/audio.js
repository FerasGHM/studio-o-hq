// Audio: synthesised sonar with real echo returns, recorded CC0 one-shots, cave air and procedural music, all through one cave reverb.
import dripU from '../assets/sfx/drip.mp3';
import crashU from '../assets/sfx/crash.mp3';
import thudU from '../assets/sfx/thud.mp3';
import pebbleU from '../assets/sfx/pebble.mp3';
import sparkleU from '../assets/sfx/sparkle.mp3';
import exitU from '../assets/sfx/exit.mp3';
import fallU from '../assets/sfx/fall.mp3';

let ac = null, master, sfx, mus, verb, verbIn, comp, sfxWet, musWet, air = null, buf = {}, sfxOn = true, musOn = true, extMute = false;
// Per-event trims, measured with tools/loudness.cjs (events within ±3 LU of each other).
const TR = { ping: 4.519, crystal: 2.291, drip: 0.437, moth: 6.998, luna: 1.059, empty: 46.774, die: 0.881, crack: 7.413, fall: 0.923, shatter: 3.1, win: 0.417, star: 8.222, ui: 47.3, spider: 40.272, echo: 16.032, flap: 21.135 };
let trim = 1;
let musicTimer = null, musicWorld = -1, nextBar = 0, bar = 0, lastEcho = 0, echoBudget = 0;

function graph() {
    comp = ac.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 4; comp.connect(ac.destination);
    master = ac.createGain(); master.gain.value = 1.8; master.connect(comp);
    sfx = ac.createGain(); sfx.connect(master); mus = ac.createGain(); mus.gain.value = 0.55; mus.connect(master);
    verb = ac.createConvolver(); verb.buffer = impulse(3.2, 2.6); verbIn = ac.createGain(); verbIn.gain.value = 0.9; verbIn.connect(verb); verb.connect(master);
    sfxWet = ac.createGain(); sfxWet.connect(verbIn); musWet = ac.createGain(); musWet.connect(verbIn);
}

// Every recorded sample arrives at its own level; bring each to the same loudest-50ms RMS so the per-sound gains below are the mix.
function norm(b) {
  const w = Math.floor(b.sampleRate * 0.05); let best = 1e-9;
  for (let c = 0; c < b.numberOfChannels; c++) { const d = b.getChannelData(c); let acc = 0; for (let i = 0; i < d.length; i++) { acc += d[i] * d[i]; if (i >= w) acc -= d[i - w] * d[i - w]; if (i >= w - 1) best = Math.max(best, acc / w); } }
  let pk = 1e-9; for (let c = 0; c < b.numberOfChannels; c++) { const d = b.getChannelData(c); for (let i = 0; i < d.length; i++) pk = Math.max(pk, Math.abs(d[i])); }
  const k = Math.min(Math.pow(10, -12 / 20) / Math.sqrt(best), 0.94 / pk); // never clip
  for (let c = 0; c < b.numberOfChannels; c++) { const d = b.getChannelData(c); for (let i = 0; i < d.length; i++) d[i] = Math.max(-1, Math.min(1, d[i] * k)); }
  return b;
}
// Render one sound through the real mix chain into an OfflineAudioContext (used by tools/loudness.cjs).
export async function renderOffline(name, args = [], sec = 3) {
  const keep = { ac, master, sfx, mus, verb, verbIn, comp, sfxWet, musWet, sfxOn, musOn, extMute, lastEcho, echoBudget };
  ac = new OfflineAudioContext(2, Math.floor(48000 * sec), 48000); graph(); sfxOn = true; musOn = true; extMute = false; echoBudget = 6; lastEcho = 0;
  sfxWet.gain.value = 1; musWet.gain.value = 1;
  try { API[name](...args); } catch (e) {}
  const out = await ac.startRendering();
  ({ ac, master, sfx, mus, verb, verbIn, comp, sfxWet, musWet, sfxOn, musOn, extMute, lastEcho, echoBudget } = keep);
  return out;
}

export function unlock() {
  if (!ac) {
    try { ac = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return; }
    graph();
    const load = (k, u) => { try { const bin = atob(u.slice(u.indexOf(',') + 1)), a = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) a[i] = bin.charCodeAt(i);
      ac.decodeAudioData(a.buffer, b => { buf[k] = norm(b); }, () => {}); } catch (e) {} };
    load('drip', dripU); load('crash', crashU); load('thud', thudU); load('pebble', pebbleU); load('sparkle', sparkleU); load('exit', exitU); load('fall', fallU);
    ac.onstatechange = () => { if (ac.state === 'interrupted') setTimeout(kick, 300); };
    applyMute();
  }
  if (ac.state !== 'running' && !extMute && !adHold && !paused) ac.resume();
}
let paused = false, adHold = false;
// While an ad plays the game stays silent: no key, tap, focus or tab change may resume the context until adMute(false).
export function adMute(yes) { adHold = yes; if (!ac) return; if (yes) ac.suspend(); else if (!paused && !extMute) ac.resume(); }
// iOS Safari moves the context to 'interrupted' (calls, Siri, lock); resume when the page is back.
function kick() { if (ac && !paused && !adHold && !extMute && ac.state !== 'running' && document.visibilityState === 'visible') ac.resume().catch(() => {}); }
if (typeof document !== 'undefined') { document.addEventListener('visibilitychange', kick); window.addEventListener('focus', kick); window.addEventListener('pageshow', kick); ['touchend', 'pointerdown', 'keydown'].forEach(t => window.addEventListener(t, kick, { passive: true })); }
export function setSfx(on) { sfxOn = on; applyMute(); }
export function setMusic(on) { musOn = on; applyMute(); }
export function setExternalMute(m) { extMute = m; applyMute(); }
export function suspend(yes) { paused = yes; if (!ac) return; if (yes) ac.suspend(); else if (!extMute && !adHold) ac.resume(); }
function applyMute() {
  if (!ac) return; const t = ac.currentTime;
  sfx.gain.setTargetAtTime(sfxOn && !extMute ? 1 : 0, t, 0.02);
  mus.gain.setTargetAtTime(musOn && !extMute ? 0.55 : 0, t, 0.05);
  sfxWet.gain.setTargetAtTime(sfxOn && !extMute ? 1 : 0, t, 0.02); musWet.gain.setTargetAtTime(musOn && !extMute ? 1 : 0, t, 0.05);
  if (air) air.g.gain.setTargetAtTime(sfxOn && !extMute ? 0.05 : 0, t, 0.1);
}

function impulse(sec, decay) {
  const n = Math.floor(ac.sampleRate * sec), b = ac.createBuffer(2, n, ac.sampleRate);
  for (let c = 0; c < 2; c++) { const d = b.getChannelData(c); for (let i = 0; i < n; i++) { const e = Math.pow(1 - i / n, decay); d[i] = (Math.random() * 2 - 1) * e * (i < ac.sampleRate * 0.012 ? i / (ac.sampleRate * 0.012) : 1); } }
  return b;
}
function out(pan = 0, wet = 0.3) {
  const p = ac.createStereoPanner ? ac.createStereoPanner() : null, g = ac.createGain(); g.gain.value = trim;
  if (p) { p.pan.value = Math.max(-1, Math.min(1, pan)); g.connect(p); p.connect(sfx); } else g.connect(sfx);
  if (wet > 0) { const w = ac.createGain(); w.gain.value = wet; g.connect(w); w.connect(sfxWet); }
  return g;
}
function tone(type, f0, f1, dur, vol, { pan = 0, wet = 0.3, at = 0, attack = 0.004, q = null } = {}) {
  if (!ac || !sfxOn) return; const t = ac.currentTime + at;
  const o = ac.createOscillator(), g = ac.createGain(), o2 = out(pan, wet);
  o.type = type; o.frequency.setValueAtTime(f0, t); if (f1 && f1 !== f0) o.frequency.exponentialRampToValueAtTime(f1, t + dur * 0.8);
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol, t + attack); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  if (q) { const f = ac.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = q; o.connect(f); f.connect(g); } else o.connect(g);
  g.connect(o2); o.start(t); o.stop(t + dur + 0.05);
}
function noise(dur, vol, { f = 1200, type = 'bandpass', q = 1, pan = 0, wet = 0.2, at = 0 } = {}) {
  if (!ac || !sfxOn) return; const t = ac.currentTime + at, n = Math.floor(ac.sampleRate * dur);
  const b = ac.createBuffer(1, n, ac.sampleRate), d = b.getChannelData(0); for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / n);
  const s = ac.createBufferSource(); s.buffer = b; const fl = ac.createBiquadFilter(); fl.type = type; fl.frequency.value = f; fl.Q.value = q;
  const g = ac.createGain(); g.gain.value = vol; s.connect(fl); fl.connect(g); g.connect(out(pan, wet)); s.start(t);
}
function sample(k, vol, { rate = 1, pan = 0, wet = 0.3, at = 0 } = {}) {
  if (!ac || !sfxOn || !buf[k]) return; const s = ac.createBufferSource(); s.buffer = buf[k]; s.playbackRate.value = rate;
  const g = ac.createGain(); g.gain.value = vol; s.connect(g); g.connect(out(pan, wet)); s.start(ac.currentTime + at);
}
function duck(amount = 0.45, len = 0.5) {
  if (!ac) return; const t = ac.currentTime, base = musOn && !extMute ? 0.55 : 0;
  mus.gain.cancelScheduledValues(t); mus.gain.setValueAtTime(mus.gain.value, t); mus.gain.linearRampToValueAtTime(base * amount, t + 0.03); mus.gain.linearRampToValueAtTime(base, t + len);
}

// ---- game sounds ----
export function ping(free) { trim = TR.ping;
  if (!ac) return;
  tone('sine', 3400, 1100, 0.16, free ? 0.16 : 0.22, { wet: 0.75, attack: 0.002 });
  tone('sine', 6800, 2200, 0.07, 0.05, { wet: 0.6, attack: 0.002 });
  tone('sine', 190, 120, 0.12, 0.12, { wet: 0.1 });
  duck(0.5, 0.6);
}
// One echo return: louder when more rock answered, duller and lower the farther away it is.
export function echo(n, pan, dist, strength = 1) { trim = TR.echo;
  if (!ac || !sfxOn) return; const now = ac.currentTime;
  echoBudget = Math.min(6, echoBudget + (now - lastEcho) * 30); lastEcho = now; if (echoBudget < 1) return; echoBudget -= 1;
  const near = Math.max(0, 1 - dist / 760), vol = Math.min(0.11, 0.012 * Math.sqrt(n)) * (0.25 + near) * strength;
  if (vol < 0.004) return;
  const f = 900 + near * 1500 + Math.random() * 120;
  tone('sine', f, f * 0.82, 0.06 + (1 - near) * 0.05, vol, { pan: pan * 0.9, wet: 0.55, q: 1800 + near * 5000, attack: 0.002 });
}
const PENTA = [0, 2, 4, 7, 9, 12, 14, 16];
const ROOTS = [57, 55, 61, 52]; // A3, G3, C#4, E3 per world
const hz = m => 440 * Math.pow(2, (m - 69) / 12);
export function crystal(i, pan, w) { trim = TR.crystal;
  const f = hz(ROOTS[w] + 24 + PENTA[i % PENTA.length]);
  for (const [k, v, d] of [[1, 0.07, 1.8], [2.76, 0.03, 1.1], [5.4, 0.015, 0.6]]) tone('sine', f * k, f * k, d, v, { pan, wet: 0.7, attack: 0.002 });
}
export function drip(pan, near) { trim = TR.drip; sample('drip', 0.35 + near * 0.6, { rate: 0.8 + Math.random() * 0.5, pan, wet: 0.7 }); }
export function moth(pan) { trim = TR.moth; tone('triangle', 1318, 1318, 0.18, 0.07, { pan, wet: 0.4 }); tone('sine', 1976, 1976, 0.25, 0.05, { pan, wet: 0.5, at: 0.06 }); }
export function luna(pan) { trim = TR.luna; sample('sparkle', 0.7, { pan, wet: 0.5 }); [0, 4, 7, 12].forEach((s, i) => tone('triangle', hz(76 + s), hz(76 + s), 0.3, 0.06, { pan, wet: 0.5, at: i * 0.055 })); }
export function empty() { trim = TR.empty; tone('square', 140, 90, 0.08, 0.04, { wet: 0.05, q: 900 }); noise(0.05, 0.06, { f: 500, wet: 0 }); }
export function die() { trim = TR.die;
  sample('crash', 0.9, { wet: 0.35 }); sample('thud', 0.8, { rate: 0.8, wet: 0.4 });
  tone('sine', 120, 40, 0.45, 0.3, { wet: 0.2 });
  for (let i = 0; i < 5; i++) sample('pebble', 0.25, { rate: 0.9 + Math.random() * 0.8, pan: (Math.random() - 0.5) * 0.6, at: 0.1 + i * 0.07 + Math.random() * 0.05, wet: 0.5 });
  duck(0.2, 1.2);
}
export function crack(pan) { trim = TR.crack; for (let i = 0; i < 4; i++) noise(0.03, 0.18, { f: 1800 + Math.random() * 1500, q: 3, pan, at: i * 0.07 + Math.random() * 0.03, wet: 0.4 }); }
export function fall(pan) { trim = TR.fall; sample('fall', 0.55, { rate: 0.7, pan, wet: 0.4 }); }
export function shatter(pan) { trim = TR.shatter; sample('crash', 0.45, { rate: 1.2, pan, wet: 0.6 }); for (let i = 0; i < 4; i++) sample('pebble', 0.2, { rate: 1 + Math.random() * 0.6, pan, at: 0.04 + i * 0.05, wet: 0.6 }); }
export function win() { trim = TR.win; sample('exit', 0.8, { wet: 0.4 }); [0, 4, 7, 11, 14].forEach((s, i) => tone('triangle', hz(64 + s), hz(64 + s), 0.6, 0.06, { wet: 0.6, at: 0.15 + i * 0.09 })); duck(0.3, 2); }
export function star(i) { trim = TR.star; tone('triangle', hz(76 + [0, 4, 7][i]), hz(76 + [0, 4, 7][i]), 0.35, 0.09, { wet: 0.5 }); tone('sine', hz(88 + [0, 4, 7][i]), 0, 0.4, 0.03, { wet: 0.6 }); }
export function flap(pan) { trim = TR.flap; noise(0.06, 0.035, { f: 700, q: 0.8, pan, wet: 0.05 }); }
export function ui() { trim = TR.ui; tone('sine', 1200, 900, 0.06, 0.05, { wet: 0.2 }); }
export function spider(pan) { trim = TR.spider; for (let i = 0; i < 3; i++) noise(0.02, 0.05, { f: 4000, q: 4, pan, at: i * 0.04, wet: 0.3 }); }

// ---- cave air: filtered brown noise bed ----
export function startAir() {
  if (!ac || air) return;
  const n = ac.sampleRate * 4, b = ac.createBuffer(2, n, ac.sampleRate);
  for (let c = 0; c < 2; c++) { const d = b.getChannelData(c); let last = 0; for (let i = 0; i < n; i++) { last = (last + 0.02 * (Math.random() * 2 - 1)) / 1.02; d[i] = last * 3.2; } }
  const s = ac.createBufferSource(); s.buffer = b; s.loop = true; const f = ac.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = 420;
  const g = ac.createGain(); g.gain.value = 0; s.connect(f); f.connect(g); g.connect(master); s.start(); air = { s, g }; applyMute();
}

// ---- music: slow pads, a sub drone and sparse plucks, one mood per world ----
const PROG = [[0, 3, 7, 10], [-4, 0, 3, 7], [-2, 2, 5, 9], [-5, -1, 2, 5]];
export function music(w) {
  if (!ac) return; if (musicWorld === w && musicTimer) return;
  musicWorld = w; bar = 0; nextBar = ac.currentTime + 0.2;
  if (musicTimer) clearInterval(musicTimer);
  musicTimer = setInterval(schedule, 120);
}
export function stopMusic() { if (musicTimer) clearInterval(musicTimer); musicTimer = null; musicWorld = -1; }
function schedule() {
  if (!ac || ac.state !== 'running') return;
  const BAR = 4.8; const root = ROOTS[musicWorld] - 12;
  while (nextBar < ac.currentTime + 0.5) {
    const ch = PROG[(bar >> 1) % 4], t = nextBar;
    for (const s of ch) pad(hz(root + s), t, BAR * 2.05);
    if (bar % 2 === 0) pad(hz(root - 12 + ch[0]), t, BAR * 2.05, 0.05, 'sine');
    const r = (bar * 7919 + musicWorld * 31) % 97;
    for (let i = 0; i < 8; i++) if (((r + i * 13) % 10) < 3) pluck(hz(root + 24 + PENTA[(r + i * 5) % 8]), t + i * BAR / 8 + 0.02);
    nextBar += BAR; bar++;
  }
}
function pad(f, t, dur, vol = 0.028, type = 'sawtooth') {
  const g = ac.createGain(), fl = ac.createBiquadFilter(); fl.type = 'lowpass'; fl.frequency.value = 700; fl.Q.value = 0.3;
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol, t + dur * 0.35); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  for (const d of type === 'sine' ? [0] : [-7, 7]) { const o = ac.createOscillator(); o.type = type; o.frequency.value = f; o.detune.value = d; o.connect(fl); o.start(t); o.stop(t + dur + 0.1); }
  fl.connect(g); g.connect(mus); const w = ac.createGain(); w.gain.value = 0.35; g.connect(w); w.connect(musWet);
}
function pluck(f, t) {
  const o = ac.createOscillator(), g = ac.createGain(); o.type = 'triangle'; o.frequency.value = f;
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.035, t + 0.005); g.gain.exponentialRampToValueAtTime(0.0001, t + 1.2);
  o.connect(g); g.connect(mus); const w = ac.createGain(); w.gain.value = 0.8; g.connect(w); w.connect(musWet); o.start(t); o.stop(t + 1.3);
}

const API = { ping, echo, crystal, drip, moth, luna, empty, die, crack, fall, shatter, win, star, flap, ui, spider };
