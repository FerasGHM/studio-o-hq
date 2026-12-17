// beam search over hold/release every 6 frames; proves each level winnable; also idle/hold/pulse
window.__pbot=function(li,W,wantPearls){const P=window.__puff,L=P.LV[li],dt=1/60,K=6;
 const run=(pol)=>{let S=P.mk(li),f=0;while(!S.dead&&!S.won&&f<60*60){P.sim(S,L,dt,pol(f,S));f++}return S.won?'win':'lose:'+S.dead};
 const out={idle:run(()=>false),hold:run(()=>true),pulse:run(f=>(f%30)<15)};
 let beam=[{S:P.mk(li),plan:[]}],best=null;
 for(let it=0;it<2000&&beam.length;it++){const nb=[];for(const b of beam)for(const h of[0,1]){const S=P.clone(b.S);for(let k=0;k<K;k++)P.sim(S,L,dt,!!h);if(S.dead)continue;const n={S,plan:b.plan.concat(h)};if(S.won){const p=S.got.reduce((a,c)=>a+c,0);if(!best||p>best.p)best={p,plan:n.plan};continue}nb.push(n)}
  // score: progress + pearls + stay central-ish; keep diverse by y bucket
  nb.forEach(n=>{const S=n.S;const c=L.cols.find(c=>c[0]+40>S.x);let ty=c?(c[1]+c[2])/2:470;if(wantPearls){const pi=L.pearls.findIndex((p,i)=>!S.got[i]&&p[0]+20>S.x&&(!c||p[0]<c[0]));if(pi>=0)ty=L.pearls[pi][1]}n.sc=S.x-Math.abs(S.y-ty)*.5+(wantPearls?S.got.reduce((a,c)=>a+c,0)*400:0)+Math.random()*20});nb.sort((a,b)=>b.sc-a.sc);
  const seen={};beam=[];for(const n of nb){const key=Math.round(n.S.y/12)+':'+Math.round(n.S.s*5)+':'+Math.round(n.S.vy/40)+':'+n.S.got.join('');if(seen[key])continue;seen[key]=1;beam.push(n);if(beam.length>=W)break}
  if(best&&best.p===3)break}
 out.win=!!best;out.pearls=best?best.p:0;
 if(best){const S=P.mk(li);let f=0;for(const h of best.plan)for(let k=0;k<K;k++){P.sim(S,L,dt,!!h);f++}out.time=+(f/60).toFixed(1);out.holdPct=Math.round(100*best.plan.filter(x=>x).length/best.plan.length)}
 return out};
