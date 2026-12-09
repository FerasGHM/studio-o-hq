const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/index.html';
(async () => {
  const b = await chromium.launch();
  for (const [lvl, thr, w, h, dpr] of [[40,4,1280,720,1],[38,4,800,450,2],[30,1,1280,720,2]]) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
    const errs=[]; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type()==='error' && !/ERR_FAILED/.test(m.text())) errs.push(m.text()); });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + G);
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    const cdp = await p.context().newCDPSession(p);
    await cdp.send('Emulation.setCPUThrottlingRate', { rate: thr });
    await p.evaluate(n => window.__game.startLevel(n-1), lvl);
    await p.evaluate(() => { window.__ft=[]; let l=performance.now(); const f=t=>{window.__ft.push(t-l); l=t; requestAnimationFrame(f)}; requestAnimationFrame(f);
      const t0=performance.now(); window.__iv=setInterval(()=>{const g=window.__game,lv=g.lv; const tt=(performance.now()-t0)/1000; g.setAim((lv.targetMinX+lv.targetMaxX)/2 + ((lv.targetMaxX-lv.targetMinX)/2+5)*Math.sign(Math.sin(tt*Math.PI/0.8)), lv.topY*0.7);},30); });
    await p.waitForTimeout(12000);
    const r = await p.evaluate(() => { clearInterval(window.__iv); const a=window.__ft.slice(5).sort((x,y)=>x-y); const q=k=>a[Math.floor(a.length*k)]; return {n:a.length, med:q(.5).toFixed(1), p95:q(.95).toFixed(1), p99:q(.99).toFixed(1), max:a[a.length-1].toFixed(1), over20:a.filter(x=>x>20).length, pct:window.__game.S.pct().toFixed(2)}; });
    console.log(`L${lvl} cpu${thr}x ${w}x${h}@${dpr}`, JSON.stringify(r), 'errs', errs);
    await p.close();
  }
  await b.close();
})();
