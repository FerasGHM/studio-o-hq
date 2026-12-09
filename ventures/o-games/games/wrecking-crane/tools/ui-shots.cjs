// Screens for review: title, map, garage, results (win), results (fail), mobile portrait.
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 960, height: 540 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + process.cwd() + '/dist/index.html');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  await p.waitForTimeout(500);
  await p.screenshot({ path: '/tmp/shots/ui-first.png' });
  // play level 1 with a sweeping aim until it ends
  const t0 = Date.now();
  while (Date.now() - t0 < 12000) {
    const sc = await p.evaluate(t => { const g = window.__game; if (g.scene !== 'game') return g.scene; const lv = g.lv; const k = (t * 0.55) % 2, u = k < 1 ? k : 2 - k; g.setAim(lv.targetMinX - 4 + (lv.targetMaxX - lv.targetMinX + 8) * u, lv.topY * 0.5); return 'game'; }, (Date.now() - t0) / 1000);
    if (sc !== 'game') break;
    await p.waitForTimeout(50);
  }
  await p.waitForTimeout(1800);
  await p.screenshot({ path: '/tmp/shots/ui-win.png' });
  await p.evaluate(() => { const s = window.__game.save(); s.cash = 900; });
  await p.evaluate(() => window.__game.showGarage(() => {}));
  await p.waitForTimeout(400);
  await p.screenshot({ path: '/tmp/shots/ui-garage.png' });
  await p.evaluate(() => window.__game.showMap(0));
  await p.waitForTimeout(400);
  await p.screenshot({ path: '/tmp/shots/ui-map.png' });
  await p.evaluate(() => window.__game.showTitle());
  await p.waitForTimeout(1500);
  await p.screenshot({ path: '/tmp/shots/ui-title.png' });
  await p.evaluate(() => { window.__game.startLevel(3); });
  await p.waitForTimeout(300);
  await p.evaluate(() => { window.__game.S.ctl; window.__game.timeLeft = 0.5; window.__game.setAim(0, 5); });
  await p.waitForTimeout(2500);
  await p.screenshot({ path: '/tmp/shots/ui-fail.png' });
  await p.setViewportSize({ width: 390, height: 760 });
  await p.evaluate(() => window.__game.startLevel(4));
  await p.waitForTimeout(600);
  await p.screenshot({ path: '/tmp/shots/ui-portrait.png' });
  await p.setViewportSize({ width: 800, height: 450 });
  await p.evaluate(() => window.__game.showGarage(() => {}));
  await p.waitForTimeout(300);
  await p.screenshot({ path: '/tmp/shots/ui-garage-small.png' });
  console.log('errors', errs);
  await b.close();
})();
