window.__fsolve=function(lv,trials,maxCuts,timed){const F=window.__floe;window.__silent=1;const out={lv,trials,wins:0,ex:null,idle:null,why:{}};
 F.load(lv);let n=0;while(F.state==='play'&&n<60*50){F.step(1/60);n++}out.idle=F.result+':'+F.why;
 for(let i=0;i<trials;i++){F.load(lv);const k=1+Math.floor(Math.random()*maxCuts);const plan=[];for(let j=0;j<k;j++){const ang=Math.random()*Math.PI,x=Math.random()*F.CW,y=60+Math.random()*500,at=timed?Math.floor(Math.random()*6*60):0;plan.push({at,a:[x-Math.cos(ang)*600,y-Math.sin(ang)*600],b:[x+Math.cos(ang)*600,y+Math.sin(ang)*600]})}
  plan.sort((p,q)=>p.at-q.at);let f=0;n=0;while(F.state==='play'&&n<60*50){for(const p of plan)if(p.at===f){F.cut(p.a,p.b)}F.step(1/60);f++;n++}
  if(F.result==='win'){out.wins++;if(!out.ex)out.ex=plan.map(p=>({at:p.at,a:p.a.map(Math.round),b:p.b.map(Math.round)}))}else out.why[F.why.slice(0,20)]=(out.why[F.why.slice(0,20)]||0)+1}
 window.__silent=0;return out};
