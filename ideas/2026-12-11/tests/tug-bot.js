// runs inside page: returns per-level results
window.__runBot=function(lvIdx,maxT,via){via=(via||[]).slice();const T=window.__tug;T.load(lvIdx);const S=T.SL,Wd=T.SW;
 const angd=(a,b)=>{let d=a-b;while(d>Math.PI)d-=2*Math.PI;while(d<-Math.PI)d+=2*Math.PI;return d};
 const angPi=(a,b)=>{let d=angd(a,b);if(d>Math.PI/2)d-=Math.PI;if(d<-Math.PI/2)d+=Math.PI;return d};
 function boxPt(th,off){const c=Math.cos(th),s=Math.sin(th),hx=S/2+off,hy=Wd/2+off;const k=Math.min(hx/Math.abs(c||1e-9),hy/Math.abs(s||1e-9));return[c*k,s*k]}
 const cands=[];for(const x of[-105,-60,-30,0,30,60,105])for(const sd of[-1,1])cands.push({lx:x,ly:sd*Wd/2,fx:0,fy:-sd});for(const y of[-18,0,18])for(const e of[-1,1])cands.push({lx:e*S/2,ly:y,fx:-e,fy:0});
 let cur=null,hold=0,t=0;const dt=1/60;
 while(t<maxT&&T.state==='play'){const sh=T.ship,tg=T.tug;let b=via.length?via[0]:T.L.berth;if(via.length&&Math.hypot(sh.x-b[0],sh.y-b[1])<25&&Math.abs(angPi(b[2],sh.a))<.12){via.shift();b=via.length?via[0]:T.L.berth}
  const c=Math.cos(sh.a),s=Math.sin(sh.a);
  let ax=(b[0]-sh.x)*.35-sh.vx*1.6,ay=(b[1]-sh.y)*.35-sh.vy*1.6;const K=window.__K||[1.2,6,14];const al=angPi(b[2],sh.a)*K[0]-sh.w*K[1];
  const lax=ax*c+ay*s,lay=-ax*s+ay*c;
  const scf=k=>{const tau=k.lx*k.fy-k.ly*k.fx;return k.fx*lax+k.fy*lay+tau/60*al*K[2]-Math.abs(tau)*.08};if(hold<=0){let best=null,bs=-1e9;for(const k of cands){const sc=scf(k);if(sc>bs){bs=sc;best=k}}if(!cur||scf(cur)<bs*.75-1)cur=best;hold=1}cur.sc=scf(cur);
  hold-=dt;
  const str=Math.max(0,Math.min(1,cur.sc/12));
  // contact point local -> approach angle
  const th=Math.atan2(cur.ly,cur.lx);const dx=tg.x-sh.x,dy=tg.y-sh.y,tlx=dx*c+dy*s,tly=-dx*s+dy*c,tth=Math.atan2(tly,tlx);
  // where tug is relative to the contact face
  const nx=-cur.fx,ny=-cur.fy;const along=(tlx-cur.lx)*nx+(tly-cur.ly)*ny;const lat=Math.hypot(tlx-cur.lx-along*nx,tly-cur.ly-along*ny);
  let tx,ty;
  if(along>0&&lat<26){const d=str>.05?-25*str:25;tx=cur.lx+nx*d;ty=cur.ly+ny*d}
  else{const dth=angd(th,tth),nt=tth+Math.max(-.6,Math.min(.6,dth));[tx,ty]=boxPt(nt,38);if(Math.abs(dth)<.25){tx=cur.lx+nx*35;ty=cur.ly+ny*35}}
  const ctl={x:sh.x+tx*c-ty*s,y:sh.y+tx*s+ty*c};
  for(let i=0;i<1;i++)T.step(dt,ctl);t+=dt;if(window.__log&&Math.round(t*60)%300===0)window.__log.push([b[0],b[1],Math.round(lax),Math.round(lay),+al.toFixed(2),+t.toFixed(0),Math.round(sh.x),Math.round(sh.y),+sh.a.toFixed(2),Math.round(tg.x),Math.round(tg.y),cur.lx,cur.ly,+cur.sc.toFixed(1)])}
 return{lv:lvIdx,state:T.state,result:T.result,t:+t.toFixed(1),dmg:T.dmg,pos:[Math.round(T.ship.x),Math.round(T.ship.y)],a:+T.ship.a.toFixed(2)}};
