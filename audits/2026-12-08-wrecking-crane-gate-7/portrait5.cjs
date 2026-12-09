// Gate 5 portrait probe: 390x844 DPR 3 touch on dist/preview (file://). Banner at rest, hint + hand bounds over the swipe,
// camera framing of the target site at start (camera formula replicated from render.js fitCamera), first frames, map/garage.
const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/preview/index.html';
const O='/tmp/g7/shots/';
const W=+(process.argv[2]||390), H=+(process.argv[3]||844);
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: 3, isMobile: true, hasTouch: true });
  const p = await ctx.newPage(); const errs=[];
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type()==='error'||m.type()==='warning') errs.push(m.type()+': '+m.text()); });
  const t0=Date.now();
  await p.goto('file://' + G);
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  console.log(`${W}x${H}: gameplay after`, Date.now()-t0, 'ms');
  const box = sel => p.evaluate(sel => { const e=document.querySelector(sel); if(!e) return null; const r=e.getBoundingClientRect(); return {text:e.textContent.trim(),left:Math.round(r.left),right:Math.round(r.right),top:Math.round(r.top),bottom:Math.round(r.bottom)}; }, sel);
  const frame = () => p.evaluate(() => { const lv=window.__game.lv, W=innerWidth, H=innerHeight;
    const left=lv.minX-2.6,right=lv.maxX+0.8,top=lv.jibY+2.6, gf=H>W*1.2?0.9:0.86, u=Math.max(0.62,Math.min(1.25,Math.min(W/900,H/520))), topPx=62*u;
    let s=Math.min(W/(right-left),(H*gf-topPx)/top); const follow=H>W*1.2&&W/(right-left)<(H*gf-topPx)/top*0.8; if(follow) s=Math.min((H*gf-topPx)/top,W/9);
    const tc=(lv.targetMinX+lv.targetMaxX)/2; let ox=W/2-((left+right)/2)*s; if(follow) ox=Math.min(-left*s,Math.max(W-right*s,W/2-tc*s));
    const oy=H*gf; return {name:lv.name,follow,scale:+s.toFixed(1),siteScreenX:[Math.round(ox+lv.targetMinX*s),Math.round(ox+lv.targetMaxX*s)],siteTopY:Math.round(oy-lv.topY*s),jibY:Math.round(oy-lv.jibY*s),craneTopY:Math.round(oy-(lv.jibY+2.6)*s),groundY:Math.round(oy),ballStart:[+lv.startX.toFixed(1),+(lv.jibY-lv.startLen).toFixed(1)],siteX:[lv.targetMinX,lv.targetMaxX],siteTop:lv.topY}; });
  console.log('L1 frame', JSON.stringify(await frame()));
  await p.waitForTimeout(150); await p.screenshot({ path: O+`p${W}-l1-banner-150.png` });
  await p.waitForTimeout(300); console.log('banner@450ms', JSON.stringify(await box('.go'))); await p.screenshot({ path: O+`p${W}-l1-banner-450.png` });
  const hs=[]; for(let i=0;i<10;i++){ hs.push(await box('.hint .hand')); await p.waitForTimeout(160); }
  console.log('hint', JSON.stringify(await box('.hint')), 'hand left min', Math.min(...hs.filter(Boolean).map(h=>h.left)), 'hand right max', Math.max(...hs.filter(Boolean).map(h=>h.right)));
  await p.screenshot({ path: O+`p${W}-l1-first.png` });
  for (const n of [5,9,11,21,25,31,40]) {
    await p.evaluate(n => window.__game.startLevel(n-1), n); await p.waitForTimeout(450);
    console.log('L'+n, 'banner', JSON.stringify(await box('.go')), 'frame', JSON.stringify(await frame()));
    await p.screenshot({ path: O+`p${W}-l${n}-banner.png` }); await p.waitForTimeout(1100); await p.screenshot({ path: O+`p${W}-l${n}.png` });
  }
  await p.evaluate(() => window.__game.showMap(0)); await p.waitForTimeout(500); await p.screenshot({ path: O+`p${W}-map0.png` });
  await p.evaluate(() => window.__game.showMap(3)); await p.waitForTimeout(500); await p.screenshot({ path: O+`p${W}-map3.png` });
  await p.evaluate(() => { const s=window.__game.save(); s.cash=3000; window.__game.showGarage(()=>{}); }); await p.waitForTimeout(400); await p.screenshot({ path: O+`p${W}-garage.png` });
  console.log('errors/warnings', JSON.stringify(errs));
  await b.close();
})();
