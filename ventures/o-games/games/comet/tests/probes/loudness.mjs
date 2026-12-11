// Gate probe: measure audio loudness (EBU R128, LUFS) of each world's music and of every SFX, from the real build.
// Taps the game's output in headless Chromium, records it, and measures it with ffmpeg's ebur128 filter.
import { createRequire } from 'module';
import { writeFileSync } from 'fs';
import { execSync } from 'child_process';
import { fileURLToPath } from 'url';
const { chromium } = createRequire(import.meta.url)('playwright');
const root = fileURLToPath(new URL('../../', import.meta.url));
const b = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
const p = await b.newPage();
await p.route('**/sdk.crazygames.com/**', r => r.abort());
await p.addInitScript(() => {
  const AC = window.AudioContext;
  window.AudioContext = class extends AC {
    get destination() {
      if (!this._tap) { this._tap = this.createGain(); this._tap.connect(super.destination); window.__recDest = this.createMediaStreamDestination(); this._tap.connect(window.__recDest); }
      return this._tap;
    }
  };
  window.__record = ms => new Promise(res => {
    const r = new MediaRecorder(window.__recDest.stream, { mimeType: 'audio/webm;codecs=opus', audioBitsPerSecond: 256000 });
    const chunks = []; r.ondataavailable = e => chunks.push(e.data);
    r.onstop = async () => { const buf = new Uint8Array(await new Blob(chunks).arrayBuffer()); let s = ''; for (let i = 0; i < buf.length; i += 0x8000) s += String.fromCharCode(...buf.subarray(i, i + 0x8000)); res(btoa(s)); };
    r.start(); setTimeout(() => r.stop(), ms);
  });
});
await p.goto('file://' + root + 'dist/index.html');
await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
await p.evaluate(() => window.__game.press()); // first gesture: creates the AudioContext
await p.evaluate(() => { const g = window.__game; g.st.mode = 'fly'; }); // keep the comet from playing level sounds
function lufs(b64, name) {
  const f = `/tmp/loud-${name}.webm`; writeFileSync(f, Buffer.from(b64, 'base64'));
  const out = execSync(`ffmpeg -nostats -i ${f} -af ebur128=peak=true -f null - 2>&1`).toString();
  const I = +(out.split("Summary:")[1].match(/I:\s+(-?[\d.]+) LUFS/) || [])[1], M = [...out.matchAll(/ M:\s*(-?[\d.]+)/g)].map(m => +m[1]).filter(Number.isFinite);
  const peak = +(out.match(/Peak:\s+(-?[\d.]+) dBFS/) || [])[1];
  return { I, maxM: Math.max(...M), peak };
}
const res = { music: {}, sfx: {} };
for (const w of [0, 1, 2]) {
  await p.evaluate(w => { const a = window.__game.audio; a.setPrefs(false, true); a.playMusic(w); }, w);
  await p.waitForTimeout(2500); // fade in
  res.music['world' + (w + 1)] = lufs(await p.evaluate(() => window.__record(16000)), 'music' + w);
}
await p.evaluate(() => { const a = window.__game.audio; a.setPrefs(true, false); });
await p.waitForTimeout(1500);
for (const name of ['launch', 'catch', 'star', 'die', 'clear', 'warp', 'click', 'unlock', 'deny']) {
  const rec = p.evaluate(() => window.__record(4000));
  await p.waitForTimeout(300);
  // play the sound 4 times so momentary loudness (400 ms window) catches it
  for (let i = 0; i < 4; i++) { await p.evaluate(n => window.__game.audio.sfx[n](), name); await p.waitForTimeout(800); }
  res.sfx[name] = lufs(await rec, 'sfx-' + name);
}
console.log(JSON.stringify(res, null, 1));
await b.close();
