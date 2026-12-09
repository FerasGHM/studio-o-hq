// Gate 6: same 60 strategies as gate-5 one5.mjs, but reports the full distribution (quartiles over all 60, fails counted as "never").
// Usage: node one6.mjs <level#> <ball> <motor> <timeTier>   env G = game folder (default: current tree; gate-5 baseline worktree at /tmp/wt5/...)
const G=process.env.G||'/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const NM='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const R=(await import(NM+'/node_modules/@dimforge/rapier2d-compat/dist/rapier.mjs')).default;
const {createSim,gearFrom,STEP}=await import(G+'/src/sim.js'); const {LEVELS,prepLevel}=await import(G+'/src/levels.js'); await R.init();
const [li,b,m,tt]=process.argv.slice(2).map(Number); const lv=prepLevel(LEVELS[li-1]); const T=lv.time+tt*5; const rows=[];
for (const wave of ['sq','sin']) for (const hf of [0.05,0.15,0.3,0.55,0.8]) for (const per of [1.6,2.4,3.2]) for (const amp of [4,8]) {
  const S=createSim(R,lv,gearFrom({ball:b,motor:m,payout:0})); let t=0; const cx=(lv.targetMinX+lv.targetMaxX)/2, half=(lv.targetMaxX-lv.targetMinX)/2+amp; const ts=[null,null,null];
  while(t<T){ const s=Math.sin(2*Math.PI*t/per); S.ctl.tx=cx+half*(wave==='sq'?Math.sign(s):s); S.ctl.tl=lv.jibY-lv.topY*hf; S.step(); S.events.length=0; t+=STEP; if(S.stats.protHits>=3)break;
    const p=S.stats.targetsDone>=S.stats.targets?S.pct()*100:0; lv.stars.forEach((x,i)=>{if(ts[i]==null&&p>=x)ts[i]=t}); if(ts[2]!=null)break; }
  rows.push({s:`${wave},${hf},${per},${amp}`,pct:Math.round(S.pct()*100),ts,prot:S.stats.protHits}); S.free(); }
const q=(a,k)=>a[Math.min(a.length-1,Math.floor((a.length-1)*k))];
const fmt=x=>x===Infinity?'never':x.toFixed(1);
const out=[`L${li} ${lv.name} gear b${b}m${m}t${tt} (limit ${T}s, stars ${lv.stars.join('/')})`];
for(const i of [0,1,2]){ const a=rows.map(r=>r.ts[i]??Infinity).sort((x,y)=>x-y); const n=a.filter(x=>x<Infinity).length;
  out.push(`  ${i+1}-star: ${n}/60; time over all 60: Q1 ${fmt(q(a,.25))}  median ${fmt(q(a,.5))}  Q3 ${fmt(q(a,.75))}; fastest ${a.slice(0,3).map(fmt).join(', ')}; under 6 s ${a.filter(x=>x<6).length}, under 20 s ${a.filter(x=>x<20).length}`); }
const p=rows.map(r=>r.pct).sort((x,y)=>x-y); out.push(`  end %: Q1 ${q(p,.25)} median ${q(p,.5)} Q3 ${q(p,.75)}; all: ${p.join(',')}`);
out.push(`  protected-hit fails: ${rows.filter(r=>r.prot>=3).length}/60`);
console.log(out.join('\n'));
