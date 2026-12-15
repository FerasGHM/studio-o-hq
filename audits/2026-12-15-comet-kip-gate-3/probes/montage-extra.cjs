// Auditor gate-3: same as gate-2 montage.cjs but for levels FROM..TO (montage.cjs hardcodes 80; build has 86).
const { chromium } = require('playwright');
const [file, out, from, to, W = 800, H = 450] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch(); const ctx = await b.newContext({ viewport: { width: +W, height: +H } });
  await ctx.route(/crazygames/, r => r.abort());
  const p = await ctx.newPage(); const errs = []; p.on('console', m => m.type() === 'error' && errs.push(m.text())); p.on('pageerror', e => errs.push(String(e)));
  await p.goto('file://' + file); await p.waitForTimeout(800);
  for (let i = +from - 1; i < +to; i++) { await p.evaluate(i => window.__game.startLevel(i), i); await p.waitForTimeout(350); await p.screenshot({ path: `${out}/L${String(i + 1).padStart(2, '0')}.png` }); }
  console.log(JSON.stringify({ consoleErrors: errs })); await b.close();
})();
