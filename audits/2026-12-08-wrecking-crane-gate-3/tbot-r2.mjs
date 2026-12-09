// Skilled-player approximation: try several pumping strategies, report best time to each star.
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const R = (await import(G+'/node_modules/@dimforge/rapier2d-compat/dist/rapier.mjs')).default;
const { createSim, gearFrom, STEP } = await import('/tmp/r2/src/sim.js');
const { LEVELS, prepLevel } = await import('/tmp/r2/src/levels.js');
await R.init();
const tiers = +(process.argv[2]||0);
const [a,b] = (process.argv[3]||'1-40').split('-').map(Number);
for (let li=a; li<=b; li++){
  const lv = prepLevel(LEVELS[li-1]);
  let best = null;
  for (const hf of [0.05,0.15,0.3,0.55,0.8]) for (const per of [1.6,2.4,3.2]) for (const amp of [4,8]) {
    const S = createSim(R, lv, gearFrom({ball:tiers,motor:tiers,payout:0}));
    const T = lv.time + Math.min(tiers,4)*5; let t=0; const tStar=[null,null,null]; let fail=false;
    const cx=(lv.targetMinX+lv.targetMaxX)/2, half=(lv.targetMaxX-lv.targetMinX)/2+amp;
    while(t<T){
      S.ctl.tx = cx + half*Math.sign(Math.sin(2*Math.PI*t/per));
      S.ctl.tl = lv.jibY - lv.topY*hf;
      S.step(); S.events.length=0; t+=STEP;
      if (S.stats.protHits>=3 || (lv.hits && S.hits>=lv.hits && !S._h)){ if(S.stats.protHits>=3){fail=true;break;} S._h=t; } if (S._h && t-S._h>2.5) break;
      const p=(S.stats.targetsDone>=S.stats.targets)?S.pct()*100:0; lv.stars.forEach((s,i)=>{ if(tStar[i]==null && p>=s) tStar[i]=t; });
      if (p>=100) break;
    }
    const r={hf,per,amp,pct:Math.round(S.pct()*100),fail,prot:S.stats.protHits,tStar};
    S.free();
    const score = fail?-1:r.pct*1000 - (tStar[2]??tStar[1]??tStar[0]??T);
    if(!best||score>best.score) best={...r,score};
  }
  console.log(`L${li} ${lv.name.padEnd(18)} g${tiers} time=${lv.time} best=${best.pct}% fail=${best.fail} prot=${best.prot} t1=${best.tStar[0]?.toFixed(1)} t2=${best.tStar[1]?.toFixed(1)} t3=${best.tStar[2]?.toFixed(1)} [${best.hf},${best.per},${best.amp}]`);
}
