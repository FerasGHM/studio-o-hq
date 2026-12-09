// Frame-time probe under CPU throttling: node tools/perf.cjs <level> <w>x<h> <throttle> <dpr>
const { chromium } = require('playwright'); const path = require('path');
(async () => {
  const [lvl = '3-10', size = '1280x720', thr = '4', dpr = '1'] = process.argv.slice(2); const [w, h] = size.split('x').map(Number);
  const b = await chromium.launch(); const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: +dpr }); const p = await ctx.newPage();
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + path.resolve('dist/index.html') + '?e2e' + (process.env.Q || '')); await p.waitForTimeout(500);
  const cdp = await ctx.newCDPSession(p); await cdp.send('Emulation.setCPUThrottlingRate', { rate: +thr });
  await p.evaluate(l => { const E = window.__echo; E.playLevel(E.LEVELS.find(x => x.id === l)); E.doPing(); let lp = 0;
    window.__auto = setInterval(() => { const S = E.S; if (!S || S.done) return; const c = S.cave, u = S.bat.u + 70; E.setTarget((c.T(u) + c.B(u)) / 2); if (S.t - lp > 0.7) { lp = S.t; E.doPing(); } }, 20);
    window.__ft = []; let last = performance.now(); const f = t => { window.__ft.push(t - last); last = t; requestAnimationFrame(f); }; requestAnimationFrame(f); }, lvl);
  await p.waitForTimeout(8000);
  const ft = await p.evaluate(() => window.__ft.slice(20)); ft.sort((a, b) => a - b);
  const q = x => ft[Math.floor(ft.length * x)].toFixed(1);
  console.log(`${lvl} ${size} dpr${dpr} cpu x${thr}: frames ${ft.length} median ${q(0.5)} ms p90 ${q(0.9)} ms p99 ${q(0.99)} ms`);
  await b.close();
})();
