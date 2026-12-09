// Auditor probe (gate 2, defect 5): building layer at 800x450, DPR 1 vs DPR 2, same call-out, same moment.
// node probe-crisp.cjs <gameDir> <outDir>
const { chromium } = require('playwright');
const [dir, out] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch();
  for (const dpr of [1, 2]) for (const n of [13, 37]) {
    const ctx = await b.newContext({ viewport: { width: 800, height: 450 }, deviceScaleFactor: dpr });
    const p = await ctx.newPage(); await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + dir + '/dist/index.html?e2e');
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
    await p.evaluate(i => window.__game.startLevel(i), n - 1);
    await p.waitForTimeout(4000);
    await p.evaluate(() => window.__game.togglePause());
    await p.evaluate(() => document.querySelectorAll('.overlay,.card,.pause').forEach(e => e.style.display = 'none'));
    await p.screenshot({ path: `${out}/crisp-L${n}-dpr${dpr}.png` });
    await ctx.close();
  }
  await b.close();
})();
