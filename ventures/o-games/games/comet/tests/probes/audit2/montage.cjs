// Auditor probe: screenshot every campaign level at its start (800x450 DPR1), collect console errors. Usage: node montage.cjs <dist/index.html> <outdir> [w h]
const { chromium } = require('playwright');
const [file, out, W = 800, H = 450] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch(); const ctx = await b.newContext({ viewport: { width: +W, height: +H } });
  await ctx.route(/crazygames/, r => r.abort());
  const p = await ctx.newPage(); const errs = []; p.on('console', m => m.type() === 'error' && errs.push(m.text())); p.on('pageerror', e => errs.push(String(e)));
  await p.goto('file://' + file); await p.waitForTimeout(800);
  const n = await p.evaluate(() => 80);
  for (let i = 0; i < n; i++) { await p.evaluate(i => window.__game.startLevel(i), i); await p.waitForTimeout(350); await p.screenshot({ path: `${out}/L${String(i + 1).padStart(2, '0')}.png` }); }
  console.log(JSON.stringify({ shots: n, consoleErrors: errs }));
  await b.close();
})();
