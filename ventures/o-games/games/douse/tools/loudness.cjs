// Measures in-game loudness of every sound as the player hears it (after the game's own gains and buses).
// Taps the AudioContext destination in headless Chromium, plays each sfx / bed / music alone, and writes
// mono float32 captures to <out>/<name>.f32; tools/lufs.py turns them into BS.1770 loudness.
// node tools/loudness.cjs [outdir]
const { chromium } = require('playwright'); const fs = require('fs'); const path = require('path');
const out = process.argv[2] || '/tmp/loud'; fs.mkdirSync(out, { recursive: true });
const tap = () => {
  window.__rec = []; window.__recOn = false;
  const taps = new WeakMap(); const orig = AudioNode.prototype.connect;
  const getTap = ctx => {
    if (taps.has(ctx)) return taps.get(ctx);
    const sp = ctx.createScriptProcessor(4096, 2, 2);
    sp.onaudioprocess = e => { if (!window.__recOn) return; const L = e.inputBuffer.getChannelData(0), R = e.inputBuffer.getChannelData(1); const m = new Float32Array(L.length); for (let i = 0; i < L.length; i++) m[i] = (L[i] + R[i]) / 2; window.__rec.push(m); };
    taps.set(ctx, sp); const sink = ctx.createGain(); sink.gain.value = 0; orig.call(sp, sink); orig.call(sink, ctx.destination);
    window.__sr = ctx.sampleRate; return sp;
  };
  AudioNode.prototype.connect = function (dest, ...r) {
    const res = orig.call(this, dest, ...r);
    if (dest instanceof AudioDestinationNode) orig.call(this, getTap(dest.context));
    return res;
  };
};
const ONE = ['siren', 'engine', 'park', 'glass', 'steam', 'splash', 'spatter', 'backdraft', 'explode', 'burnthrough', 'meow', 'saved', 'out', 'ui', 'nozzle', 'buy', 'star', 'starLost', 'win', 'lose', 'go', 'empty'];
(async () => {
  const b = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
  const p = await b.newPage({ viewport: { width: 960, height: 540 } });
  p.on('pageerror', e => console.log('pageerror', e.message)); p.on('console', m => { if (m.type() === 'error') console.log('console', m.text()); });
  await p.addInitScript(tap);
  await p.goto('file://' + path.resolve(__dirname, '../dist/preview/index.html'));
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
  await p.mouse.click(5, 5); // a gesture: starts the context exactly as a player does
  await p.evaluate(() => { window.__game.showMap(); window.__audioProbe = 1; }); // the probe owns the beds from here
  await p.evaluate(() => { const a = window.__game.audio; a.setMusic(false); a.setBeds(false, 0); });
  await p.waitForTimeout(5000); // samples decode (the recorded hose loop replaces the synth one)
  const grab = async (name, fn, secs) => {
    await p.evaluate(() => { window.__rec = []; window.__recOn = true; });
    await p.evaluate(fn); await p.waitForTimeout(secs * 1000);
    const data = await p.evaluate(() => { window.__recOn = false; const n = window.__rec.reduce((s, a) => s + a.length, 0), o = new Float32Array(n); let k = 0; for (const a of window.__rec) { o.set(a, k); k += a.length; } return { sr: window.__sr, b: Array.from(o) }; });
    fs.writeFileSync(`${out}/${name}.f32`, Buffer.from(new Float32Array(data.b).buffer)); fs.writeFileSync(`${out}/sr.txt`, String(data.sr));
  };
  for (const n of ONE) await grab('sfx-' + n, `window.__game.audio.sfx.${n}(${n === 'star' ? 1 : ''})`, 2.2);
  await grab('bed-hose', 'window.__game.audio.setBeds(true, 0, 1)', 8); await p.evaluate(() => window.__game.audio.setBeds(false, 0)); await p.waitForTimeout(800);
  await grab('bed-fire', 'window.__game.audio.setBeds(false, 1, 1)', 8); await p.evaluate(() => window.__game.audio.setBeds(false, 0)); await p.waitForTimeout(1500);
  for (const w of [0, 1, 2, 3]) { await p.evaluate(w => { const a = window.__game.audio; a.setMusic(true); a.startMusic(w); }, w); await grab('music-' + w, '0', 8); }
  await b.close();
})();
