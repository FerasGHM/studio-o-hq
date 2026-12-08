const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const R = (await import(G+'/node_modules/@dimforge/rapier2d-compat/dist/rapier.mjs')).default;
const { createSim, gearFrom, STEP } = await import(G+'/src/sim.js');
const { LEVELS, prepLevel } = await import(G+'/src/levels.js');
import fs from 'fs';
await R.init();
const [g,a,b]=process.argv.slice(2).map(Number);
const lines=fs.readFileSync(`tb-g${g}.txt`,'utf8').split('\n').filter(l=>l.startsWith('L'));
let tot=0;
for(let li=a;li<=b;li++){ const lv=prepLevel(LEVELS[li-1]); const [hf,per,amp]=lines[li-1].match(/\[(.*)\]/)[1].split(',').map(Number);
 const S=createSim(R,lv,gearFrom({ball:g,motor:g,payout:0})); const T=lv.time+g*5; let t=0;
 const cx=(lv.targetMinX+lv.targetMaxX)/2, half=(lv.targetMaxX-lv.targetMinX)/2+amp;
 while(t<T){ S.ctl.tx=cx+half*Math.sign(Math.sin(2*Math.PI*t/per)); S.ctl.tl=lv.jibY-lv.topY*hf; S.step(); S.events.length=0; t+=STEP; if(S.stats.protHits>=3)break; const ok=S.stats.targetsDone>=S.stats.targets; if(ok&&S.pct()*100>=lv.stars[2])break; }
 const ok=S.stats.targetsDone>=S.stats.targets&&S.stats.protHits<3; const pct=Math.floor(S.pct()*100); const st=ok?lv.stars.filter(s=>pct>=s).length:0;
 const total= st? S.stats.cash+st*(20+lv.w*20)+(S.pct()>=1?Math.round((T-t)*2):0) : Math.round(S.stats.cash*0.5);
 tot+=total; S.free(); }
console.log(`g${g} L${a}-${b} cash ${tot}`);
