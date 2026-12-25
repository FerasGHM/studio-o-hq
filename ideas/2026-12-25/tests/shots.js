const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const dir=''+require('path').join(__dirname,'../previews')+'';const errs=[];
for(const [w,h] of [[390,844],[1280,720]]){const ctx=await b.newContext({viewport:{width:w,height:h}});
await ctx.route('https://board.test/**',r=>r.fulfill({body:fs.readFileSync(dir+'/pounce.html'),contentType:'text/html'}));
const pg=await ctx.newPage();pg.on('pageerror',e=>errs.push(e.message));pg.on('console',m=>{if(m.type()==='error')errs.push(m.text())});
await pg.goto('https://board.test/pounce.html');await pg.waitForTimeout(700);await pg.screenshot({path:`${process.env.OUT||'/tmp'}/p-${w}-0.png`});
await pg.mouse.click(w/2,h/2);await pg.waitForTimeout(2600);await pg.screenshot({path:`${process.env.OUT||'/tmp'}/p-${w}-1.png`});
await pg.evaluate(()=>{const P=window.__pounce;P.load(1);});await pg.waitForTimeout(3000);
const x=await pg.evaluate(()=>{const P=window.__pounce,S=P.S;const r=S.ripples[S.ripples.length-1];return r?r.x:100});
await pg.evaluate(x=>window.__pounce.leap(window.__pounce.S,x<220?x+220:x-220),x);await pg.waitForTimeout(350);await pg.screenshot({path:`${process.env.OUT||'/tmp'}/p-${w}-2.png`});
await pg.evaluate(()=>{const S=window.__pounce.S;S.caught=4});await pg.waitForTimeout(900);await pg.screenshot({path:`${process.env.OUT||'/tmp'}/p-${w}-3.png`});
await ctx.close()}
console.log('errors',errs);await b.close()})();
