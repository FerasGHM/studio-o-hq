window.__sbot=function(lv,mode,N){const S=window.__spin;window.__silent=1;let wins=0,times=[];const res=[];
 for(let n=0;n<N;n++){S.load(lv);const me=S.me;let ang=-Math.PI/2+(Math.random()-.5)*.4;S.launch(Math.cos(ang)*350,Math.sin(ang)*350,.9);let t=0;
  while(S.state==='battle'&&t<120){let c=null;const riv=S.tops.filter(o=>!o.me&&!o.out);
   if(mode==='hold'&&riv.length){c={x:riv[0].x,y:riv[0].y}}
   else if(mode==='smart2'&&riv.length){const dcMe=Math.hypot(me.x-S.cx(),me.y-S.CY);const tg=riv.reduce((a,b)=>Math.hypot(a.x-me.x,a.y-me.y)<Math.hypot(b.x-me.x,b.y-me.y)?a:b);const ux=(me.x-S.cx())/(dcMe||1),uy=(me.y-S.CY)/(dcMe||1),vrad=me.vx*ux+me.vy*uy;if(dcMe>S.R-(window.__K||90)||(vrad>(window.__V||100)&&dcMe>S.R*.4))c={x:S.cx(),y:S.CY};else if(me.s>18){const dx=tg.x-me.x,dy=tg.y-me.y,d=Math.hypot(dx,dy)||1,vt=(me.vx*dx+me.vy*dy)/d;if(vt<120||d>90)c={x:tg.x+(tg.x-S.cx())*(window.__P||0),y:tg.y+(tg.y-S.CY)*(window.__P||0)}}}
   else if(mode==='smart'&&riv.length){const dcMe=Math.hypot(me.x-S.cx(),me.y-S.CY);
    let tg=riv.reduce((a,b)=>Math.hypot(a.x-S.cx(),a.y-S.CY)>Math.hypot(b.x-S.cx(),b.y-S.CY)?a:b);const dct=Math.hypot(tg.x-S.cx(),tg.y-S.CY);
    if(dcMe>S.R-60)c={x:S.cx(),y:S.CY};
    else if(dct>S.R*.45&&me.s>25){// push it outward: aim behind target relative to centre
     c={x:tg.x+(tg.x-S.cx())*.5,y:tg.y+(tg.y-S.CY)*.5}}
    else if(dcMe>50&&me.s>20)c={x:S.cx(),y:S.CY}}
   S.step(1/60,c);t+=1/60}
  if(S.result==='win'){wins++;times.push(t)}else res.push(me.why)}
 window.__silent=0;return{lv,mode,wins,N,why:[...new Set(res)].map(w=>w+':'+res.filter(x=>x==w).length).join(','),medT:times.sort((a,b)=>a-b)[times.length>>1]}};
