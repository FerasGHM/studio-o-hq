// Gate 7: per-district crane + skyline comparison. Shoots contracts 1-3, 2-3, 3-3, 4-3 at 1280x720@1 at rest for a given build.
// Usage: node crane7.cjs <dist/preview/index.html> <out-prefix>
const { chromium } = require('playwright');
const [G, O] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + G); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  for (const n of [3, 13, 23, 33, 40]) { await p.evaluate(n => window.__game.startLevel(n - 1), n); await p.waitForTimeout(1600); await p.screenshot({ path: `${O}-l${n}.png` }); }
  await b.close();
})();
