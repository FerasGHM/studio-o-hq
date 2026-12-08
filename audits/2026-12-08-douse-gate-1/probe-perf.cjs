// Auditor probe: frame times on heavy call-outs under CDP CPU throttling while the brain plays.
// node probe-perf.cjs <gameDir>
const { chromium } = require('playwright');
const fs = require('fs');
const dir = process.argv[2];
const brain = fs.readFileSync(dir + '/tools/brain.cjs', 'utf8');
(async () => {
  const b = await chromium.launch();
  for (const [w, h, dpr] of [[1280, 720, 1], [1280, 720, 2], [390, 844, 3]]) for (const rate of [1, 4, 6]) for (const L of [37, 40]) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
    const p = await ctx.newPage();
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + dir + '/dist/index.html?e2e');
    await p.addScriptTag({ content: brain });
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    const cdp = await ctx.newCDPSession(p); await cdp.send('Emulation.setCPUThrottlingRate', { rate });
    await p.evaluate(i => window.__game.startLevel(i), L - 1);
    const r = await p.evaluate(() => new Promise(res => {
      const ft = [], mem = {}; let last = performance.now(); const t0 = last;
      const tick = now => { ft.push(now - last); last = now; const g = window.__game, S = g.S;
        if (g.scene === 'game' && S.truck.to == null) { window.__think(S, g.lv, mem, 0.8); g.setAim(S.ctl.ax, S.ctl.ay, S.ctl.spray); }
        if (now - t0 < 12000) requestAnimationFrame(tick); else { const s = ft.slice(30).sort((a, b) => a - b); res({ n: s.length, med: s[s.length >> 1], p95: s[Math.floor(s.length * 0.95)], over33: s.filter(x => x > 33.4).length, burning: S.burning, drops: S.drops.length }); } };
      requestAnimationFrame(tick); }));
    console.log(`${w}x${h}@${dpr} cpu x${rate} L${L}: frames ${r.n} median ${r.med.toFixed(1)}ms p95 ${r.p95.toFixed(1)}ms >33ms ${r.over33} (burning ${r.burning})`);
    await ctx.close();
  }
  await b.close();
})();
