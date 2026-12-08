// Gate 6: adaptive "skilled human" bot. Every swing period it re-centres the pump on the target blocks still standing
// (not protected neighbours) and sets the cable so the ball arrives at the chosen height of what is left. 36 strategies.
// Usage: node aim6.mjs <level#> <ball> <motor> <timeTier>   env G = game folder
const G=process.env.G||'/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const NM='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const R=(await import(NM+'/node_modules/@dimforge/rapier2d-compat/dist/rapier.mjs')).default;
const {createSim,gearFrom,STEP}=await import(G+'/src/sim.js'); const {LEVELS,prepLevel}=await import(G+'/src/levels.js'); await R.init();
const [li,b,m,tt]=process.argv.slice(2).map(Number); const lv=prepLevel(LEVELS[li-1]); const T=lv.time+tt*5; const rows=[];
for (const wave of ['sq','sin']) for (const hm of [0.9,0.6,0.3]) for (const per of [1.6,2.4,3.2]) for (const amp of [2,5]) {
  const S=createSim(R,lv,gearFrom({ball:b,motor:m,payout:0})); let t=0, cx=(lv.targetMinX+lv.targetMaxX)/2, half=(lv.targetMaxX-lv.targetMinX)/2+amp, hy=lv.topY*hm, nextRe=0; const ts=[null,null,null];
  while(t<T){
    if(t>=nextRe){ nextRe+=per; const st=S.blocks.filter(k=>!k.removed&&!k.down&&!k.protect&&k.kind!=='chunk'&&k.kind!=='prop');
      if(st.length){ const xs=st.map(k=>k.body.translation().x), ys=st.map(k=>k.body.translation().y); const mn=Math.min(...xs), mx=Math.max(...xs), top=Math.max(...ys), bot=Math.min(...ys);
        cx=(mn+mx)/2; half=(mx-mn)/2+amp; hy=bot+(top-bot)*hm; } }
    const s=Math.sin(2*Math.PI*t/per); S.ctl.tx=cx+half*(wave==='sq'?Math.sign(s):s); S.ctl.tl=Math.max(S.minLen,Math.min(S.maxLen,lv.jibY-hy)); S.step(); S.events.length=0; t+=STEP; if(S.stats.protHits>=3)break;
    const p=S.stats.targetsDone>=S.stats.targets?S.pct()*100:0; lv.stars.forEach((x,i)=>{if(ts[i]==null&&p>=x)ts[i]=t}); if(ts[2]!=null)break; }
  rows.push({s:`${wave},${hm},${per},${amp}`,pct:Math.round(S.pct()*100),ts,prot:S.stats.protHits}); S.free(); }
const N=rows.length, q=(a,k)=>a[Math.min(a.length-1,Math.floor((a.length-1)*k))], fmt=x=>x===Infinity?'never':x.toFixed(1);
const out=[`AIM L${li} ${lv.name} gear b${b}m${m}t${tt} (limit ${T}s, stars ${lv.stars.join('/')})`];
for(const i of [0,1,2]){ const a=rows.map(r=>r.ts[i]??Infinity).sort((x,y)=>x-y); const n=a.filter(x=>x<Infinity).length;
  out.push(`  ${i+1}-star: ${n}/${N}; Q1 ${fmt(q(a,.25))}  median ${fmt(q(a,.5))}  Q3 ${fmt(q(a,.75))}; fastest ${a.slice(0,3).map(fmt).join(', ')}; under 6 s ${a.filter(x=>x<6).length}`); }
const p=rows.map(r=>r.pct).sort((x,y)=>x-y); out.push(`  end %: Q1 ${q(p,.25)} median ${q(p,.5)} Q3 ${q(p,.75)} max ${p[N-1]}; protected-hit fails ${rows.filter(r=>r.prot>=3).length}/${N}`);
console.log(out.join('\n'));
