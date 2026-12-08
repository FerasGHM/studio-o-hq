// Gate 5: sideways-only drag from screen centre, sine of amplitude A px and period P s, no initial ramp. Args: y A P level
const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/index.html';
const [Y,A,P,LV]=process.argv.slice(2).map(Number);
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true });
  const p = await ctx.newPage(); await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + G + '?e2e'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  if (LV>1) await p.evaluate(n=>window.__game.startLevel(n-1), LV);
  await p.waitForTimeout(400);
  const cdp = await ctx.newCDPSession(p);
  const tp = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type==='touchEnd'?[]:[{ x, y }] });
  await tp('touchStart', 195, Y); const t0=Date.now(); let k=0, first=null;
  while(Date.now()-t0<10000){ const t=(Date.now()-t0)/1000; await tp('touchMove', Math.round(195+A*Math.sin(2*Math.PI*t/P)), Y+(k++%2)); await p.waitForTimeout(30);
    if(k%10==0 && first==null){ const pc=await p.evaluate(()=>window.__game.S.pct()); if(pc>0) first=t; } }
  await tp('touchEnd'); await p.waitForTimeout(600);
  const pct = await p.evaluate(() => Math.round(window.__game.S.pct()*100));
  console.log(`L${LV} sideways-only sine A=${A}px P=${P}s y=${Y}: first damage at ${first==null?'never':first.toFixed(1)+' s'}, demolished ${pct}% in 10 s`);
  await b.close();
})();
