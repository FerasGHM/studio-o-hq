// Gate 6: perf3.cjs plus a 6x-throttle case and gameSpeed = sim seconds per wall second (1.00 = real time; below 1 = the 3-step cap is slowing the action).
const { chromium } = require('playwright');
const G=process.argv[2];
(async () => {
  const b = await chromium.launch();
  for (const [lvl, thr, w, h, dpr] of [[40,6,1280,720,1],[40,1,1280,720,2],[40,4,1280,720,1],[33,4,960,540,1],[38,4,800,450,2]]) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
    await p.addInitScript(() => { const raf=window.requestAnimationFrame.bind(window); window.__js=[]; window.requestAnimationFrame=cb=>raf(t=>{const s=performance.now(); cb(t); window.__js.push(performance.now()-s);}); });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + G);
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    const cdp = await p.context().newCDPSession(p);
    await cdp.send('Emulation.setCPUThrottlingRate', { rate: thr });
    await p.evaluate(n => window.__game.startLevel(n-1), lvl);
    await p.waitForTimeout(500);
    await p.evaluate(() => { window.__js.length=0; window.__ft=[]; window.__st0=[window.__game.S.t, performance.now()]; let l=performance.now(); const f=t=>{window.__ft.push(t-l); l=t; requestAnimationFrame(f)}; requestAnimationFrame(f);
      const t0=performance.now(); window.__iv=setInterval(()=>{const g=window.__game,lv=g.lv; const tt=(performance.now()-t0)/1000; g.setAim((lv.targetMinX+lv.targetMaxX)/2 + ((lv.targetMaxX-lv.targetMinX)/2+5)*Math.sign(Math.sin(tt*Math.PI/0.8)), lv.topY*0.7);},30); });
    await p.waitForTimeout(12000);
    const r = await p.evaluate(() => { clearInterval(window.__iv); const st=a=>{a=a.slice(5).sort((x,y)=>x-y); const q=k=>a[Math.floor(a.length*k)].toFixed(1); return `med ${q(.5)} p95 ${q(.95)} max ${a[a.length-1].toFixed(1)}`}; return {frame:st(window.__ft), js:st(window.__js.filter((_,i)=>i%2==0)), gameSpeed:((window.__game.S.t-window.__st0[0])/((performance.now()-window.__st0[1])/1000)).toFixed(2), pct:Math.round(window.__game.S.pct()*100)}; });
    console.log(`L${lvl} cpu${thr}x ${w}x${h}@${dpr}`, JSON.stringify(r));
    await p.close();
  }
  await b.close();
})();
