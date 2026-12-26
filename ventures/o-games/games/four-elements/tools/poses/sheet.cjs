// Pose sheets without Studio: draws an act or a clip on a boxy R15 figure, frame by frame.
//   lune run tools/poses/dump.luau > /tmp/poses.json
//   node tools/poses/sheet.cjs /tmp/poses.json GustPalm out.png            (an act: seconds around contact)
//   node tools/poses/sheet.cjs /tmp/poses.json hurtR out.png               (a clip: phases 0 to 3)
//   node tools/poses/sheet.cjs /tmp/poses.json GustPalm out.png -0.5 1.1 12 0.2   from, to, frames, startup seconds
// Each frame shows a side view and a three-quarter view. The opponent (grey) stands 6 studs ahead and plays
// the act's `foe` from contact on. What it does NOT show: the throw of the body (act.way and the push
// of the rules), effects, camera, the trailing of loose limbs, and Roblox's own walk cycle.
const fs = require('fs');
const [, , file, name, out, a0, a1, a2, a3] = process.argv;
const data = JSON.parse(fs.readFileSync(file, 'utf8'));
const html = `<!doctype html><body style="margin:0;background:#1b1f2a"><canvas id=c></canvas><script>
const D=${JSON.stringify(data)}, NAME=${JSON.stringify(name)}, ARG=${JSON.stringify([a0, a1, a2, a3].map(x => x === undefined ? null : Number(x)))};
const rad=x=>x*Math.PI/180;
// 3x3 rotations as arrays of rows; CFrame = {r, p}
const I=[[1,0,0],[0,1,0],[0,0,1]];
const mul=(a,b)=>a.map((r,i)=>[0,1,2].map(j=>r[0]*b[0][j]+r[1]*b[1][j]+r[2]*b[2][j]));
const app=(m,v)=>[m[0][0]*v[0]+m[0][1]*v[1]+m[0][2]*v[2],m[1][0]*v[0]+m[1][1]*v[1]+m[1][2]*v[2],m[2][0]*v[0]+m[2][1]*v[1]+m[2][2]*v[2]];
const add=(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]];
const Rx=t=>[[1,0,0],[0,Math.cos(t),-Math.sin(t)],[0,Math.sin(t),Math.cos(t)]];
const Ry=t=>[[Math.cos(t),0,Math.sin(t)],[0,1,0],[-Math.sin(t),0,Math.cos(t)]];
const Rz=t=>[[Math.cos(t),-Math.sin(t),0],[Math.sin(t),Math.cos(t),0],[0,0,1]];
const ang=(x,y,z)=>mul(mul(Rx(x),Ry(y)),Rz(z)); // CFrame.Angles
const cf=(r,p)=>({r,p:p||[0,0,0]});
const cmul=(a,b)=>({r:mul(a.r,b.r),p:add(a.p,app(a.r,b.p))});
const EASE={lin:x=>x,in:x=>x*x*x,out:x=>1-(1-x)**3,io:x=>x*x*(3-2*x),snap:x=>x**5,'':x=>x};
function at(keys,p,g,n){let k=keys.length-1;for(let i=0;i<keys.length;i++){if(keys[i].t>=p){k=i;break}}
  const b=keys[k];const bv=(b.g[g][n]||0);if(k==0||p>=b.t)return bv;const a=keys[k-1];const av=(a.g[g][n]||0);
  return av+(bv-av)*EASE[b.ease]((p-a.t)/(b.t-a.t));}
const limb=(raise,out,twist,s)=>mul(mul(Rx(rad(raise)),Rz(rad(out*s))),Ry(rad(twist*s)));
// As Anim.build, without the small leads and lags. get(g,n) is 1-based like the Luau.
function build(get,spin){const yaw=get(1,2),wy=get(2,2),pitch=get(1,1),wp=get(2,1);
  const lean=mul(Rx(rad(pitch)),Rz(rad(get(1,3)))),bow=mul(Rx(rad(wp)),Rz(rad(get(2,3)))),unhip=Ry(-rad(yaw));const o={};
  o.Rt=cf(mul(lean,Ry(rad(yaw))),[get(1,4),get(1,5),get(1,6)]);
  o.W=cf(mul(mul(unhip,bow),Ry(rad(yaw+wy))));
  const turn=((yaw+wy+180)%360+360)%360-180,tip=((pitch+wp+180)%360+360)%360-180;const cl=(v,a,b)=>Math.max(a,Math.min(b,v));
  o.N=cf(mul(Ry(rad(cl(-turn*0.9+get(3,2),-78,78))),ang(rad(cl(-tip*0.6+get(3,1),-45,45)),0,rad(get(3,3)))));
  const armF=spin?I:Ry(-rad(yaw+wy)),legF=spin?I:unhip;
  for(const [side,s] of [['R',1],['L',-1]]){const arm=s==1?4:5,leg=s==1?6:7;
    o[side+'S']=cf(mul(armF,limb(get(arm,1),get(arm,2),get(arm,4),s)));o[side+'E']=cf(Rx(rad(get(arm,3))));o[side+'W']=cf(Rx(rad(get(arm,5))));
    o[side+'H']=cf(mul(legF,limb(get(leg,1),get(leg,2),get(leg,4),s)));o[side+'K']=cf(Rx(-rad(get(leg,3))));
    o[side+'A']=cf(ang(rad(get(leg,5)),0,rad(-get(leg,2)*s*0.6)));}
  return o;}
// Boxy R15, in studs. Each part: joint, parent, pivot in the parent's frame, box centre and size in its own frame.
const PARTS=[['Rt',null,[0,2.2,0],[0,0,0],[2,0.4,1],'#8fa3c8'],['W','Rt',[0,0.2,0],[0,0.8,0],[2,1.6,1],'#a9bce0'],['N','W',[0,1.6,0],[0,0.6,0],[1.2,1.2,1.2],'#f1d9a8'],
 ['RS','W',[1.5,1.4,0],[0,-0.35,0],[1,0.9,1],'#e0a878'],['RE','RS',[0,-0.8,0],[0,-0.35,0],[1,0.8,1],'#e9b88c'],['RW','RE',[0,-0.75,0],[0,-0.15,0],[1,0.3,1],'#f1d9a8'],
 ['LS','W',[-1.5,1.4,0],[0,-0.35,0],[1,0.9,1],'#78a8e0'],['LE','LS',[0,-0.8,0],[0,-0.35,0],[1,0.8,1],'#8cb8e9'],['LW','LE',[0,-0.75,0],[0,-0.15,0],[1,0.3,1],'#f1d9a8'],
 ['RH','Rt',[0.5,-0.2,0],[0,-0.42,0],[1,0.85,1],'#c07848'],['RK','RH',[0,-0.85,0],[0,-0.42,0],[1,0.85,1],'#cc8a5c'],['RA','RK',[0,-0.85,0],[0,-0.15,-0.1],[1,0.3,1.2],'#5a4030'],
 ['LH','Rt',[-0.5,-0.2,0],[0,-0.42,0],[1,0.85,1],'#4878c0'],['LK','LH',[0,-0.85,0],[0,-0.42,0],[1,0.85,1],'#5c8acc'],['LA','LK',[0,-0.85,0],[0,-0.15,-0.1],[1,0.3,1.2],'#30405a']];
// World boxes of one figure. base: where it stands and which way it faces. planted: feet brought to the floor.
function figure(pose,base,off){const W={},boxes=[];
  for(const [j,par,piv,c,size,col] of PARTS){const parent=par?W[par]:base;W[j]=cmul(cmul(parent,cf(I,piv)),pose[j]);boxes.push({cf:cmul(W[j],cf(I,c)),size,col});}
  let low=1e9;for(const b of boxes)for(const sx of[-1,1])for(const sy of[-1,1])for(const sz of[-1,1]){const p=add(b.cf.p,app(b.cf.r,[sx*b.size[0]/2,sy*b.size[1]/2,sz*b.size[2]/2]));low=Math.min(low,p[1]);}
  const dy=off>=0.5?Math.max(0,-low):-low; // planted, or at least never under the floor
  for(const b of boxes)b.cf.p=add(b.cf.p,[0,dy,0]);return boxes;}
const isAct=!!D.acts[NAME];const src=isAct?D.acts[NAME]:D.clips[NAME];
if(!src){document.title='missing';throw new Error('no act or clip '+NAME)}
const keys=src.keys;const startup=ARG[3]??0.25;
function poseOf(def,t,isact,su){const ks=def.keys;
  if(isact){const now=t<0?ks[0].t*(-t/su>1?1:(-t/su)):t; // wind-up squeezed into the startup
    const spin=def.spin&&now>def.spin[0]&&now<def.spin[1];return [build((g,n)=>at(ks,now,g-1,n-1),spin),at(ks,now,0,6)];}
  return [build((g,n)=>at(ks,t,g-1,n-1),def.spin),at(ks,t,0,6)];}
const from=ARG[0]??(isAct?-startup:0),to=ARG[1]??(isAct?Math.max(keys[keys.length-1].t,0.4):3),N=ARG[2]??12;
const foeDef=isAct&&src.foe?D.acts[src.foe]:null;
const GREY={};
const c=document.getElementById('c'),CW=330,CH=290,cols=Math.min(N,4),rows=Math.ceil(N/cols);
c.width=cols*CW*2;c.height=rows*CH+30;const x=c.getContext('2d');x.fillStyle='#1b1f2a';x.fillRect(0,0,c.width,c.height);
x.fillStyle='#fff';x.font='16px sans-serif';x.fillText(NAME+(isAct?'  (act, seconds from contact; startup '+startup+' s'+(foeDef?'; opponent plays '+src.foe:'')+')':'  (clip, phase 0-1 startup, 1 contact, 1-2 active, 2-3 recovery)'),8,20);
function draw(boxes,ox,oy,yaw,pitch,scale){const V=mul(Rx(pitch),Ry(yaw));const faces=[];
  for(const b of boxes){const h=b.size.map(s=>s/2);const corner=(sx,sy,sz)=>app(V,add(b.cf.p,app(b.cf.r,[sx*h[0],sy*h[1],sz*h[2]])));
    const F=[[[1,-1,-1],[1,1,-1],[1,1,1],[1,-1,1]],[[-1,-1,-1],[-1,-1,1],[-1,1,1],[-1,1,-1]],[[-1,1,-1],[-1,1,1],[1,1,1],[1,1,-1]],[[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1]],[[-1,-1,1],[1,-1,1],[1,1,1],[-1,1,1]],[[-1,-1,-1],[-1,1,-1],[1,1,-1],[1,-1,-1]]];
    const NRM=[[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]];
    F.forEach((f,i)=>{const pts=f.map(p=>corner(...p));const n=app(V,app(b.cf.r,NRM[i]));if(n[2]<=0)return;
      const z=pts.reduce((s,p)=>s+p[2],0)/4;faces.push({pts,z,col:b.col,sh:0.55+0.45*Math.max(0,n[1]*0.6+n[2]*0.5+n[0]*0.2)});});}
  faces.sort((a,b)=>a.z-b.z);
  for(const f of faces){x.beginPath();f.pts.forEach((p,i)=>{const X=ox+p[0]*scale,Y=oy-p[1]*scale;i?x.lineTo(X,Y):x.moveTo(X,Y)});x.closePath();
    x.fillStyle=f.col;x.globalAlpha=1;x.fill();x.fillStyle='#000';x.globalAlpha=1-f.sh;x.fill();x.globalAlpha=1;x.strokeStyle='#10141c';x.lineWidth=1;x.stroke();}}
for(let i=0;i<N;i++){const t=from+(to-from)*i/(N-1);const [pose,off]=poseOf(src,t,isAct,startup);
  // The attacker stands at the origin and looks along -Z; the opponent is 6 studs ahead, looking back.
  let boxes=figure(pose,cf(I,[0,0,0]),off);
  if(isAct){let fp,fo=0;if(foeDef&&t>=-0.05){[fp,fo]=poseOf(foeDef,t,true,0.02)}else{[fp]=[build((g,n)=>(D.stance.Fire.g[g-1][n-1]||0))]}
    boxes=boxes.concat(figure(fp,cf(Ry(Math.PI),[0,0,-6]),fo).map(b=>(b.col=GREY[b.col]||(GREY[b.col]='#'+[1,3,5].map(i=>{const v=parseInt(b.col.substr(i,2),16);const g=Math.round(v*0.35+110);return g.toString(16).padStart(2,'0')}).join('')),b)));}
  const cx=(i%cols)*CW*2,cy=30+Math.floor(i/cols)*CH;const sc=isAct?26:40,mid=isAct?-3:0;
  x.strokeStyle='#39425a';x.strokeRect(cx+0.5,cy+0.5,CW*2-1,CH-1);
  x.strokeStyle='#6b7694';x.beginPath();x.moveTo(cx+6,cy+CH-30);x.lineTo(cx+CW*2-6,cy+CH-30);x.stroke();
  draw(boxes,cx+CW/2+mid*sc,cy+CH-30,-Math.PI/2,0,sc);             // side view: attacker faces right
  draw(boxes,cx+CW*1.5+mid*sc*0.7,cy+CH-30,-Math.PI/2+0.75,0.28,sc); // three-quarter view
  x.fillStyle='#ffd27a';x.font='15px sans-serif';x.fillText((isAct?(t>=0?'+':'')+t.toFixed(2)+' s':'phase '+t.toFixed(2))+(isAct&&Math.abs(t)<1e-6?'  CONTACT':''),cx+8,cy+18);}
document.title='done';
</script></body>`;
(async () => {
  const { chromium } = require('playwright');
  const b = await chromium.launch();
  const p = await b.newPage({ deviceScaleFactor: 1 });
  const errs = [];
  p.on('pageerror', e => errs.push(String(e)));
  await p.setContent(html);
  await p.waitForFunction(() => document.title === 'done' || document.title === 'missing', null, { timeout: 15000 }).catch(() => {});
  if (errs.length) { console.error(errs.join('\n')); await b.close(); process.exit(1); }
  await (await p.$('#c')).screenshot({ path: out });
  await b.close();
  console.log('wrote', out);
})();
