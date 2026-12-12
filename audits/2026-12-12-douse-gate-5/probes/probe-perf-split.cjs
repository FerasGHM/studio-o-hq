// Auditor probe: where the Douse frame cost goes at 4x. L1 spraying, 1280x720@1, with (a) everything,
// (b) the HTML HUD hidden, (c) the canvas hidden (HUD only), (d) no spraying, no aim.
const { chromium } = require('playwright');
const douse = process.argv[2];
(async () => {
  const b = await chromium.launch();
  for (const [label, css, spray] of [['all', '', true], ['HUD hidden', '#ui{display:none}', true], ['canvas hidden', '#game{visibility:hidden}', true], ['no spray', '', false], ['HUD+no spray', '#ui{display:none}', false]]) {
    const ctx = await b.newContext({ viewport: { width: 1280, height: 720 } }); const p = await ctx.newPage();
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + douse + '?e2e'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    await p.evaluate(() => window.__game.startLevel(0)); await p.waitForFunction(() => window.__game.S.truck.to == null);
    if (css) await p.addStyleTag({ content: css });
    await p.evaluate(s => { const g = window.__game, B = g.lv.buildings[0]; g.setAim(B.x + 3, 2.5, s); }, spray);
    const cdp = await ctx.newCDPSession(p); await cdp.send('Emulation.setCPUThrottlingRate', { rate: 4 });
    const r = await p.evaluate(() => new Promise(res => { const ft = []; let l = performance.now(), t0 = l; const f = n => { ft.push(n - l); l = n; if (n - t0 < 6000) requestAnimationFrame(f); else { ft.sort((a, b) => a - b); res(ft[ft.length >> 1]); } }; requestAnimationFrame(f); }));
    console.log(`L1 x4 ${label}: median ${r.toFixed(1)} ms`); await ctx.close();
  }
  await b.close();
})();
