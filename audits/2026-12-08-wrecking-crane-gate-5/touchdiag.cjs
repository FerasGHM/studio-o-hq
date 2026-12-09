// Human-like relative drag in portrait: start left, drag right toward the house, then pump smoothly. Arg: finger y (CSS px), level #
const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/index.html';
const Y=+process.argv[2], LV=+(process.argv[3]||1);
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true });
  const p = await ctx.newPage();
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + G + '?e2e');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  if (LV>1) { await p.evaluate(n=>window.__game.startLevel(n-1), LV); }
  await p.waitForTimeout(400);
  const cdp = await ctx.newCDPSession(p);
  const tp = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type==='touchEnd'?[]:[{ x, y }] });
  const lv = await p.evaluate(()=>({min:window.__game.lv.targetMinX,max:window.__game.lv.targetMaxX}));
  let fx=60; await tp('touchStart', fx, Y);
  const xs=[];
  for (let k=0;k<25;k++){ fx+=9; await tp('touchMove', fx, Y+ (k%2)); await p.waitForTimeout(30); }
  const c=fx; const t0=Date.now(); let k=0;
  while(Date.now()-t0<7000){ const t=(Date.now()-t0)/1000; fx=c+110*Math.sin(2*Math.PI*t/2.0); await tp('touchMove', Math.round(fx), Y+(k++%2)); await p.waitForTimeout(30); if(k%15==0) xs.push(await p.evaluate(()=>{const S=window.__game.S,b=S.ball.body.translation(),v=S.ball.body.linvel();return `t${S.trolley.x.toFixed(1)} L${S.trolley.len.toFixed(1)} b(${b.x.toFixed(1)},${b.y.toFixed(1)}) v${Math.hypot(v.x,v.y).toFixed(1)} hits${S.hits}`})); if(k==120) await p.screenshot({path:`/tmp/g5/shots/t4-l${LV}-y${Y}-mid.png`}); }
  await tp('touchEnd');
  await p.waitForTimeout(600);
  const r = await p.evaluate(() => ({ pct: Math.round(window.__game.S.pct()*100) }));
  console.log(`L${LV} y=${Y} target x ${lv.min.toFixed(1)}..${lv.max.toFixed(1)} samples\n  ${xs.join("\n  ")}\n => demolished ${r.pct}% in 7 s`);
  await p.screenshot({path:`/tmp/g5/shots/t4-l${LV}-y${Y}-end.png`});
  await b.close();
})();
