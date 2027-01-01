// Borrowed Eyes bots, driving the pure sim in window.__eyes on a fixed 1/60 step.
// idle: no input. random: taps a random cell every second. planner: beam search (proves each room can be won).
// reactive: a human-like player. It follows the shortest path, but before each step it checks whether the next
// cell stays out of the cats' light for the next `look` seconds (the cones are on screen), and waits if not.
// With `plan`, the check covers the next `plan` cells of the route, as a player tapping a spot a few cells ahead would.
// It decides every `tick` seconds and sometimes hesitates or misjudges (noise).
window.__ebot=function(li,opt){const E=window.__eyes,L=E.LV[li],dt=1/60;
 const distMap=(gx,gy)=>{const D={};const q=[[gx,gy]];D[gx+','+gy]=0;while(q.length){const [x,y]=q.shift();for(const [a,b] of[[1,0],[-1,0],[0,1],[0,-1]]){const nx=x+a,ny=y+b,k=nx+','+ny;if(!E.wall(L,nx,ny)&&!(k in D)){D[k]=D[x+','+y]+1;q.push([nx,ny])}}}return D};
 const S0=E.mk(li),Dc=distMap(...S0.cheese),Dh=distMap(...S0.home);
 const h=S=>(S.got?0:100+Dh[S.cheese[0]+','+S.cheese[1]])+(S.got?Dh:Dc)[S.m.tx+','+S.m.ty];
 const run=(S,n)=>{for(let i=0;i<n&&!S.res;i++)E.sim(S,L,dt)};
 if(opt.kind==='idle'){const S=E.mk(li);run(S,60*200);return S.res}
 if(opt.kind==='random'){let w=0;const out={};for(let r=0;r<opt.N;r++){let s=r*9301+7;const R=()=>(s=(s*16807)%2147483647)/2147483647;const S=E.mk(li);let f=0;
   while(!S.res){if(f%60===0)E.go(S,L,1+Math.floor(R()*9),1+Math.floor(R()*16));E.sim(S,L,dt);f++}out[S.res]=(out[S.res]||0)+1}return out}
 if(opt.kind==='planner'){let beam=[E.mk(li)];const T=15;for(let it=0;it<2000;it++){const nb=[];
   for(const S of beam){for(const a of[[0,0],[1,0],[-1,0],[0,1],[0,-1]]){const C=E.clone(S);if(a[0]||a[1]){if(!E.step1(C,L,a[0],a[1]))continue}else C.m.path=[];run(C,T);if(C.res==='win')return{win:true,t:+C.t.toFixed(1)};if(C.res)continue;nb.push(C)}}
   const seen={};beam=nb.sort((a,b)=>h(a)+a.seen*5-h(b)-b.seen*5).filter(S=>{const k=S.m.tx+','+S.m.ty+','+S.got;if(seen[k])return false;seen[k]=1;return true}).slice(0,opt.W||60);if(!beam.length)return{win:false,why:'dead'}}return{win:false,why:'timeout'}}
 if(opt.kind==='reactive'){const out={win:0,N:opt.N,why:{},secs:0};for(let r=0;r<opt.N;r++){let s=r*7919+3;const R=()=>(s=(s*16807)%2147483647)/2147483647;const S=E.mk(li);let f=0;
   while(!S.res){if(f%Math.round(opt.tick*60)===0&&Math.hypot(S.m.x-(S.m.tx+.5),S.m.y-(S.m.ty+.5))<.05){
     const D=S.got?Dh:Dc;let best=null;for(const a of[[1,0],[-1,0],[0,1],[0,-1]]){const nx=S.m.tx+a[0],ny=S.m.ty+a[1];const d=D[nx+','+ny];if(d===undefined)continue;if(!best||d<best.d)best={a,d}}
     const ahead=a=>{const p=[[S.m.tx+a[0],S.m.ty+a[1]]];for(let k=1;k<(opt.plan||1);k++){const [x,y]=p[p.length-1];let nb=null;for(const b of[[1,0],[-1,0],[0,1],[0,-1]]){const d=D[(x+b[0])+','+(y+b[1])];if(d!==undefined&&d<D[x+','+y]&&(!nb||d<nb.d))nb={c:[x+b[0],y+b[1]],d}}if(!nb)break;p.push(nb.c)}return p};
     const safe=a=>{const C=E.clone(S);if(a)C.m.path=(a===best?.a?ahead(a):[[S.m.tx+a[0],S.m.ty+a[1]]]);else C.m.path=[];for(let i=0;i<opt.look*60&&!C.res;i++){E.sim(C,L,dt);if(C.seen>0)return false}return C.res!=='lose:seen'};
     if(R()<opt.noise){if(best)E.step1(S,L,best.a[0],best.a[1])} // misjudged: goes anyway
     else if(best&&safe(best.a))E.step1(S,L,best.a[0],best.a[1]);
     else if(!safe(null)){// current spot unsafe: dodge to any safe neighbour
       for(const a of[[1,0],[-1,0],[0,1],[0,-1]])if(!E.wall(L,S.m.tx+a[0],S.m.ty+a[1])&&safe(a)){E.step1(S,L,a[0],a[1]);break}}}
    E.sim(S,L,dt);f++}
   out.secs+=S.t;if(S.res==='win')out.win++;else out.why[S.res]=(out.why[S.res]||0)+1}out.secs=+(out.secs/opt.N).toFixed(1);return out}};
