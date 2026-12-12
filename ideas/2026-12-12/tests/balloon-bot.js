window.__hbot=function(lv,maxT,opt){opt=opt||{};const H=window.__hap;H.load(lv);const dt=1/60;let t=0,log=[];window.__silent=1;
 while(t<maxT&&H.state==='play'){const b=H.b,L=H.L;const i=L.blds.findIndex((q,k)=>q[3]&&!L.done[k]);const q=L.blds[i],tx=q[0]+q[1]/2,dx=tx-b.x;
  // highest obstacle top between here and target
  let maxTop=q[2];for(const o of L.blds){const ox0=o[0]-50,ox1=o[0]+o[1]+50;if(ox1>Math.min(b.x,tx)&&ox0<Math.max(b.x,tx))maxTop=Math.min(maxTop,o[2])}
  let ty;
  const dy=q[2]-34-b.y,T=dy>0?Math.sqrt(2*dy/110)+(opt.lag||.9):0,xl=b.x+b.vx*T;if(Math.abs(dx)<q[1]/2-8||(dy>0&&Math.abs(xl-tx)<q[1]/2-12)){ty=q[2]-34+40}// descend onto roof
  else{const dir=Math.sign(dx);let best=null,bd=1e9;for(const bd0 of L.bands){const c=(bd0[0]+bd0[1])/2,w=H.wind(c);if(Math.sign(w)!==dir)continue;let y=Math.min(c,maxTop-34-60);y=Math.max(y,bd0[0]+25);if(y>bd0[1]-15||y>maxTop-34-30)continue;const d=Math.abs(y-b.y);if(d<bd){bd=d;best=y}}
   ty=best===null?maxTop-120:best;
   }
  const on=(b.y+b.vy*(opt.lead||1.4))>ty;
  H.step(dt,on);t+=dt;if(Math.round(t*60)%120===0)log.push([Math.round(t),Math.round(b.x),Math.round(b.y),Math.round(ty),H.delivered,+b.fuel.toFixed(1)])}
 window.__silent=0;return{lv,state:H.state,result:H.result,t:+t.toFixed(1),delivered:H.delivered,fuel:+H.b.fuel.toFixed(1),log:opt.log?log:undefined}};
