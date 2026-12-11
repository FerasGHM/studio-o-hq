window.__solve=function(lv,trials,k){const M=window.__mw;let best=null,bs=-1,wins=0,first=null;const rnd=(a,b)=>a+Math.random()*(b-a);
 for(let i=0;i<trials;i++){M.load(lv);const ps=[];for(let j=0;j<k;j++){const x=rnd(40,900),y=rnd(80,480),a=rnd(-.9,.9)+(Math.random()<.5?Math.PI:0),l=rnd(120,230);ps.push([x,y,x+Math.cos(a)*l,y+Math.sin(a)*l])}
  M.setPlanks(ps);const r=M.run(25);const tot=r.cups.reduce((a,b)=>a+b,0);if(r.result==='win'){wins++;if(!first)first=ps.map(p=>p.map(Math.round))}if(tot>bs){bs=tot;best=ps.map(p=>p.map(Math.round))}}
 return{lv,trials,wins,bs,best,first}};
