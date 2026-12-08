// Gate 7: perf6.cjs plus the contract clock. Optional argv[3]: JSON list of [level,throttle,w,h,dpr] cases. clock/sim = contract seconds used per simulated second (1.00 = clock on sim time);
// clock/wall = contract seconds used per wall second; gameSpeed = sim seconds per wall second. Arg: path to index.html
const { chromium } = require('playwright');
const G=process.argv[2];
(async () => {
  const b = await chromium.launch();
  for (const [lvl, thr, w, h, dpr] of (process.argv[3] ? JSON.parse(process.argv[3]) : [[40,6,1280,720,1],[40,1,1280,720,2],[40,4,1280,720,1],[33,4,960,540,1],[38,4,800,450,2]])) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
    await p.addInitScript(() => { const raf=window.requestAnimationFrame.bind(window); window.__js=[]; window.requestAnimationFrame=cb=>raf(t=>{const s=performance.now(); cb(t); window.__js.push(performance.now()-s);}); });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + G);
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    const cdp = await p.context().newCDPSession(p);
    await cdp.send('Emulation.setCPUThrottlingRate', { rate: thr });
    await p.evaluate(n => window.__game.startLevel(n-1), lvl);
    await p.waitForTimeout(500);
    await p.evaluate(() => { const g=window.__game; g.setAim((g.lv.targetMinX+g.lv.targetMaxX)/2, g.lv.topY*0.7); });
    await p.waitForTimeout(300);
    await p.evaluate(() => { window.__js.length=0; window.__ft=[]; window.__st0=[window.__game.S.t, performance.now(), window.__game.timeLeft]; let l=performance.now(); const f=t=>{window.__ft.push(t-l); l=t; requestAnimationFrame(f)}; requestAnimationFrame(f);
      const t0=performance.now(); window.__iv=setInterval(()=>{const g=window.__game,lv=g.lv; const tt=(performance.now()-t0)/1000; g.setAim((lv.targetMinX+lv.targetMaxX)/2 + ((lv.targetMaxX-lv.targetMinX)/2+5)*Math.sign(Math.sin(tt*Math.PI/0.8)), lv.topY*0.7);},30); });
    await p.waitForTimeout(12000);
    const r = await p.evaluate(() => { clearInterval(window.__iv); const g=window.__game; const dS=g.S.t-window.__st0[0], dW=(performance.now()-window.__st0[1])/1000, dC=window.__st0[2]-g.timeLeft;
      const st=a=>{a=a.slice(5).sort((x,y)=>x-y); const q=k=>a[Math.floor(a.length*k)].toFixed(1); return `med ${q(.5)} p95 ${q(.95)} max ${a[a.length-1].toFixed(1)}`};
      const ft=window.__ft.slice(5); const over=k=>Math.round(100*ft.filter(x=>x>k).length/ft.length);
      return {frame:st(window.__ft), pctOver20ms:over(20), pctOver34ms:over(34), js:st(window.__js.filter((_,i)=>i%2==0)), gameSpeed:(dS/dW).toFixed(2), clockPerSim:(dC/dS).toFixed(2), clockPerWall:(dC/dW).toFixed(2), scene:g.scene, pct:Math.round(g.S.pct()*100)}; });
    console.log(`L${lvl} cpu${thr}x ${w}x${h}@${dpr}`, JSON.stringify(r));
    await p.close();
  }
  await b.close();
})();
