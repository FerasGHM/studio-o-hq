// Pounce bots. idle: no input. spam: a random leap every 0.8 s. ear: sees only ripples (no mouse ids or positions), notices each one after `delay` s,
// remembers them, pairs consecutive squeaks of the same depth to estimate speed, and leaps at the predicted landing spot with aim noise.
window.__fbot=function(li,N,opt){const P=window.__pounce,L=P.LV[li],dt=1/60;const out={win:0,N,why:{},caught:0,leaps:0,secs:0};
 for(let n=0;n<N;n++){const S=P.mk(li,1000+n*17);let f=0,last=-9;const mem=[],known=new Set();
  while(!S.res&&f<60*120){
   if(opt.kind==='spam'&&S.t-last>.8){if(P.leap(S,20+S.R()*400))last=S.t}
   if(opt.kind==='ear'){
    for(const r of S.ripples){const key=r.t.toFixed(4)+':'+r.x.toFixed(1);if(!known.has(key)&&S.t-r.t>=opt.delay){known.add(key);mem.push({x:r.x+(S.R()-.5)*opt.noise*.5,deep:r.d>50,t:r.t})}}
    while(mem.length&&S.t-mem[0].t>3)mem.shift();
    if(S.fox.st==='stand'&&S.t-last>.25){let best=null;
     for(let j=mem.length-1;j>=0;j--){const b=mem[j];if(S.t-b.t>1.8)break;let a=null;for(let i=j-1;i>=0;i--){const c=mem[i];const g=b.t-c.t;if(g<.6||g>1.9||c.deep!==b.deep)continue;if(Math.abs(b.x-c.x)<=85*g){a=c;break}}
      const v=a?(b.x-a.x)/(b.t-a.t):0;if(!a&&!opt.guess)continue;
      let tx=b.x;for(let it=0;it<5;it++){const d=Math.max(40,Math.abs(tx-S.fox.x));tx=b.x+v*(S.t-b.t+.35+d/450)}
      const d=Math.max(40,Math.abs(tx-S.fox.x));if(20+d*.28<(b.deep?77:32))continue;if(tx<20||tx>420)continue;
      const sc=(S.t-b.t)+(a?0:.6);if(!best||sc<best.sc)best={tx,sc}}
     if(best){P.leap(S,best.tx+(S.R()-.5)*opt.noise);last=S.t;out.leaps++}}
   }
   P.sim(S,L,dt);f++}
  out.caught+=S.caught;out.secs+=S.t;if(S.res==='win')out.win++;else out.why[S.res]=(out.why[S.res]||0)+1}
 out.secs=+(out.secs/N).toFixed(1);return out};
