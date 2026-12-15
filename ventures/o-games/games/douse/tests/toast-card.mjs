// A toast shown while a result card is up ("No ad now. Try later.", "+$X added") sits clear of the card and its buttons
// at 1280x720, 390x844 and 844x390 (stub SDK: a midgame plays, then the rewarded request comes back unfilled). node tests/toast-card.mjs
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const dir = process.argv[2] || process.cwd(); let bad = 0;
const b = await chromium.launch();
for (const [w,h] of [[1280,720],[390,844],[844,390]]) {
 const p = await b.newPage({ viewport: { width: w, height: h } });
 await p.route('**/sdk.crazygames.com/**', r => r.abort());
 await p.addInitScript(() => { const store={}; window.CrazyGames = { SDK: { environment:'crazygames', init: async()=>{}, game:{loadingStart(){},loadingStop(){},gameplayStart(){},gameplayStop(){},happytime(){},settings:{muteAudio:false},addSettingsChangeListener(){}}, user:{systemInfo:{device:{type:'desktop'}}}, data:{getItem:k=>store[k]??null,setItem:(k,v)=>{store[k]=v}}, ad:{requestAd:(t,cb)=>{ if(t==='midgame'){setTimeout(()=>{cb.adStarted();setTimeout(()=>cb.adFinished(),50)},20)} else setTimeout(()=>cb.adError({code:'unfilled'}),50)}} } }; });
 await p.clock.install();
 await p.goto('file://' + dir + '/dist/index.html?e2e');
 for (let i = 0; i < 200 && !(await p.evaluate(() => window.__game && window.__game.scene === 'game')); i++) await p.clock.runFor(50);
 await p.clock.pauseAt(await p.evaluate(() => Date.now() + 100));
 await p.evaluate(() => window.__game.finish()); await p.clock.runFor(1500); await p.clock.fastForward(181000);
 await p.click('[data-a=next]'); await p.clock.runFor(1000);
 await p.evaluate(() => window.__game.finish()); await p.clock.runFor(1500);
 await p.click('[data-a=double]'); await p.clock.runFor(400);
 const o = await p.evaluate(() => { const t = document.querySelector('.toast').getBoundingClientRect(), c = document.querySelector('.card').getBoundingClientRect();
   const btns = [...document.querySelectorAll('.card button')].map(b => b.getBoundingClientRect());
   const ov = (a, b) => a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom;
   return { onCard: ov(t, c), onBtn: btns.some(b => ov(t, b)), onScreen: t.top >= 0 && t.bottom <= innerHeight && t.left >= 0 && t.right <= innerWidth, text: document.querySelector('.toast').textContent }; });
 const good = !o.onCard && !o.onBtn && o.onScreen; if (!good) bad++; console.log((good ? 'PASS ' : 'FAIL ') + `${w}x${h} toast over a result card: clear of the card and its buttons, on screen`, JSON.stringify(o));
 await p.screenshot({ path: `/tmp/toast-card-${w}x${h}.png` });
 await p.close();
}
await b.close(); console.log(bad ? `\n${bad} FAILED` : '\nALL PASS'); process.exit(bad ? 1 : 0);
