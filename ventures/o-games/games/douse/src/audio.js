// Douse sound: plinkfx CC0 synth effects (water, fire, glass, cats, siren) and recorded CC0 hits
// (SFX Kit by Wyzowl via @fastmotion/sfx, including the water splash and drip), two continuous beds (hose and fire) whose gain follows the game,
// and a procedural music loop per district. One AudioContext, shared with plinkfx.
import { play, context, muted as pmuted, volume as pvolume, unlockAudio, buffer as pbuf } from 'plinkfx';
import boom from '../assets/sfx/boom.mp3';
import thump from '../assets/sfx/thump.mp3';
import slam from '../assets/sfx/slam.mp3';
import coins from '../assets/sfx/coins.mp3';
import register from '../assets/sfx/register.mp3';
import whoosh from '../assets/sfx/whoosh.mp3';
import drum from '../assets/sfx/drum.mp3';
import splash from '../assets/sfx/splash.mp3';
import drip from '../assets/sfx/drip.mp3';
import hoseLoop from '../assets/sfx/hose.mp3';

const SRC = { boom, thump, slam, coins, register, whoosh, drum, splash, drip, hose: hoseLoop };
const buf = {};
let ctx = null, sfxBus = null, musBus = null, sfxOn = true, musOn = true, ready = false;
const last = {};

export function initAudio(opts) {
  sfxOn = opts.sfx !== false; musOn = opts.music !== false;
  unlockAudio();
  // iOS Safari only lets a context start inside touchend/click, not pointerdown: keep listening on every gesture type
  // until the context is actually running, then drop the listeners
  const EV = ['pointerdown', 'touchend', 'click', 'keydown'];
  const go = () => { ensure(); if (ctx.state === 'running') { EV.forEach(e => removeEventListener(e, go, true)); return; }
    ctx.resume().then(() => { if (ctx.state === 'running') EV.forEach(e => removeEventListener(e, go, true)); }, () => {}); };
  EV.forEach(e => addEventListener(e, go, true));
  document.addEventListener('visibilitychange', () => { if (!ctx) return; if (document.hidden) ctx.suspend(); else ctx.resume(); });
}
function ensure() {
  if (ctx) return;
  ctx = context();
  sfxBus = ctx.createGain(); sfxBus.gain.value = sfxOn ? 0.9 : 0; sfxBus.connect(ctx.destination);
  musBus = ctx.createGain(); musBus.gain.value = musOn ? 0.26 : 0; musBus.connect(ctx.destination);
  pmuted(!sfxOn); pvolume(0.55);
  for (const k in SRC) fetch(SRC[k]).then(r => r.arrayBuffer()).then(a => ctx.decodeAudioData(a)).then(b => { buf[k] = b; if (k === 'hose') useRecordedHose(); }).catch(() => { });
  ready = true;
  beds();
}
export function setSfx(on) { sfxOn = on; if (sfxBus) sfxBus.gain.value = on ? 0.9 : 0; pmuted(!on); }
export function setMusic(on) { musOn = on; if (musBus) musBus.gain.setTargetAtTime(on ? 0.26 : 0, ctx.currentTime, 0.1); }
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
const P = (n, o) => { try { if (sfxOn && ctx && ctx.state === 'running') return play(n, o); } catch (e) { } };
const jit = () => 0.92 + Math.random() * 0.16;

// --- continuous beds: the hose (a filtered rain loop) and the fire (crackle loop + low roar)
let hose = null, fire = null, roar = null;
function loopNode(buffer, gain, filt) {
  const s = ctx.createBufferSource(); s.buffer = buffer; s.loop = true;
  const g = ctx.createGain(); g.gain.value = 0;
  let n = s;
  if (filt) { const f = ctx.createBiquadFilter(); f.type = filt[0]; f.frequency.value = filt[1]; s.connect(f); n = f; }
  n.connect(g).connect(sfxBus); s.start();
  return { s, g, max: gain };
}
// once decoded, the hose bed switches from the synth placeholder to the loop built from the recorded splash
function useRecordedHose() {
  if (!hose || !buf.hose) return;
  const old = hose, rec = loopNode(buf.hose, 0.265, ['lowpass', 7000]);
  rec.g.gain.value = old.g.gain.value * 0.47; hose = rec;
  try { old.s.stop(); } catch (e) { }
}
function beds() {
  try {
    hose = loopNode(pbuf('rain-loop', 1), 0.57, ['bandpass', 2600]);
    fire = loopNode(pbuf('fire-crackle', 2), 0.27);
    // roar: low-passed noise
    const nb = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate), d = nb.getChannelData(0);
    let b = 0; for (let i = 0; i < d.length; i++) { b = (b + 0.02 * (Math.random() * 2 - 1)) / 1.02; d[i] = b * 3.5; }
    roar = loopNode(nb, 0.21, ['lowpass', 320]);
  } catch (e) { }
}
export function setBeds(spray, fireAmt, pressure = 1) {
  if (!ctx || !hose) return;
  const t = ctx.currentTime;
  hose.g.gain.setTargetAtTime(spray ? hose.max : 0, t, spray ? 0.03 : 0.08);
  hose.s.playbackRate.setTargetAtTime(0.9 + pressure * 0.1, t, 0.2);
  const f = Math.min(1, fireAmt);
  fire.g.gain.setTargetAtTime(f * fire.max, t, 0.3);
  roar.g.gain.setTargetAtTime(f * f * roar.max, t, 0.4);
}

// --- game events
export const sfx = {
  siren() { P('siren', { volume: 0.45 }); },
  engine() { P('engine-rev', { volume: 0.4, rate: jit() }); },
  park() { P('door-close', { volume: 0.55 }); },
  glass() { P('glass-break', { volume: 0.61, rate: jit(), voices: 3 }); },
  steam() { P('flamethrower', { volume: 0.19, rate: 2.2 + Math.random() * 0.4, cooldown: 0.12, voices: 2 }); sample('drip', 0.35, 0.8 + Math.random() * 0.5, 0.35); },
  splash() { sample('splash', 0.36, 0.85 + Math.random() * 0.35, 0.11); },
  spatter() { P('fireball', { volume: 0.35, rate: 1.4 * jit(), cooldown: 0.25 }); },
  backdraft() { P('fireball', { volume: 0.44, rate: 0.7 }); sample('whoosh', 0.39, 0.7, 0.3); sample('boom', 0.29, 0.8, 0.3); },
  explode() { sample('slam', 0.46, jit(), 0.1); P('explosion-big', { volume: 0.38 }); },
  burnthrough() { sample('thump', 1.25, jit() * 0.8, 0.3); },
  meow(sad) { P('cat-meow', { volume: 0.55, rate: sad ? 0.8 : jit() * 1.05, cooldown: 0.4 }); },
  saved() { P('cat-meow', { volume: 0.5, rate: 1.2 }); P('star', { volume: 0.38, rate: 1.1, delay: 0.12 }); },
  out() { P('level-up', { volume: 0.4 }); },
  ui() { P('click', { volume: 0.58 }); },
  nozzle() { P('equip', { volume: 0.45 }); },
  buy() { sample('register', 0.6, 1, 0.1); P('level-up', { volume: 0.4 }); },
  star(i) { P('star', { volume: 0.54, rate: 1 + i * 0.12 }); },
  starLost() { P('buzzer-wrong', { volume: 0.4, rate: 1.3 }); },
  win() { sample('coins', 0.7, 1, 0.3); P('level-complete', { volume: 0.5 }); },
  lose() { P('lose', { volume: 0.5 }); },
  go() { sample('drum', 0.7, 1, 0.3); },
  empty() { P('dry-fire', { volume: 0.35, cooldown: 0.6 }); },
};

// --- procedural music: one 16-bar song per district (A and B sections), scheduled ahead on the audio clock
// chords as semitone offsets from the key root; motif = chord-tone index per eighth (-1 = rest)
const SONGS = [
  { // Maple Lane: bright, bouncy
    bpm: 104, root: 48, lead: 'triangle', bass: 'triangle', swing: 0,
    A: [[0, 4, 7], [7, 11, 14], [9, 12, 16], [5, 9, 12]], B: [[5, 9, 12], [7, 11, 14], [4, 7, 11], [9, 12, 16]],
    motifA: [0, -1, 1, 2, -1, 1, 0, -1], motifB: [2, -1, 2, 1, 0, -1, 1, -1], bassP: [0, -1, -1, 0, 1, -1, 0, -1], drums: 'pop',
  },
  { // Old Town: warm, swung, jazzy
    bpm: 94, root: 50, lead: 'triangle', bass: 'triangle', swing: 0.18,
    A: [[2, 5, 9, 12], [7, 11, 14, 17], [0, 4, 7, 11], [9, 12, 16, 19]], B: [[5, 9, 12, 16], [4, 8, 11, 14], [2, 5, 9, 12], [7, 11, 14, 17]],
    motifA: [3, -1, 2, 1, -1, 2, -1, 0], motifB: [0, 1, 2, 3, -1, 2, 1, -1], bassP: [0, 1, 2, 1, 0, 1, 2, 3], drums: 'brush',
  },
  { // Dockside: minor, industrial pulse
    bpm: 112, root: 45, lead: 'triangle', bass: 'triangle', swing: 0,
    A: [[0, 3, 7], [8, 12, 15], [10, 14, 17], [0, 3, 7]], B: [[5, 8, 12], [8, 12, 15], [7, 10, 14], [7, 11, 14]],
    motifA: [0, -1, 0, 2, -1, 1, -1, -1], motifB: [2, -1, 1, -1, 0, -1, 1, 2], bassP: [0, 0, -1, 0, 0, -1, 0, 1], drums: 'metal',
  },
  { // Skyline: night drive arpeggios
    bpm: 100, root: 47, lead: 'triangle', bass: 'triangle', swing: 0, arp: true,
    A: [[0, 3, 7], [8, 12, 15], [3, 7, 10], [10, 14, 17]], B: [[5, 8, 12], [3, 7, 10], [8, 12, 15], [7, 11, 14]],
    motifA: [0, 1, 2, 1, 0, 1, 2, 1], motifB: [2, 1, 0, 1, 2, 1, 0, 2], bassP: [0, -1, 0, -1, 0, -1, 0, 0], drums: 'synth',
  },
];
let musTimer = null, nextT = 0, step = 0, song = SONGS[0];
export function startMusic(world) {
  ensure();
  const next = SONGS[world | 0] || SONGS[0];
  if (musTimer && next === song) return;
  song = next; step = 0;
  if (!musTimer) { nextT = ctx.currentTime + 0.1; musTimer = setInterval(schedule, 50); }
}
export function stopMusic() { clearInterval(musTimer); musTimer = null; }
function schedule() {
  if (!ctx || ctx.state !== 'running') { if (ctx) nextT = ctx.currentTime + 0.1; return; }
  const spb = 60 / song.bpm / 2; // eighth notes
  while (nextT < ctx.currentTime + 0.25) {
    const bar = (step >> 3) % 16, e = step % 8;
    const secB = bar >= 8, prog = secB ? song.B : song.A, ch = prog[bar % 4];
    const t = nextT + (e % 2 ? song.swing * spb : 0);
    const R = song.root;
    const bi = song.bassP[e]; if (bi >= 0) note(R - 12 + ch[bi % ch.length] % 12, t, spb * 0.9, 'bass');
    if (song.arp) note(R + 12 + ch[e % ch.length], t, spb * 0.7, 'arp');
    const m = (secB ? song.motifB : song.motifA)[e];
    if (m >= 0 && !(bar % 4 === 3 && e > 4)) note(R + 12 + ch[m % ch.length] + (m >= ch.length ? 12 : 0), t, spb * (e === 7 ? 1.6 : 0.9), 'lead');
    if (e === 0 && bar % 2 === 0) for (const k of ch) note(R + k, t, spb * 7, 'pad');
    drumHit(song.drums, e, t, bar);
    nextT += spb; step++;
  }
}
const f = m => 440 * Math.pow(2, (m - 69) / 12);
function note(m, t, d, kind) {
  const o = ctx.createOscillator(), g = ctx.createGain();
  o.frequency.value = f(m);
  let out = g;
  if (kind === 'bass') { o.type = song.bass; const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 700; o.connect(lp); lp.connect(g); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.42, t + 0.01); g.gain.exponentialRampToValueAtTime(0.01, t + d); }
  else if (kind === 'pad') { o.type = 'triangle'; o.connect(g); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.045, t + 0.3); g.gain.linearRampToValueAtTime(0.0, t + d); }
  else {
    o.type = kind === 'arp' ? 'sine' : song.lead; // soft, storybook timbres (triangle lead, sine arp)
    const lp = ctx.createBiquadFilter(); lp.type = 'lowpass';
    lp.frequency.setValueAtTime(kind === 'arp' ? 1800 : 2600, t); lp.frequency.exponentialRampToValueAtTime(450, t + d);
    o.connect(lp); lp.connect(g);
    const v = kind === 'arp' ? 0.06 : 0.13;
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(v, t + 0.006); g.gain.exponentialRampToValueAtTime(0.003, t + d);
  }
  out.connect(musBus); o.start(t); o.stop(t + d + 0.05);
}
function drumHit(kit, e, t, bar) {
  if (e === 0 || e === 4 || (kit === 'synth' && e === 6) || (kit === 'metal' && e === 3)) kick(t);
  if ((e === 2 || e === 6) && kit !== 'brush') snare(t, kit === 'metal' ? 0.5 : 0.35);
  if (kit === 'brush') { hat(t, e % 2 ? 0.25 : 0.5, 4000); if (e === 6) snare(t, 0.18); }
  else hat(t, e % 2 ? 0.45 : 0.15, kit === 'metal' ? 9000 : 7000);
  if (bar % 8 === 7 && e >= 5) snare(t, 0.3);
}
function kick(t) {
  const o = ctx.createOscillator(), g = ctx.createGain();
  o.frequency.setValueAtTime(120, t); o.frequency.exponentialRampToValueAtTime(42, t + 0.15);
  g.gain.setValueAtTime(0.7, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.22);
  o.connect(g).connect(musBus); o.start(t); o.stop(t + 0.25);
}
let noiseBuf = null;
function noise() { if (!noiseBuf) { noiseBuf = ctx.createBuffer(1, ctx.sampleRate * 0.25, ctx.sampleRate); const d = noiseBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; } return noiseBuf; }
function hat(t, v, hpf) {
  const s = ctx.createBufferSource(); s.buffer = noise();
  const hp = ctx.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = hpf;
  const g = ctx.createGain(); g.gain.setValueAtTime(0.16 * v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.05);
  s.connect(hp).connect(g).connect(musBus); s.start(t); s.stop(t + 0.06);
}
function snare(t, v) {
  const s = ctx.createBufferSource(); s.buffer = noise();
  const bp = ctx.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 1800; bp.Q.value = 0.7;
  const g = ctx.createGain(); g.gain.setValueAtTime(0.5 * v, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.16);
  s.connect(bp).connect(g).connect(musBus); s.start(t); s.stop(t + 0.18);
}
// test hook: which hose bed is live (0.42 = the recorded loop, 0.9 = the synth placeholder)
export const bedInfo = () => ({ hose: hose && hose.max, decoded: Object.keys(buf) });
