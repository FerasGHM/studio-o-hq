window.__hbot=function(li,N,delay,noise){const P=window.__puff,L=P.LV[li],dt=1/60;let w=0;const why={};
for(let n=0;n<N;n++){const S=P.mk(li),hist=[];let f=0,h=false;while(!S.dead&&!S.won&&f<3600){hist.push({y:S.y,vy:S.vy,x:S.x});const o=hist[Math.max(0,hist.length-1-delay)];
 const c=L.cols.find(c=>c[0]+40>o.x);let ty=c?(c[1]+c[2])/2:470;const kk=S.sharks.find(k=>!k.fled&&k.x>o.x-20&&k.x-o.x<260);
 if(f%6===0)h=(o.y+o.vy*.45+(Math.random()-.5)*noise)>ty;const near=kk&&Math.abs(kk.x-o.x)<150;P.sim(S,L,dt,near?true:h);f++}
 if(S.won)w++;else why[S.dead.slice(0,18)]=(why[S.dead.slice(0,18)]||0)+1}return{li,w,N,why}};
