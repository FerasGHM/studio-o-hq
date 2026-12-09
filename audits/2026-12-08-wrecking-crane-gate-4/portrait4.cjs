// Portrait 390x844 DPR 3 touch device on dist/preview: start banner, hint, first frame of 1-1, title/map/garage/results fit.
const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/preview/index.html';
const O='/tmp/g4/shots/';
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true });
  const p = await ctx.newPage(); const errs=[];
  p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type()==='error') errs.push(m.text()); });
  const t0=Date.now();
  await p.goto('file://' + G);
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  console.log('gameplay after', Date.now()-t0, 'ms');
  await p.waitForTimeout(150); await p.screenshot({ path: O+'p-l1-banner.png' });
  const go = await p.evaluate(() => { const e=document.querySelector('.go'); if(!e) return null; const r=e.getBoundingClientRect(); return {text:e.textContent,left:r.left,right:r.right,w:innerWidth}; });
  const hint = await p.evaluate(() => { const e=document.querySelector('.hint'); if(!e) return null; const r=e.getBoundingClientRect(); return {text:e.textContent,left:r.left,right:r.right}; });
  console.log('banner', JSON.stringify(go), 'hint', JSON.stringify(hint));
  await p.waitForTimeout(1200); await p.screenshot({ path: O+'p-l1-first.png' });
  for (const n of [9,25,40]) {
    await p.evaluate(n => window.__game.startLevel(n-1), n); await p.waitForTimeout(150);
    const g = await p.evaluate(() => { const e=document.querySelector('.go'); if(!e) return null; const r=e.getBoundingClientRect(); return {text:e.textContent,left:Math.round(r.left),right:Math.round(r.right)}; });
    console.log('L'+n+' banner', JSON.stringify(g));
    await p.screenshot({ path: O+`p-l${n}-banner.png` }); await p.waitForTimeout(1200); await p.screenshot({ path: O+`p-l${n}.png` });
  }
  await p.evaluate(() => window.__game.showMap(1)); await p.waitForTimeout(400); await p.screenshot({ path: O+'p-map.png' });
  await p.evaluate(() => { const s=window.__game.save(); s.cash=3000; window.__game.showGarage(()=>{}); }); await p.waitForTimeout(400); await p.screenshot({ path: O+'p-garage.png' });
  console.log('errors', JSON.stringify(errs));
  await b.close();
})();
