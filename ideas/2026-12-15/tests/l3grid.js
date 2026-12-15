(()=>{const F=window.__floe;window.__silent=1;const r={idle:null,w:0,n:0,ex:[]};F.load(2);let n=0;while(F.state==='play'&&n<3000){F.step(1/60);n++}r.idle=F.result+':'+F.why;
for(const a of [60,70,80,90,100])for(const b of [150,170,190,210])for(const h of [0,180,200,230]){F.load(2);F.cut([a,0],[a,600]);F.cut([b,0],[b,600]);if(h)F.cut([0,h],[440,h]);n=0;while(F.state==='play'&&n<3000){F.step(1/60);n++}r.n++;if(F.result==='win'){r.w++;if(r.ex.length<4)r.ex.push([a,b,h])}}
r.rand=window.__fsolve(2,200,3,false);delete r.rand.ex;return r})()
