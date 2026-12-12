// Auditor probe: same-session baseline. Wrecking Crane (the studio's last gated game) title/first contract idle vs
// Douse L1 and L40 spraying, 1280x720@1, CPU x1 and x4, 8 s each, rAF intervals. Read-only use of the crane dist.
const { chromium } = require('playwright');
const [douse, crane] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch();
  const run = async (label, url, setup, rate) => {
    const ctx = await b.newContext({ viewport: { width: 1280, height: 720 } }); const p = await ctx.newPage();
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + url + '?e2e'); await p.waitForTimeout(2500); await p.evaluate(setup); await p.waitForTimeout(2500);
    const cdp = await ctx.newCDPSession(p); await cdp.send('Emulation.setCPUThrottlingRate', { rate });
    const r = await p.evaluate(() => new Promise(res => { const ft = []; let l = performance.now(), t0 = l; const f = n => { ft.push(n - l); l = n; if (n - t0 < 8000) requestAnimationFrame(f); else { ft.sort((a, b) => a - b); res([ft[ft.length >> 1], ft[Math.floor(ft.length * .95)]]); } }; requestAnimationFrame(f); }));
    console.log(`${label} cpu x${rate}: median ${r[0].toFixed(1)} p95 ${r[1].toFixed(1)} ms`); await ctx.close();
  };
  for (const rate of [1, 4]) {
    await run('Wrecking Crane (as loaded, first screen)', crane, () => { }, rate);
    await run('Douse L1 spraying', douse, () => { const g = window.__game; g.startLevel(0); setTimeout(() => { const B = g.lv.buildings[0]; g.setAim(B.x + 3, 2.5, true); }, 2500); }, rate);
    await run('Douse L40 spraying', douse, () => { const g = window.__game; g.startLevel(39); setTimeout(() => { const B = g.lv.buildings[0]; g.setAim(B.x + 3, 2.5, true); }, 2500); }, rate);
  }
  await b.close();
})();
