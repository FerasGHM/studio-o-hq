// Renders every game sound through the real mix chain (OfflineAudioContext, 48 kHz) and reports
// max momentary loudness (BS.1770 K-weighting, 400 ms windows) in LUFS. node tools/loudness.cjs
const { chromium } = require('playwright'); const path = require('path');
const EVENTS = [
  ['ping', [false]], ['crystal', [2, 0, 0]], ['drip', [0, 1]], ['moth', [0]], ['luna', [0]], ['empty', []], ['die', []],
  ['crack', [0]], ['fall', [0]], ['shatter', [0]], ['win', []], ['star', [1]], ['ui', []], ['spider', [0]],
];
const LAYERS = [['echo', [12, 0, 100, 1]], ['echo', [12, 0, 600, 1]], ['flap', [0]]];
(async () => {
  const b = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
  const p = await b.newPage(); await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + path.resolve('dist/index.html') + '?e2e'); await p.waitForSelector('#play');
  await p.evaluate(() => window.__echo.audio.unlock()); await p.waitForTimeout(1500);
  const res = await p.evaluate(async (list) => {
    // K-weighting biquads at 48 kHz (ITU-R BS.1770-4)
    const pre = [1.53512485958697, -2.69169618940638, 1.19839281085285, -1.69065929318241, 0.73248077421585];
    const rlb = [1.0, -2.0, 1.0, -1.99004745483398, 0.99007225036621];
    const filt = (x, [b0, b1, b2, a1, a2]) => { const y = new Float32Array(x.length); let x1 = 0, x2 = 0, y1 = 0, y2 = 0; for (let i = 0; i < x.length; i++) { const v = b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v; } return y; };
    const out = [];
    for (const [n, a] of list) {
      const buf = await window.__echo.audio.render(n, a, 3.5), W = 19200, hop = 4800;
      const ch = [0, 1].map(c => { const y = filt(filt(buf.getChannelData(c), pre), rlb); const s = new Float64Array(y.length + 1); for (let i = 0; i < y.length; i++) s[i + 1] = s[i] + y[i] * y[i]; return s; });
      let m = -Infinity, pk = 0; for (let c = 0; c < 2; c++) { const d = buf.getChannelData(c); for (let i = 0; i < d.length; i++) pk = Math.max(pk, Math.abs(d[i])); }
      for (let i = 0; i + W <= buf.length; i += hop) { const z = (ch[0][i + W] - ch[0][i] + ch[1][i + W] - ch[1][i]) / W; if (z > 0) m = Math.max(m, -0.691 + 10 * Math.log10(z)); }
      out.push([n + (n === 'echo' ? '@' + a[2] : ''), m, 20 * Math.log10(pk)]);
    }
    return out;
  }, EVENTS.concat(LAYERS));
  const ev = res.slice(0, EVENTS.length), med = ev.map(r => r[1]).sort((x, y) => x - y)[Math.floor(ev.length / 2)];
  let bad = 0;
  for (const [n, m, pk] of res) { const d = m - med, layer = res.indexOf(res.find(r => r[0] === n)) >= EVENTS.length; const okk = layer || Math.abs(d) <= 3; if (!okk) bad++;
    console.log(`${n.padEnd(10)} ${m.toFixed(1).padStart(6)} LUFS-M  ${(d >= 0 ? '+' : '') + d.toFixed(1).padStart(5)} LU  peak ${pk.toFixed(1)} dBFS ${layer ? '(layer)' : okk ? 'ok' : 'OUT'}`); }
  console.log(`median event ${med.toFixed(1)} LUFS-M; ${bad ? bad + ' events outside ±3 LU' : 'all events within ±3 LU'}`);
  await b.close(); process.exit(bad ? 1 : 0);
})();
