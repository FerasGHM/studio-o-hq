// Auditor probe: loudness from raw PCM (no codec). Taps the game's AudioContext destination with a ScriptProcessor,
// writes 32-bit float WAV, measures with ffmpeg ebur128 (true peak). Includes a 997 Hz sine at -20 dBFS through the same tap
// to validate the chain (expected about -23 LUFS integrated for a mono-equal stereo sine at -20 dBFS peak... see log).
// Usage: node probe-loudness-pcm.cjs <dist/index.html> <outdir>
const { chromium } = require('playwright');
const fs = require('fs'); const { execSync } = require('child_process');
const file = process.argv[2], outdir = process.argv[3];
function wav(chs, sr) {
  const n = chs[0].length, buf = Buffer.alloc(44 + n * 8);
  buf.write('RIFF', 0); buf.writeUInt32LE(36 + n * 8, 4); buf.write('WAVEfmt ', 8); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(3, 20); buf.writeUInt16LE(2, 22);
  buf.writeUInt32LE(sr, 24); buf.writeUInt32LE(sr * 8, 28); buf.writeUInt16LE(8, 32); buf.writeUInt16LE(32, 34); buf.write('data', 36); buf.writeUInt32LE(n * 8, 40);
  for (let i = 0; i < n; i++) { buf.writeFloatLE(chs[0][i], 44 + i * 8); buf.writeFloatLE(chs[1][i], 48 + i * 8); }
  return buf;
}
function meter(f) {
  const out = execSync(`ffmpeg -nostats -i ${f} -af ebur128=peak=true -f null - 2>&1`).toString();
  const I = +(out.split('Summary:')[1].match(/I:\s+(-?[\d.]+) LUFS/) || [])[1];
  const M = [...out.matchAll(/ M:\s*(-?[\d.]+)/g)].map(m => +m[1]).filter(Number.isFinite);
  const tp = +(out.split('Summary:')[1].match(/Peak:\s+(-?[\d.]+) dBFS/) || [])[1];
  return { I, maxM: Math.max(...M), truePeak: tp };
}
(async () => {
  const b = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
  const p = await b.newPage();
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(() => {
    const AC = window.AudioContext;
    window.AudioContext = class extends AC {
      get destination() {
        if (!this._tap) {
          this._tap = this.createGain(); this._tap.connect(super.destination);
          const sp = this.createScriptProcessor(4096, 2, 2); this._tap.connect(sp); sp.connect(super.destination);
          window.__pcm = null; window.__sr = this.sampleRate; window.__ac = this;
          sp.onaudioprocess = e => { if (window.__pcm) { window.__pcm[0].push(new Float32Array(e.inputBuffer.getChannelData(0))); window.__pcm[1].push(new Float32Array(e.inputBuffer.getChannelData(1))); } };
        }
        return this._tap;
      }
    };
    window.__rec = ms => new Promise(res => { window.__pcm = [[], []]; setTimeout(() => { const d = window.__pcm; window.__pcm = null; const cat = a => { const n = a.reduce((s, x) => s + x.length, 0), o = new Array(n); let k = 0; for (const x of a) for (const v of x) o[k++] = v; return o; }; res([cat(d[0]), cat(d[1])]); }, ms); });
  });
  await p.goto('file://' + file);
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  await p.evaluate(() => window.__game.press());
  await p.evaluate(() => { window.__game.st.mode = 'fly'; });
  const res = {};
  const grab = async (name, ms, during) => {
    const rec = p.evaluate(ms => window.__rec(ms), ms);
    if (during) await during();
    const chs = await rec; const sr = await p.evaluate(() => window.__sr);
    const f = `${outdir}/${name}.wav`; fs.writeFileSync(f, wav(chs, sr)); res[name] = meter(f); fs.unlinkSync(f);
    console.log(name, JSON.stringify(res[name]));
  };
  // reference: 997 Hz sine, amplitude 0.1 (-20 dBFS) on both channels through the game's destination tap
  await p.evaluate(() => window.__game.audio.setPrefs(false, false));
  await p.waitForTimeout(1500);
  await grab('ref-997Hz-minus20dBFS', 6000, async () => { await p.evaluate(() => { const ac = window.__ac, o = ac.createOscillator(), g = ac.createGain(); o.frequency.value = 997; g.gain.value = 0.1; o.connect(g); g.connect(ac.destination); o.start(); o.stop(ac.currentTime + 6.5); }); });
  for (const w of [0, 1, 2]) {
    await p.evaluate(w => { const a = window.__game.audio; a.setPrefs(false, true); a.playMusic(w); }, w);
    await p.waitForTimeout(3000);
    await grab('music-world' + (w + 1), 20000);
  }
  await p.evaluate(() => window.__game.audio.setPrefs(true, false));
  await p.waitForTimeout(2000);
  for (const name of ['launch', 'catch', 'star', 'die', 'clear', 'warp', 'click', 'unlock', 'deny']) {
    await grab('sfx-' + name, 4200, async () => { await p.waitForTimeout(200); for (let i = 0; i < 4; i++) { await p.evaluate(n => window.__game.audio.sfx[n](), name); await p.waitForTimeout(900); } });
  }
  console.log(JSON.stringify(res));
  await b.close();
})();
