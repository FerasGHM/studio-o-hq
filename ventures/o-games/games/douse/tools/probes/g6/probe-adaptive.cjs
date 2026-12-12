// Auditor probe (gate 2): does the adaptive-resolution path fire during the perf measurements, and what does it cost?
// Same setup as probe-perf-baseline (1280x720, L40 spraying), DPR 1 and 2, CPU x1 and x4: frame median/p95 in two
// windows (0-8 s and 8-16 s after throttling) and the canvas backing-store scale at the end.
// node probe-adaptive.cjs <douse index.html>
const { chromium } = require('playwright');
const douse = process.argv[2];
(async () => {
  const b = await chromium.launch();
  for (const dpr of [1, 2]) for (const rate of [1, 4]) {
    const ctx = await b.newContext({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: dpr }); const p = await ctx.newPage();
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + douse + '?e2e'); await p.waitForTimeout(2500);
    await p.evaluate(() => { const g = window.__game; g.startLevel(39); setTimeout(() => { const B = g.lv.buildings[0]; g.setAim(B.x + 3, 2.5, true); }, 2500); });
    await p.waitForTimeout(2500);
    const cdp = await ctx.newCDPSession(p); await cdp.send('Emulation.setCPUThrottlingRate', { rate });
    const win = () => p.evaluate(() => new Promise(res => { const ft = []; let l = performance.now(), t0 = l; const f = n => { ft.push(n - l); l = n; if (n - t0 < 8000) requestAnimationFrame(f); else { ft.sort((a, b) => a - b); res([ft[ft.length >> 1], ft[Math.floor(ft.length * .95)]]); } }; requestAnimationFrame(f); }));
    const a = await win(), c = await win();
    const st = await p.evaluate(() => { const cv = [...document.querySelectorAll('canvas')].sort((x, y) => y.width - x.width)[0]; return { backing: +(cv.width / innerWidth).toFixed(2), rs: window.__game.cam.rs }; });
    console.log(`dpr ${dpr} cpu x${rate}: 0-8 s median ${a[0].toFixed(1)} p95 ${a[1].toFixed(1)} | 8-16 s median ${c[0].toFixed(1)} p95 ${c[1].toFixed(1)} | backing px/css ${st.backing} (device ${dpr}), cam.rs ${st.rs}`);
    await ctx.close();
  }
  await b.close();
})();
