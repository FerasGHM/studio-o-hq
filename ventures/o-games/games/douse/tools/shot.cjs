// Screenshots for visual review: node tools/shot.cjs <level#> [seconds] [w] [h] [every]
// Aims at the biggest fire it can see and holds the spray, so the frames show real play.
const { chromium } = require('playwright');
(async () => {
  const [lvN = '1', secs = '8', w = '960', h = '540', every = '2'] = process.argv.slice(2);
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: 1 });
  const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + process.cwd() + '/dist/index.html');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
  await p.evaluate(n => window.__game.startLevel(n - 1), +lvN);
  const tag = `${lvN}-${w}x${h}`;
  require('fs').mkdirSync('/tmp/shots', { recursive: true });
  const t0 = Date.now(); let next = 0, n = 0;
  while (Date.now() - t0 < +secs * 1000) {
    await p.evaluate(() => {
      const g = window.__game, S = g.S; if (!S || S.truck.to != null) return;
      let best = null, bs = -1e9; const N0 = S.nozzle();
      for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) { const x = S.x0 + (k % S.NX + 0.5) * 0.5, y = ((k / S.NX | 0) + 0.5) * 0.5; const sc = S.burn[k] - Math.abs(y - N0.y) * 0.3 - Math.abs(x - N0.x) * 0.05; if (sc > bs) { bs = sc; best = [x, y]; } }
      const c = S.cats.find(c => c.st === 'wait'); if (c && S.ctl.goto == null) S.callTo(c);
      if (best) g.setAim(best[0], best[1] + 0.5, S.tank > 5); else g.setAim(S.ctl.ax, S.ctl.ay, false);
    });
    await p.waitForTimeout(60);
    if (Date.now() - t0 >= next) { await p.screenshot({ path: `/tmp/shots/${tag}-${n++}.png` }); next += +every * 1000; }
  }
  console.log('errors:', errs.slice(0, 5), 'saved', await p.evaluate(() => window.__game.S.saved().toFixed(2)), 'scene', await p.evaluate(() => window.__game.scene));
  await b.close();
})();
