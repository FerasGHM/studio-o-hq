// Auditor probe: CPU profile (self time by function) of an unminified build of the same commit, L1 and L40, desktop, no throttle.
const { chromium } = require('playwright');
const file = process.argv[2];
(async () => {
  const b = await chromium.launch();
  for (const L of [1, 40]) {
    const ctx = await b.newContext({ viewport: { width: 1280, height: 720 } }); const p = await ctx.newPage();
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + file + '?e2e');
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    await p.evaluate(i => window.__game.startLevel(i), L - 1);
    await p.waitForFunction(() => window.__game.S.truck.to == null);
    await p.evaluate(() => { const g = window.__game, B = g.lv.buildings[0]; g.setAim(B.x + B.w * 0.4, 2.5, true); });
    const cdp = await ctx.newCDPSession(p); await cdp.send('Profiler.enable'); await cdp.send('Profiler.start');
    await p.waitForTimeout(4000);
    const { profile } = await cdp.send('Profiler.stop');
    const self = {}; const dt = profile.timeDeltas; const idx = {}; profile.nodes.forEach(n => idx[n.id] = n);
    profile.samples.forEach((s, i) => { const n = idx[s]; const k = (n.callFrame.functionName || '(anon)') + (n.callFrame.url ? '' : ''); self[k] = (self[k] || 0) + (dt[i] || 0) / 1000; });
    const tot = Object.values(self).reduce((a, b) => a + b, 0);
    console.log(`L${L} total ${tot.toFixed(0)}ms over 4s; top self time:`);
    Object.entries(self).sort((a, b) => b[1] - a[1]).slice(0, 14).forEach(([k, v]) => console.log(`  ${k.padEnd(28)} ${v.toFixed(0)}ms ${(100 * v / tot).toFixed(1)}%`));
    await ctx.close();
  }
  await b.close();
})();
