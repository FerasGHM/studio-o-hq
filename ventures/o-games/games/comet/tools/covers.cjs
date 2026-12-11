const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();
for(const v of (process.env.V||'a,b,c,d,e,f').split(','))for(const [w,h,n] of [[1920,1080,'landscape'],[800,1200,'portrait'],[800,800,'square']]){
const p=await b.newPage({viewport:{width:w,height:h}});await p.goto('file://'+process.cwd()+`/dist/cover.html?w=${w}&h=${h}&v=${v}`);await p.waitForFunction(()=>document.title==='ready');
await p.locator('#c').screenshot({path:`store/cover-${v}-${n}.png`});await p.close();}
await b.close();console.log('ok')})();
