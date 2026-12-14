// All sound is synthesized at runtime (no audio files, nothing to license).
let curBus = null; // per-sound trim bus while an SFX is being built
let ctx = null, master, sfxBus, musicBus, verb, noiseBuf;
let sfxOn = true, musicOn = true, sdkMuted = false;
let musicTimer = null, musicWorld = -1, nextBar = 0, bar = 0;

export function initAudio() {
  if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
  const AC = window.AudioContext || window.webkitAudioContext;
  if (!AC) return;
  ctx = new AC();
  // brickwall-style limiter on the whole mix so true peak stays under -3 dBTP (Auditor 13 Dec)
  const lim = ctx.createDynamicsCompressor(); lim.threshold.value = -6; lim.knee.value = 0; lim.ratio.value = 20; lim.attack.value = 0.001; lim.release.value = 0.12;
  const out = ctx.createGain(); out.gain.value = 0.8;
  master = ctx.createGain(); master.connect(lim).connect(out).connect(ctx.destination);
  const comp = ctx.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 4; comp.connect(master);
  sfxBus = ctx.createGain(); sfxBus.connect(comp);
  musicBus = ctx.createGain(); musicBus.gain.value = 0.0; musicBus.connect(comp);
  // simple feedback delay as "space"
  verb = ctx.createDelay(1); verb.delayTime.value = 0.28;
  const fb = ctx.createGain(); fb.gain.value = 0.32; const lp = ctx.createBiquadFilter(); lp.frequency.value = 2200;
  verb.connect(lp).connect(fb).connect(verb); lp.connect(comp);
  noiseBuf = ctx.createBuffer(1, ctx.sampleRate * 0.6, ctx.sampleRate);
  const d = noiseBuf.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  applyVolumes();
}
export function resumeAudio() { if (ctx && ctx.state === 'suspended') ctx.resume(); }
export function setPrefs(sfx, music) { sfxOn = sfx; musicOn = music; applyVolumes(); }
export function setSdkMuted(m) { sdkMuted = m; applyVolumes(); }
let adPause = false;
export function setAdPause(p) { adPause = p; applyVolumes(); }
function applyVolumes() {
  if (!ctx) return;
  const t = ctx.currentTime, on = !sdkMuted && !adPause;
  master.gain.setTargetAtTime(on ? 0.9 : 0, t, 0.05);
  sfxBus.gain.setTargetAtTime(sfxOn ? 1 : 0, t, 0.03);
  musicBus.gain.setTargetAtTime(musicOn ? MUSIC_GAIN : 0, t, 0.3);
}

function tone(f, { d = 0.15, type = 'sine', v = 0.2, to = 0, at = 0, a = 0.005, bus = curBus || sfxBus, send = 0.25, q = 0 } = {}) {
  if (!ctx) return;
  const t = ctx.currentTime + at;
  const o = ctx.createOscillator(), g = ctx.createGain();
  o.type = type; o.frequency.setValueAtTime(f, t);
  if (to) o.frequency.exponentialRampToValueAtTime(to, t + d);
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(v, t + a); g.gain.exponentialRampToValueAtTime(0.0001, t + d);
  let node = o;
  if (q) { const f2 = ctx.createBiquadFilter(); f2.type = 'lowpass'; f2.frequency.value = q; o.connect(f2); node = f2; }
  node.connect(g); g.connect(bus);
  if (send) { const s = ctx.createGain(); s.gain.value = send; g.connect(s); s.connect(verb); }
  o.start(t); o.stop(t + d + 0.05);
}
function noise({ d = 0.2, v = 0.2, f = 1200, to = 0, type = 'bandpass', at = 0, q = 1 } = {}) {
  if (!ctx) return;
  const t = ctx.currentTime + at;
  const s = ctx.createBufferSource(); s.buffer = noiseBuf;
  const fl = ctx.createBiquadFilter(); fl.type = type; fl.frequency.setValueAtTime(f, t); fl.Q.value = q;
  if (to) fl.frequency.exponentialRampToValueAtTime(to, t + d);
  const g = ctx.createGain(); g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.0001, t + d);
  s.connect(fl).connect(g).connect(curBus || sfxBus); s.start(t); s.stop(t + d + 0.05);
}

const PENTA = [0, 2, 4, 7, 9];
const note = (n, base = 440) => base * Math.pow(2, n / 12);
const scaleNote = (i, root = -9) => { const o = Math.floor(i / 5); return note(root + PENTA[((i % 5) + 5) % 5] + 12 * o); };

export const sfx = {
  launch() { noise({ d: 0.18, v: 0.12, f: 900, to: 3200, q: 0.8 }); tone(330, { d: 0.12, type: 'triangle', v: 0.06, to: 660, send: 0 }); },
  catch(combo = 1) { const i = Math.min(14, combo + 4); tone(scaleNote(i), { d: 0.35, type: 'triangle', v: 0.18 }); tone(scaleNote(i) * 2, { d: 0.2, v: 0.05, at: 0.01 }); },
  star(n = 1) { [0, 4, 7].forEach((s, k) => tone(note(3 + s + n * 2), { d: 0.4, type: 'sine', v: 0.12, at: k * 0.05, send: 0.5 })); },
  die() { noise({ d: 0.35, v: 0.3, f: 600, to: 120, type: 'lowpass', q: 0.5 }); tone(160, { d: 0.35, type: 'sawtooth', v: 0.08, to: 40, q: 800, send: 0 }); },
  clear() { [0, 4, 7, 12, 16].forEach((s, k) => tone(note(s - 5), { d: 0.6, type: 'triangle', v: 0.14, at: k * 0.07, send: 0.5 })); },
  warp() { tone(200, { d: 0.35, type: 'sine', v: 0.15, to: 1600 }); noise({ d: 0.3, v: 0.08, f: 400, to: 4000 }); },
  click() { tone(880, { d: 0.06, type: 'triangle', v: 0.08, send: 0 }); },
  unlock() { [0, 7, 12, 19].forEach((s, k) => tone(note(s), { d: 0.5, type: 'sine', v: 0.12, at: k * 0.08, send: 0.6 })); },
  deny() { tone(150, { d: 0.12, type: 'square', v: 0.05, q: 900, send: 0 }); },
};

// Loudness trims in dB, measured with tests/probes/loudness.mjs (EBU R128 momentary max).
// Target: every SFX at -18 +-3 LUFS momentary, music bed at about -24 LUFS integrated.
const TRIM = JSON.parse('{"launch": 21, "catch": 9.8, "star": 6.6, "die": 16.4, "clear": 4, "warp": 10.3, "click": 17.7, "unlock": 4.6, "deny": 17.8}');
const MUSIC_GAIN = 1.4;
const trimBus = {};
for (const name of Object.keys(sfx)) {
  const play = sfx[name];
  sfx[name] = (...a) => {
    if (!ctx) return;
    if (!trimBus[name]) { trimBus[name] = ctx.createGain(); trimBus[name].gain.value = Math.pow(10, (TRIM[name] || 0) / 20); trimBus[name].connect(sfxBus); }
    curBus = trimBus[name]; try { play(...a); } finally { curBus = null; }
  };
}

// ---- Music: a slow generative loop per world (chords + soft arpeggio) ----
const SONGS = [
  { bpm: 84, root: -9, chords: [[0, 4, 7, 11], [-3, 0, 4, 7], [5, 9, 12, 16], [2, 5, 9, 12]] },     // warm major 7ths
  { bpm: 76, root: -7, chords: [[0, 3, 7, 10], [-4, 0, 3, 7], [-2, 2, 5, 9], [-5, -1, 2, 5]] },     // dreamy minor
  { bpm: 92, root: -10, chords: [[0, 7, 14, 15], [-2, 5, 12, 14], [-4, 3, 10, 12], [-5, 2, 9, 10]] }, // open, icy
];
export function playMusic(world) {
  if (!ctx) return;
  if (musicWorld === world && musicTimer) return;
  musicWorld = world; bar = 0; nextBar = ctx.currentTime + 0.1;
  if (!musicTimer) musicTimer = setInterval(schedule, 200);
}
export function stopMusic() { clearInterval(musicTimer); musicTimer = null; musicWorld = -1; }
function schedule() {
  if (!ctx || ctx.state !== 'running') return;
  const song = SONGS[musicWorld] || SONGS[0];
  const beat = 60 / song.bpm, barLen = beat * 4;
  while (nextBar < ctx.currentTime + 0.6) {
    const ch = song.chords[bar % song.chords.length];
    const t0 = nextBar - ctx.currentTime;
    // pad
    for (const n of ch) padNote(note(song.root + n - 12), t0, barLen * 1.05);
    // arpeggio, 8th notes, gently varied
    for (let i = 0; i < 8; i++) {
      if ((bar + i) % 7 === 3) continue;
      const n = ch[(i * 3 + bar) % ch.length] + (i % 4 === 3 ? 12 : 0);
      tone(note(song.root + n + 12), { d: beat * 0.9, type: 'sine', v: 0.05, at: t0 + i * beat / 2, bus: musicBus, send: 0.5, a: 0.01 });
    }
    // soft bass
    tone(note(song.root + ch[0] - 24), { d: barLen * 0.9, type: 'triangle', v: 0.11, at: t0, bus: musicBus, send: 0, a: 0.05 });
    nextBar += barLen; bar++;
  }
}
function padNote(f, at, d) {
  const t = ctx.currentTime + at;
  const o = ctx.createOscillator(), o2 = ctx.createOscillator(), g = ctx.createGain(), lp = ctx.createBiquadFilter();
  o.type = 'sawtooth'; o2.type = 'sawtooth'; o.frequency.value = f; o2.frequency.value = f * 1.004;
  lp.type = 'lowpass'; lp.frequency.value = 700; lp.Q.value = 0.3;
  g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(0.025, t + d * 0.35); g.gain.linearRampToValueAtTime(0.0001, t + d);
  o.connect(lp); o2.connect(lp); lp.connect(g); g.connect(musicBus);
  const s = ctx.createGain(); s.gain.value = 0.4; g.connect(s); s.connect(verb);
  o.start(t); o2.start(t); o.stop(t + d + 0.1); o2.stop(t + d + 0.1);
}
