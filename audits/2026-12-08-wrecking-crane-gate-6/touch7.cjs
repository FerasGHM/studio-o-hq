// Gate 6: sideways-only sine drag from screen centre (as touch6), 20 s, logs % and trolley/ball every ~1 s. Args: y A P level
const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/index.html';
const [Y,A,P,LV]=process.argv.slice(2).map(Number); const X0=+(process.argv[6]||195), DUR=+(process.argv[7]||20);
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true });
  const p = await ctx.newPage(); await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + G + '?e2e'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  if (LV>1) await p.evaluate(n=>window.__game.startLevel(n-1), LV);
  await p.waitForTimeout(400);
  const info = await p.evaluate(()=>{const g=window.__game; return `site ${g.lv.targetMinX.toFixed(1)}..${g.lv.targetMaxX.toFixed(1)} startX ${g.lv.startX.toFixed(1)} startLen ${g.lv.startLen.toFixed(1)} jibY ${g.lv.jibY.toFixed(1)}`});
  const cdp = await ctx.newCDPSession(p);
  const tp = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type==='touchEnd'?[]:[{ x, y }] });
  await tp('touchStart', X0, Y); const t0=Date.now(); let k=0, next=1; const log=[];
  while(Date.now()-t0<DUR*1000){ const t=(Date.now()-t0)/1000; await tp('touchMove', Math.round(X0+A*Math.sin(2*Math.PI*t/P)), Y+(k++%2)); await p.waitForTimeout(30);
    if(t>=next){ next++; log.push(await p.evaluate(t=>{const S=window.__game.S,b=S.ball.body.translation(),v=S.ball.body.linvel();return `${t.toFixed(0)}s ${Math.round(S.pct()*100)}% trolley ${S.trolley.x.toFixed(1)} ball(${b.x.toFixed(1)},${b.y.toFixed(1)}) v${Math.hypot(v.x,v.y).toFixed(1)} hits ${S.hits}`},t)); } }
  await tp('touchEnd'); await p.waitForTimeout(600);
  const pct = await p.evaluate(() => Math.round(window.__game.S.pct()*100));
  console.log(`L${LV} sideways-only sine A=${A}px P=${P}s y=${Y} x0=${X0}: ${info}\n  ${log.join('\n  ')}\n  => ${pct}% after ${DUR} s`);
  await p.screenshot({path:`/tmp/g6/shots/t7-l${LV}-a${A}-end.png`});
  await b.close();
})();
