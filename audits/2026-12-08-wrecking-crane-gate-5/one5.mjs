// Per-strategy spread on one contract at a given gear: node one.mjs <level#> <ball> <motor> <timeTier>
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const R=(await import(G+'/node_modules/@dimforge/rapier2d-compat/dist/rapier.mjs')).default;
const {createSim,gearFrom,STEP}=await import(G+'/src/sim.js'); const {LEVELS,prepLevel}=await import(G+'/src/levels.js'); await R.init();
const [li,b,m,tt]=process.argv.slice(2).map(Number); const lv=prepLevel(LEVELS[li-1]); const T=lv.time+tt*5; const rows=[];
for (const wave of ['sq','sin']) for (const hf of [0.05,0.15,0.3,0.55,0.8]) for (const per of [1.6,2.4,3.2]) for (const amp of [4,8]) {
  const S=createSim(R,lv,gearFrom({ball:b,motor:m,payout:0})); let t=0; const cx=(lv.targetMinX+lv.targetMaxX)/2, half=(lv.targetMaxX-lv.targetMinX)/2+amp; const ts=[null,null,null];
  while(t<T){ const s=Math.sin(2*Math.PI*t/per); S.ctl.tx=cx+half*(wave==='sq'?Math.sign(s):s); S.ctl.tl=lv.jibY-lv.topY*hf; S.step(); S.events.length=0; t+=STEP; if(S.stats.protHits>=3)break;
    const p=S.stats.targetsDone>=S.stats.targets?S.pct()*100:0; lv.stars.forEach((x,i)=>{if(ts[i]==null&&p>=x)ts[i]=t}); if(ts[2]!=null)break; }
  rows.push({s:`${wave},${hf},${per},${amp}`,pct:Math.round(S.pct()*100),ts}); S.free(); }
const f=i=>rows.filter(r=>r.ts[i]!=null).map(r=>r.ts[i]).sort((a,b)=>a-b);
for(const i of [0,2]){const a=f(i); console.log(`L${li} ${lv.name} gear b${b}m${m}t${tt}: ${i+1}-star reached by ${a.length}/60 strategies; fastest ${a.slice(0,5).map(x=>x.toFixed(1)).join(', ')}; median ${a.length?a[a.length>>1].toFixed(1):'-'}`);}
console.log("fastest 1-star strategies:", rows.filter(r=>r.ts[0]!=null).sort((x,y)=>x.ts[0]-y.ts[0]).slice(0,6).map(r=>r.s+" "+r.ts[0].toFixed(1)).join(" | ")); console.log("fastest 3-star strategies:", rows.filter(r=>r.ts[2]!=null).sort((x,y)=>x.ts[2]-y.ts[2]).slice(0,5).map(r=>r.s+" "+r.ts[2].toFixed(1)).join(" | ")); console.log("pct distribution at timeout:", rows.map(r=>r.pct).sort((a,b)=>a-b).join(","));
