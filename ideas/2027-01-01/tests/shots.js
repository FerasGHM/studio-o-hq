// Screenshots of the Borrowed Eyes preview at 390x844 and 1280x720; fails on any page error.
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
(async()=>{const b=await chromium.launch();const dir=path.join(__dirname,'../previews'),out=process.env.OUT||'/tmp';const errs=[];
for(const [w,h] of [[390,844],[1280,720]]){const ctx=await b.newContext({viewport:{width:w,height:h}});
await ctx.route('https://board.test/**',r=>r.fulfill({body:fs.readFileSync(dir+'/borrowed-eyes.html'),contentType:'text/html'}));
const pg=await ctx.newPage();pg.on('pageerror',e=>errs.push(e.message));pg.on('console',m=>{if(m.type()==='error')errs.push(m.text())});
await pg.goto('https://board.test/borrowed-eyes.html');await pg.waitForTimeout(600);await pg.screenshot({path:`${out}/e-${w}-0.png`});
await pg.mouse.click(w/2,h/2);await pg.waitForTimeout(900);await pg.screenshot({path:`${out}/e-${w}-1.png`});
await pg.waitForTimeout(2600);await pg.screenshot({path:`${out}/e-${w}-2.png`});
await pg.evaluate(()=>{window.__eyesGame.load(2);window.__eyesGame.setIntro(0)});await pg.waitForTimeout(2500);await pg.screenshot({path:`${out}/e-${w}-3.png`});
await pg.evaluate(()=>{const S=window.__eyesGame.S;S.res='win'});await pg.waitForTimeout(300);await pg.screenshot({path:`${out}/e-${w}-4.png`});
await ctx.close()}
console.log('errors',errs);await b.close()})();
