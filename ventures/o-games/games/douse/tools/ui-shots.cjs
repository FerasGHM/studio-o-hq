// Screens for review: title, map, garage, win and fail results, pause, portrait.
const { chromium } = require('playwright');
const AIM = () => { const g = window.__game, S = g.S; if (!S || g.scene !== 'game') return g.scene; if (S.truck.to != null) return 'game';
  let best = null, bs = -1e9; const N0 = S.nozzle();
  for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) { const x = S.x0 + (k % S.NX + 0.5) * 0.5, y = ((k / S.NX | 0) + 0.5) * 0.5; const sc = S.burn[k] - Math.abs(y - N0.y) * 0.3 - Math.abs(x - N0.x) * 0.05; if (sc > bs) { bs = sc; best = [x, y]; } }
  const c = S.cats.find(c => c.st === 'wait'); if (c && S.ctl.goto == null) S.callTo(c);
  if (best) g.setAim(best[0], best[1] + 0.3, S.tank > 5); else g.setAim(S.ctl.ax, S.ctl.ay, false); return 'game'; };
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 960, height: 540 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + process.cwd() + '/dist/index.html');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  const t0 = Date.now();
  while (Date.now() - t0 < 40000) { const sc = await p.evaluate(AIM); if (sc !== 'game') break; await p.waitForTimeout(60); }
  await p.waitForTimeout(1500);
  await p.screenshot({ path: '/tmp/shots/ui-win.png' });
  await p.evaluate(() => { const s = window.__game.save(); s.cash = 900; });
  await p.evaluate(() => window.__game.showGarage(() => {})); await p.waitForTimeout(400);
  await p.screenshot({ path: '/tmp/shots/ui-garage.png' });
  await p.evaluate(() => window.__game.showMap(0)); await p.waitForTimeout(400);
  await p.screenshot({ path: '/tmp/shots/ui-map.png' });
  await p.evaluate(() => window.__game.showTitle()); await p.waitForTimeout(3000);
  await p.screenshot({ path: '/tmp/shots/ui-title.png' });
  await p.evaluate(() => window.__game.startLevel(9)); await p.waitForTimeout(2500);
  await p.evaluate(() => window.__game.togglePause()); await p.waitForTimeout(300);
  await p.screenshot({ path: '/tmp/shots/ui-pause.png' });
  await p.evaluate(() => window.__game.togglePause());
  await p.evaluate(() => { const S = window.__game.S; for (let k = 0; k < S.NX * S.NY; k++) if (S.maxFuel[k]) S.fuel[k] *= 0.2; }); await p.waitForTimeout(2500);
  await p.screenshot({ path: '/tmp/shots/ui-fail.png' });
  await p.setViewportSize({ width: 390, height: 760 });
  await p.evaluate(() => window.__game.showTitle()); await p.waitForTimeout(1500);
  await p.screenshot({ path: '/tmp/shots/ui-title-portrait.png' });
  console.log('errors', errs);
  await b.close();
})();
