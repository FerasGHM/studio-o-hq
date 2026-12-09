const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const R = (await import(G+'/node_modules/@dimforge/rapier2d-compat/dist/rapier.mjs')).default;
const { createSim, gearFrom, STEP } = await import(G+'/src/sim.js');
const { prepLevel, dailyLevel } = await import(G+'/src/levels.js');
await R.init();
const tiers=+process.argv[2];
for (let d=0; d<14; d++){
  const ds = new Date(Date.UTC(2026,11,8+d)).toISOString().slice(0,10);
  const lv = prepLevel(dailyLevel(ds)); let best=null;
  const nb = lv.buildings.reduce((n,b)=>n+b.rows.join('').replace(/\./g,'').length,0);
  for (const hf of [0.05,0.15,0.3,0.55]) for (const per of [1.6,2.4,3.2]) for (const amp of [4,8]) {
    const S = createSim(R, lv, gearFrom({ball:tiers,motor:tiers,payout:0}));
    const T = lv.time + tiers*5; let t=0; let t1=null,t3=null;
    const cx=(lv.targetMinX+lv.targetMaxX)/2, half=(lv.targetMaxX-lv.targetMinX)/2+amp;
    while(t<T){ S.ctl.tx = cx + half*Math.sign(Math.sin(2*Math.PI*t/per)); S.ctl.tl = lv.jibY - lv.topY*hf; S.step(); S.events.length=0; t+=STEP;
      if (S.stats.protHits>=3) break; const ok=S.stats.targetsDone>=S.stats.targets; const p=ok?S.pct()*100:0;
      if(t1==null&&p>=lv.stars[0])t1=t; if(t3==null&&p>=lv.stars[2]){t3=t;break;} }
    const r={pct:Math.round(S.pct()*100),t1,t3,prot:S.stats.protHits}; S.free();
    const sc=(r.t3!=null?1e6-r.t3:0)+(r.t1!=null?1e3-r.t1:0)+r.pct; if(!best||sc>best.sc) best={...r,sc};
  }
  console.log(ds,'w'+(lv.w+1),'blocks',nb,'targets',lv.targets,'time',lv.time,'best',best.pct+'%','t1',best.t1?.toFixed(1),'t3',best.t3?.toFixed(1));
}
