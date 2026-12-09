const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/index.html';
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 960, height: 540 } });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + G + '?e2e');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  await p.evaluate(() => { const s = window.__game.save(); s.cash = 5000; s.up.ball = 2; s.up.motor = 2; s.up.time = 1; s.up.payout = 1; window.__game.showGarage(() => window.__game.showTitle()); });
  await p.waitForTimeout(500);
  await p.screenshot({ path: '/tmp/g3/shots/garage-capped.png' });
  await b.close();
})();
