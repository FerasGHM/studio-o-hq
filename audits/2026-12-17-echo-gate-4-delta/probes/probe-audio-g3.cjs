// Gate-3 variant of probe-audio.cjs: part B uses the normaliser formula shipped since e01182e (gain capped at 0.94/peak). Part A unchanged.
// Auditor audio probe (gate 2). Independent of the builder's tools/loudness.cjs:
//  A. Renders each event through the game's own chain (window.__echo.audio.render, OfflineAudioContext) with several
//     argument sets (near/far drip, each star, other crystal notes and worlds), and measures it three ways:
//     K-weighted max momentary (400 ms), K-weighted max over 100 ms windows (short sounds), and unweighted max 400 ms RMS.
//     K-weighting here is a bilinear-transform design computed from the BS.1770 analog prototype at 48 kHz, not the
//     builder's coefficient table.
//  B. Clipping in the sample normaliser: decodes each bundled mp3 and applies the same scaling as audio.js norm()
//     (loudest 50 ms RMS -> -12 dBFS, then clamp to [-1, 1]); reports how many samples get clamped.
// node probe-audio.cjs <gameDir>
const { chromium } = require('playwright'); const path = require('path'); const fs = require('fs');
const dir = process.argv[2];
const EV = [['ping', [false]], ['ping', [true]], ['crystal', [2, 0, 0]], ['crystal', [6, 0, 2]], ['crystal', [0, 0, 3]], ['drip', [0, 0]], ['drip', [0, 1]], ['moth', [0]], ['luna', [0]], ['empty', []], ['die', []],
  ['crack', [0]], ['fall', [0]], ['shatter', [0]], ['win', []], ['star', [0]], ['star', [1]], ['star', [2]], ['ui', []], ['spider', [0]], ['echo', [12, 0, 100, 1]], ['echo', [40, 0, 300, 1]], ['flap', [0]]];
(async () => {
  const b = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
  const p = await b.newPage(); await p.route('**/sdk.crazygames.com/**', r => r.abort());
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + path.resolve(dir, 'dist/index.html') + '?e2e'); await p.waitForSelector('#play');
  await p.evaluate(() => window.__echo.audio.unlock()); await p.waitForTimeout(1500);
  const sfx = {}; for (const f of fs.readdirSync(path.join(dir, 'assets/sfx')).filter(f => f.endsWith('.mp3'))) sfx[f] = fs.readFileSync(path.join(dir, 'assets/sfx', f)).toString('base64');
  const res = await p.evaluate(async ([list, sfx]) => {
    const fs = 48000;
    // BS.1770 K-weighting from the analog prototype (shelf: f0 1681.97 Hz, G 3.99984 dB, Q 0.7072; HP: f0 38.1355 Hz, Q 0.5003)
    const shelf = () => { const f0 = 1681.974450955533, G = 3.999843853973347, Q = 0.7071752369554196, K = Math.tan(Math.PI * f0 / fs), Vh = Math.pow(10, G / 20), Vb = Math.pow(Vh, 0.4996667741545416), a0 = 1 + K / Q + K * K;
      return [(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]; };
    const hp = () => { const f0 = 38.13547087602444, Q = 0.5003270373238773, K = Math.tan(Math.PI * f0 / fs), a0 = 1 + K / Q + K * K; return [1, -2, 1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0]; };
    const filt = (x, [b0, b1, b2, a1, a2]) => { const y = new Float32Array(x.length); let x1 = 0, x2 = 0, y1 = 0, y2 = 0; for (let i = 0; i < x.length; i++) { const v = b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v; } return y; };
    const S = shelf(), H = hp();
    const maxWin = (chs, W) => { const cs = chs.map(y => { const s = new Float64Array(y.length + 1); for (let i = 0; i < y.length; i++) s[i + 1] = s[i] + y[i] * y[i]; return s; }); let m = -Infinity; for (let i = 0; i + W <= chs[0].length; i += 480) { let z = 0; for (const s of cs) z += (s[i + W] - s[i]) / W; if (z > 0) m = Math.max(m, -0.691 + 10 * Math.log10(z)); } return m; };
    const out = [];
    for (const [n, a] of list) {
      const buf = await window.__echo.audio.render(n, a, 3.5); const raw = [0, 1].map(c => buf.getChannelData(c)); const kw = raw.map(x => filt(filt(x, S), H));
      let pk = 0; for (const x of raw) for (const v of x) pk = Math.max(pk, Math.abs(v));
      out.push({ ev: n + JSON.stringify(a), kM400: +maxWin(kw, 19200).toFixed(1), kM100: +maxWin(kw, 4800).toFixed(1), rms400: +(maxWin(raw, 19200) + 0.691).toFixed(1), peak: +(20 * Math.log10(pk)).toFixed(1) });
    }
    const ctx = new OfflineAudioContext(1, 48000, 48000), clip = [];
    for (const [f, b64] of Object.entries(sfx)) {
      const bin = atob(b64), u = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);
      const bb = await ctx.decodeAudioData(u.buffer); const w = Math.floor(bb.sampleRate * 0.05); let best = 1e-9, pk = 0, n = 0, tot = 0;
      for (let c = 0; c < bb.numberOfChannels; c++) { const d = bb.getChannelData(c); let acc = 0; for (let i = 0; i < d.length; i++) { acc += d[i] * d[i]; if (i >= w) acc -= d[i - w] * d[i - w]; if (i >= w - 1) best = Math.max(best, acc / w); pk = Math.max(pk, Math.abs(d[i])); } }
      const k = Math.min(Math.pow(10, -12 / 20) / Math.sqrt(best), 0.94 / pk); // g3: the shipped audio.js norm() (peak cap 0.94) since e01182e
      for (let c = 0; c < bb.numberOfChannels; c++) { const d = bb.getChannelData(c); tot += d.length; for (let i = 0; i < d.length; i++) if (Math.abs(d[i] * k) > 1) n++; }
      clip.push({ file: f, gainDb: +(20 * Math.log10(k)).toFixed(1), peakAfterDb: +(20 * Math.log10(pk * k)).toFixed(1), clampedSamples: n, of: tot });
    }
    return { out, clip };
  }, [EV, sfx]);
  const ev = res.out.filter(r => !/^(echo|flap)/.test(r.ev));
  for (const key of ['kM400', 'kM100', 'rms400']) { const v = ev.map(r => r[key]).sort((x, y) => x - y), med = v[v.length >> 1]; const outl = ev.filter(r => Math.abs(r[key] - med) > 3).map(r => r.ev + ' ' + (r[key] - med).toFixed(1)); console.log(`${key}: median ${med}, spread ${(v[v.length - 1] - v[0]).toFixed(1)} LU, outside ±3: ${outl.length ? outl.join(', ') : 'none'}`); }
  for (const r of res.out) console.log(JSON.stringify(r));
  for (const c of res.clip) console.log('normaliser', JSON.stringify(c));
  console.log(errs.length ? 'ERRORS ' + errs.join(' | ') : 'no page errors');
  await b.close();
})();
