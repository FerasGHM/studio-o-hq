// Sound: recorded CC0 hits (SFX Kit by Wyzowl via @fastmotion/sfx) layered with plinkfx CC0 synth
// effects, plus a light procedural music loop. One AudioContext, shared with plinkfx.
import { play, context, muted as pmuted, volume as pvolume, unlockAudio } from 'plinkfx';
import boom from '../assets/sfx/boom.mp3';
import thump from '../assets/sfx/thump.mp3';
import slam from '../assets/sfx/slam.mp3';
import metal from '../assets/sfx/metal.mp3';
import rumble from '../assets/sfx/rumble.mp3';
import coins from '../assets/sfx/coins.mp3';
import register from '../assets/sfx/register.mp3';
import whoosh from '../assets/sfx/whoosh.mp3';
import ratchet from '../assets/sfx/ratchet.mp3';
import drum from '../assets/sfx/drum.mp3';

const SRC = { boom, thump, slam, metal, rumble, coins, register, whoosh, ratchet, drum };
const buf = {};
let ctx = null, sfxBus = null, musBus = null, sfxOn = true, musOn = true, ready = false;
const last = {};

export function initAudio(opts) {
  sfxOn = opts.sfx !== false; musOn = opts.music !== false;
  unlockAudio();
  const go = () => { ensure(); if (ctx.state !== 'running') ctx.resume(); removeEventListener('pointerdown', go, true); removeEventListener('keydown', go, true); };
  addEventListener('pointerdown', go, true); addEventListener('keydown', go, true);
  document.addEventListener('visibilitychange', () => { if (!ctx) return; if (document.hidden) ctx.suspend(); else ctx.resume(); });
}
function ensure() {
  if (ctx) return;
  ctx = context();
  sfxBus = ctx.createGain(); sfxBus.gain.value = sfxOn ? 0.9 : 0; sfxBus.connect(ctx.destination);
  musBus = ctx.createGain(); musBus.gain.value = musOn ? 0.22 : 0; musBus.connect(ctx.destination);
  pmuted(!sfxOn); pvolume(0.55);
  for (const k in SRC) fetch(SRC[k]).then(r => r.arrayBuffer()).then(a => ctx.decodeAudioData(a)).then(b => { buf[k] = b; }).catch(() => { });
  ready = true;
}
export function setSfx(on) { sfxOn = on; if (sfxBus) sfxBus.gain.value = on ? 0.9 : 0; pmuted(!on); }
export function setMusic(on) { musOn = on; if (musBus) musBus.gain.setTargetAtTime(on ? 0.22 : 0, ctx.currentTime, 0.1); }
export function hardMute(m) { if (!ctx) return; if (m) ctx.suspend(); else ctx.resume(); }

function sample(name, vol = 1, rate = 1, cooldown = 0.05) {
  if (!ready || !sfxOn || !buf[name] || ctx.state !== 'running') return;
  const now = ctx.currentTime;
  if (last[name] && now - last[name] < cooldown) return;
  last[name] = now;
  const s = ctx.createBufferSource(); s.buffer = buf[name]; s.playbackRate.value = rate;
  const g = ctx.createGain(); g.gain.value = vol;
  s.connect(g).connect(sfxBus); s.start();
}
const P = (n, o) => { try { if (sfxOn && ctx && ctx.state === 'running') play(n, o); } catch (e) { } };
const jit = () => 0.92 + Math.random() * 0.16;

// --- game events
export const sfx = {
  ballHit(mat, v) {
    const k = Math.min(1, v / 14);
    sample(k > 0.55 ? 'boom' : 'thump', 0.35 + k * 0.6, jit() * (mat === 'g' ? 1.2 : 1), 0.07);
    if (mat === 's') P('metal-clang', { volume: 0.6 + k * 0.4, rate: jit() });
    if (mat === 'w') P('crate-break', { volume: 0.4 + k * 0.4, rate: jit() });
  },
  breakBlock(mat) {
    if (mat === 'g') P('glass-break', { volume: 0.8, rate: jit(), voices: 3 });
    else if (mat === 'w') P('crate-break', { volume: 0.7, rate: jit() * 0.9, voices: 3 });
    else if (mat === 's') { sample('metal', 0.5, jit(), 0.12); }
    else P('rock-crumble', { volume: 0.75, rate: jit(), voices: 3 });
  },
  land(mat, v) { if (v > 7) P(mat === 's' ? 'metal-clang' : mat === 'g' ? 'glass-break' : 'thud', { volume: Math.min(0.6, v / 25), rate: jit() * 0.8, cooldown: 0.06 }); },
  explode() { sample('slam', 0.9, jit(), 0.1); P('explosion-big', { volume: 0.7 }); },
  collapse(big) { sample('rumble', big ? 0.9 : 0.55, jit(), 0.6); },
  cash() { P('coin', { volume: 0.25, rate: jit(), cooldown: 0.07 }); },
  whoosh(v) { sample('whoosh', Math.min(0.5, v / 30), 0.9 + Math.random() * 0.2, 0.5); },
  winch() { sample('ratchet', 0.18, 1, 0.22); },
  protect() { P('buzzer-wrong', { volume: 0.5 }); },
  ui() { P('click', { volume: 0.5 }); },
  buy() { sample('register', 0.6, 1, 0.1); P('level-up', { volume: 0.4 }); },
  star(i) { P('star', { volume: 0.6, rate: 1 + i * 0.12 }); },
  win() { sample('coins', 0.7, 1, 0.3); P('level-complete', { volume: 0.5 }); },
  lose() { P('lose', { volume: 0.5 }); },
  tick() { P('tick', { volume: 0.35 }); },
  go() { sample('drum', 0.55, 1, 0.3); },
};

// --- procedural music: a relaxed construction-site groove (bass, plucks, soft drums), 100 bpm
let musTimer = null, nextT = 0, step = 0, key = 0;
const PROG = [[0, 4, 7], [-3, 0, 4], [5, 9, 12], [7, 11, 14]]; // I vi IV V
export function startMusic(world) {
  ensure(); key = [0, -3, 2, -5][world | 0] || 0;
  if (musTimer) return;
  nextT = ctx.currentTime + 0.1; step = 0;
  musTimer = setInterval(schedule, 50);
}
export function stopMusic() { clearInterval(musTimer); musTimer = null; }
function schedule() {
  if (!ctx || ctx.state !== 'running') { if (ctx) nextT = ctx.currentTime + 0.1; return; }
  const spb = 60 / 100 / 2; // eighth notes
  while (nextT < ctx.currentTime + 0.25) {
    const bar = (step >> 3) % 4, e = step % 8, ch = PROG[bar];
    const root = 45 + key; // A2
    if (e === 0 || e === 3 || e === 6) note(root + ch[0] - 12 + 12, nextT, spb * (e === 6 ? 1.6 : 1.2), 'bass');
    if (e % 2 === 1) note(root + 24 + ch[(step >> 1) % 3], nextT, spb * 0.8, 'pluck');
    if (e === 4 && (step >> 3) % 2) note(root + 24 + ch[2] + 2, nextT + spb * 0.5, spb * 0.6, 'pluck');
    if (e === 0 || e === 4) drumK(nextT);
    if (e === 2 || e === 6) hat(nextT, 0.5); else hat(nextT, 0.18);
    nextT += spb; step++;
  }
}
const f = m => 440 * Math.pow(2, (m - 69) / 12);
function note(m, t, d, kind) {
  const o = ctx.createOscillator(), g = ctx.createGain();
  if (kind === 'bass') { o.type = 'triangle'; o.frequency.value = f(m); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.55, t + 0.01); g.gain.exponentialRampToValueAtTime(0.01, t + d); }
  else {
    o.type = 'square'; o.frequency.value = f(m);
    const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.setValueAtTime(2400, t); lp.frequency.exponentialRampToValueAtTime(500, t + d);
    o.connect(lp); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.13, t + 0.005); g.gain.exponentialRampToValueAtTime(0.005, t + d);
    lp.connect(g).connect(musBus); o.start(t); o.stop(t + d + 0.05); return;
  }
  o.connect(g).connect(musBus); o.start(t); o.stop(t + d + 0.05);
}
function drumK(t) {
  const o = ctx.createOscillator(), g = ctx.createGain();
  o.frequency.setValueAtTime(120, t); o.frequency.exponentialRampToValueAtTime(42, t + 0.15);
  g.gain.setValueAtTime(0.7, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.22);
  o.connect(g).connect(musBus); o.start(t); o.stop(t + 0.25);
}
let noiseBuf = null;
function hat(t, v) {
  if (!noiseBuf) { noiseBuf = ctx.createBuffer(1, ctx.sampleRate * 0.1, ctx.sampleRate); const d = noiseBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; }
  const s = ctx.createBufferSource(); s.buffer = noiseBuf;
  const hp = ctx.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = 7000;
  const g = ctx.createGain(); g.gain.setValueAtTime(0.18 * v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.05);
  s.connect(hp).connect(g).connect(musBus); s.start(t); s.stop(t + 0.06);
}
