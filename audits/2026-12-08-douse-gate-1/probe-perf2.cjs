// Auditor probe v2: frame times with no bot logic in the page (aim held on the building, spraying),
// plus the cost of the sim alone (ms per 60 Hz step) and a canvas-only calibration page.
const { chromium } = require('playwright');
const dir = process.argv[2];
(async () => {
  const b = await chromium.launch();
  // calibration: a bare canvas page filling 1280x720 with 300 arcs per frame
  for (const rate of [1, 4]) {
    const ctx = await b.newContext({ viewport: { width: 1280, height: 720 } }); const p = await ctx.newPage();
    await p.setContent('<canvas id=c width=1280 height=720></canvas>');
    const cdp = await ctx.newCDPSession(p); await cdp.send('Emulation.setCPUThrottlingRate', { rate });
    const m = await p.evaluate(() => new Promise(res => { const g = c.getContext('2d'); const ft = []; let l = performance.now(), t0 = l; const f = n => { ft.push(n - l); l = n; g.fillStyle = '#123'; g.fillRect(0, 0, 1280, 720); for (let i = 0; i < 300; i++) { g.fillStyle = 'orange'; g.beginPath(); g.arc(Math.random() * 1280, Math.random() * 720, 10, 0, 7); g.fill(); } if (n - t0 < 5000) requestAnimationFrame(f); else { ft.sort((a, b) => a - b); res(ft[ft.length >> 1]); } }; requestAnimationFrame(f); }));
    console.log(`calibration bare canvas cpu x${rate}: median ${m.toFixed(1)}ms`); await ctx.close();
  }
  for (const [w, h, dpr] of [[1280, 720, 1], [390, 844, 3]]) for (const rate of [1, 4]) for (const L of [1, 40]) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
    const p = await ctx.newPage();
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + dir + '/dist/index.html?e2e');
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    const cdp = await ctx.newCDPSession(p); await cdp.send('Emulation.setCPUThrottlingRate', { rate });
    await p.evaluate(i => window.__game.startLevel(i), L - 1);
    await p.waitForFunction(() => window.__game.S.truck.to == null);
    const r = await p.evaluate(() => new Promise(res => {
      const g = window.__game, B = g.lv.buildings[0]; g.setAim(B.x + B.w * 0.4, 2.5, true);
      const ft = []; let last = performance.now(); const t0 = last;
      const tick = now => { ft.push(now - last); last = now; if (now - t0 < 10000) requestAnimationFrame(tick); else {
        const s = ft.slice(20).sort((a, b) => a - b); const S = g.S; const a = performance.now(); for (let i = 0; i < 60; i++) S.step(); const simMs = (performance.now() - a) / 60;
        res({ n: s.length, med: s[s.length >> 1], p95: s[Math.floor(s.length * 0.95)], burning: S.burning, simMs }); } };
      requestAnimationFrame(tick); }));
    console.log(`${w}x${h}@${dpr} cpu x${rate} L${L}: frames ${r.n} median ${r.med.toFixed(1)}ms p95 ${r.p95.toFixed(1)}ms sim ${r.simMs.toFixed(2)}ms/step (burning ${r.burning})`);
    await ctx.close();
  }
  await b.close();
})();
