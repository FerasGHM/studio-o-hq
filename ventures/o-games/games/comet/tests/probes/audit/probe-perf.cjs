// Auditor probe: frame intervals (rAF) for 8 s with 4x CPU throttle (Chromebook-class proxy), levels 1-1, 3-15 and endless,
// at 1280x720@1, 390x844@3 (touch) and 800x450@2. Usage: node probe-perf.cjs <dist/index.html>
const { chromium } = require('playwright');
const file = process.argv[2];
(async () => {
  const b = await chromium.launch({ args: ['--disable-gpu-vsync'] });
  for (const [w, h, dpr, touch] of [[1280, 720, 1, false], [390, 844, 3, true], [800, 450, 2, false]]) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr, hasTouch: touch, isMobile: touch });
    const p = await ctx.newPage();
    const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    const cdp = await ctx.newCDPSession(p);
    await p.goto('file://' + file + '?level=45&dev');
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    await cdp.send('Emulation.setCPUThrottlingRate', { rate: +(process.env.CPU || 4) });
    for (const what of ['L45', 'endless']) {
      if (what === 'endless') { await p.evaluate(() => window.__game.startEndless()); await p.waitForTimeout(500); }
      const r = await p.evaluate(() => new Promise(res => { const d = []; let last = performance.now(); const t0 = last; const f = now => { d.push(now - last); last = now; if (now - t0 < 8000) requestAnimationFrame(f); else res(d); }; requestAnimationFrame(f); }));
      r.sort((a, b) => a - b);
      const q = x => +r[Math.floor(r.length * x)].toFixed(1);
      console.log(JSON.stringify({ viewport: `${w}x${h}@${dpr}`, cpu: '4x', scene: what, frames: r.length, median: q(0.5), p95: q(0.95), p99: q(0.99), max: +r[r.length - 1].toFixed(1), over20ms: r.filter(x => x > 20).length }));
    }
    if (errs.length) console.log('errors', errs);
    await ctx.close();
  }
  await b.close();
})();
