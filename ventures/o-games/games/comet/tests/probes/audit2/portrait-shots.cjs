// Auditor probe: portrait 390x844 (touch, DPR2) screenshots of chosen levels 1.5 s after start, to judge goal visibility/signposting.
const { chromium } = require('playwright');
const [file, out, ...lv] = process.argv.slice(2);
(async () => { const b = await chromium.launch(); const ctx = await b.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 });
  const p = await ctx.newPage(); await p.route('**/sdk.crazygames.com/**', r => r.abort()); await p.goto('file://' + file); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  for (const L of lv) { await p.evaluate(i => window.__game.startLevel(i), +L - 1); await p.waitForTimeout(1500);
    const goalOn = await p.evaluate(() => { const g = window.__game; return { k: g.st.k, goal: g.st.goal }; });
    await p.screenshot({ path: `${out}/portrait-L${L}.png` }); console.log(L, JSON.stringify(goalOn)); }
  await b.close(); })();
