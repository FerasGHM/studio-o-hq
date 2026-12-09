const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/index.html';
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true });
  const p = await ctx.newPage();
  const errs=[]; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  const t0=Date.now();
  await p.goto('file://' + G);
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  console.log('to gameplay ms', Date.now()-t0);
  await p.waitForTimeout(300);
  await p.screenshot({ path: '/tmp/a2/shots/t2-portrait-first.png' });
  const cdp = await ctx.newCDPSession(p);
  const x0 = await p.evaluate(() => window.__game.S.trolley.x);
  const tp = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type==='touchEnd'?[]:[{ x, y }] });
  await tp('touchStart', 100, 600);
  for (let k=0;k<120;k++){ const x = 195 + 150*Math.sign(Math.sin(k/6)); await tp('touchMove', x, 770); await p.waitForTimeout(40); if(k==60) await p.screenshot({ path: '/tmp/a2/shots/t2-portrait-mid.png' }); }
  await tp('touchEnd');
  await p.waitForTimeout(500);
  const r = await p.evaluate(() => ({ x: window.__game.S.trolley.x, pct: window.__game.S.pct(), scene: window.__game.scene }));
  console.log('trolley from', x0, 'to', r, 'errs', errs);
  await p.screenshot({ path: '/tmp/a2/shots/t2-portrait-end.png' });
  await b.close();
})();
