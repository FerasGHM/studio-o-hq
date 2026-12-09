// Screenshots for visual review: node tools/shot.cjs <level#> [seconds] [w] [h]
const { chromium } = require('playwright');
(async () => {
  const [lvN = '1', secs = '6', w = '960', h = '540'] = process.argv.slice(2);
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: 1 });
  const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + process.cwd() + '/dist/index.html');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
  await p.evaluate(n => window.__game.startLevel(n - 1), +lvN);
  await p.waitForTimeout(400);
  await p.screenshot({ path: `/tmp/shots/l${lvN}-a.png` });
  const t0 = Date.now(); let i = 0;
  while (Date.now() - t0 < +secs * 1000) {
    await p.evaluate(t => { const g = window.__game, lv = g.lv; const k = (t * 0.55) % 2, u = k < 1 ? k : 2 - k; g.setAim(lv.targetMinX - 4 + (lv.targetMaxX - lv.targetMinX + 8) * u, lv.topY * 0.6); }, (Date.now() - t0) / 1000);
    await p.waitForTimeout(50);
    if (++i % 40 === 0) await p.screenshot({ path: `/tmp/shots/l${lvN}-b${i / 40}.png` });
  }
  await p.screenshot({ path: `/tmp/shots/l${lvN}-c.png` });
  console.log('errors:', errs.slice(0, 5), 'pct', await p.evaluate(() => window.__game.S.pct()));
  await b.close();
})();
