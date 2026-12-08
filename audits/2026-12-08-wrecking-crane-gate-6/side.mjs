// Gate 5: sideways-only play in the sim: cable length held at the level's start length (what a sideways-only touch drag does), gear 0.
// Sweeps wave, period, amplitude and centre. Arg: level #
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const R=(await import(G+'/node_modules/@dimforge/rapier2d-compat/dist/rapier.mjs')).default;
const {createSim,gearFrom,STEP}=await import(G+'/src/sim.js'); const {LEVELS,prepLevel}=await import(G+'/src/levels.js'); await R.init();
const li=+process.argv[2]; const lv=prepLevel(LEVELS[li-1]); let n=0, pass=0, any=0; const res=[];
for (const wave of ['sq','sin']) for (const per of [1.2,1.6,2.0,2.4,3.2]) for (const amp of [2,3,4,6]) for (const c of [0,0.5,1]) {
  const S=createSim(R,lv,gearFrom({ball:0,motor:0,payout:0})); const cx=lv.targetMinX+(lv.targetMaxX-lv.targetMinX)*c; let t=0, first=null, p1=null;
  while(t<(+process.env.T||15)){ const s=Math.sin(2*Math.PI*t/per); S.ctl.tx=cx+amp*(wave==='sq'?Math.sign(s):s); S.ctl.tl=lv.startLen; S.step(); S.events.length=0; t+=STEP;
    if(first==null&&S.pct()>0) first=t; if(p1==null&&S.stats.targetsDone>=S.stats.targets&&S.pct()*100>=lv.stars[0]) p1=t; }
  n++; if(first!=null) any++; if(p1!=null) pass++; res.push(Math.round(S.pct()*100)); S.free(); }
res.sort((a,b)=>a-b);
console.log(`L${li} ${lv.name}: startLen ${lv.startLen.toFixed(1)} (ball y ${(lv.jibY-lv.startLen).toFixed(1)} m, site top ${lv.topY.toFixed(1)} m). Sideways-only, gear 0, ${+process.env.T||15} s: any damage in ${any}/${n}, 1-star in ${pass}/${n}; median % ${res[n>>1]}, max ${res[n-1]}`);
