// Gate-4 visual probe on dist/preview: landscape 800x450 and 1280x720 screens, mid-wreck shots, console errors.
const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/preview/index.html';
const O='/tmp/g6/shots/';
(async () => {
  const b = await chromium.launch();
  const errs=[];
  for (const [w,h,dpr] of [[800,450,2],[1280,720,1]]) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
    p.on('pageerror', e => errs.push(`${w}: ${e.message}`)); p.on('console', m => { if (m.type()==='error'||m.type()==='warning') errs.push(`${w} ${m.type()}: ${m.text()}`); });
    await p.goto('file://' + G);
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, {timeout:15000});
    await p.waitForTimeout(250); await p.screenshot({ path: `${O}first-${w}.png` });
    await p.evaluate(() => window.__game.showTitle()); await p.waitForTimeout(1200); await p.screenshot({ path: `${O}title-${w}.png` });
    await p.evaluate(() => { const s=window.__game.save(); for(let i=0;i<40;i++) s.levels[i]={stars:2,best:80}; });
    for (const d of [0,3]) { await p.evaluate(d => window.__game.showMap(d), d); await p.waitForTimeout(500); await p.screenshot({ path: `${O}map-d${d+1}-${w}.png` }); }
    await p.evaluate(() => { const s = window.__game.save(); s.cash = 5000; s.up.ball=1; s.up.motor=1; window.__game.showGarage(() => {}); }); await p.waitForTimeout(400); await p.screenshot({ path: `${O}garage-${w}.png` });
    for (const lvN of (w===800?[4,25,28,38]:[35,40])) {
      await p.evaluate(n => window.__game.startLevel(n - 1), lvN); await p.waitForTimeout(350);
      await p.screenshot({ path: `${O}l${lvN}-a-${w}.png` });
      const t0 = Date.now(); let i=0;
      while (Date.now() - t0 < 7000) {
        const sc = await p.evaluate(t => { const g = window.__game; if (g.scene!=='game') return g.scene; const lv = g.lv; g.setAim((lv.targetMinX+lv.targetMaxX)/2 + ((lv.targetMaxX-lv.targetMinX)/2+5)*Math.sign(Math.sin(t*Math.PI/0.8)), lv.topY * 0.75); return 'game'; }, (Date.now() - t0) / 1000);
        if (sc!=='game') break;
        await p.waitForTimeout(40); if (++i===60) await p.screenshot({ path: `${O}l${lvN}-b-${w}.png` });
      }
      await p.screenshot({ path: `${O}l${lvN}-c-${w}.png` });
    }
    await p.close();
  }
  console.log('console errors/warnings:', JSON.stringify(errs));
  await b.close();
})();
