// Draws what film.luau wrote: a contact sheet and, if asked, a video.
//   node tools/film/film.cjs in.json sheet.png [from=-0.2] [to=1] [frames=12] [cols=4] [cam=game|side|front] [zoom=0.7, nearer for side and front] [video=out.mp4] [slow=1] [width=640]
// Needs three once: mkdir -p /tmp/film && cd /tmp/film && npm i three (or THREE=/path/to/node_modules/three), Playwright's Chromium and ffmpeg.
// Colours, soft textures and light are close to Roblox's, not the same: judge shape, timing, place and camera here, and the finish in Studio.
const fs = require('fs'), http = require('http'), path = require('path'), { execFileSync } = require('child_process');
const [, , file, sheet, ...rest] = process.argv;
const o = Object.assign({ from: -0.2, to: 1, frames: 12, cols: 4, cam: 'game', slow: 1, width: 640 }, Object.fromEntries(rest.map(x => x.split('='))));
const THREE = process.env.THREE || '/tmp/film/node_modules/three';
const page = `<!doctype html><body style="margin:0"><script type=module>
import * as T from '/three/build/three.module.js';
const D = await (await fetch('/data')).json();
const W=${+o.width},H=Math.round(W*9/16),CAM='${o.cam}',ZOOM=${+o.zoom||1};
const r=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});r.setSize(W,H);document.body.appendChild(r.domElement);
r.outputColorSpace=T.LinearSRGBColorSpace;T.ColorManagement.enabled=false;
const S=new T.Scene();S.background=new T.Color(0x8fb8d8);S.fog=new T.Fog(0x8fb8d8,90,240);
// nearest last; layers of one beam by their ZOffset
const eyeAt=new T.Vector3();const hemi=new T.HemisphereLight(0xffffff,0x707860,2.0),sun=new T.DirectionalLight(0xfff0d8,1.7);sun.position.set(-30,50,25);r.setTransparentSort((a,b)=>{const q=o=>o.object.userData.d??eyeAt.distanceTo(o.object.position);return q(b)-q(a)||a.id-b.id});S.add(hemi,sun);
const cam=new T.PerspectiveCamera(61,W/H,.1,600);
function cv(n,fn){const c=document.createElement('canvas');c.width=c.height=n;fn(c.getContext('2d'),n);const t=new T.CanvasTexture(c);return t}
const grass=cv(256,(x,n)=>{x.fillStyle='#6a8646';x.fillRect(0,0,n,n);for(let i=0;i<5000;i++){x.fillStyle=['#5b7a3a','#7a9652','#688444'][i%3];x.fillRect(Math.random()*n,Math.random()*n,2,3)}x.strokeStyle='#56703a';x.lineWidth=2;x.strokeRect(0,0,n,n)});
grass.wrapS=grass.wrapT=T.RepeatWrapping;grass.repeat.set(60,60);
const g=new T.Mesh(new T.PlaneGeometry(600,600),new T.MeshLambertMaterial({map:grass}));g.rotation.x=-Math.PI/2;g.position.y=D.floor;S.add(g);
for(let i=0;i<26;i++){const a=i/26*6.283,h=9+7*((i*7)%5)/5;const b=new T.Mesh(new T.BoxGeometry(9,h,9),new T.MeshLambertMaterial({color:[0x6f8a78,0x8a8f9a,0x5d7a5c][i%3]}));b.position.set(Math.cos(a)*105,D.floor+h/2,Math.sin(a)*105);b.rotation.y=a;S.add(b)}
const soft=(a,b)=>cv(128,(x,n)=>{const q=x.createRadialGradient(n/2,n/2,0,n/2,n/2,n/2);for(const [k,v] of a)q.addColorStop(k,'rgba(255,255,255,'+v+')');x.fillStyle=q;x.fillRect(0,0,n,n);if(b)b(x,n)});
const TEX={
 implosion:soft([[0,1],[.4,.5],[1,0]]),shockwave:soft([[0,0],[.72,0],[.86,.9],[.93,.6],[1,0]]),smoke:cv(128,(x,n)=>{for(let i=0;i<26;i++){const a=i*2.4,d=Math.sqrt(i/26)*n*.27,X=n/2+Math.cos(a)*d,Y=n/2+Math.sin(a)*d,R=n*.2;const q=x.createRadialGradient(X,Y,0,X,Y,R);q.addColorStop(0,'rgba(255,255,255,.3)');q.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=q;x.fillRect(0,0,n,n)}}),
 core:soft([[0,1],[.35,.8],[.7,.3],[1,0]]),sparkles:cv(128,(x,n)=>{x.fillStyle='#fff';x.translate(n/2,n/2);for(let i=0;i<4;i++){x.rotate(Math.PI/4);x.beginPath();x.moveTo(-n*.03,0);x.lineTo(0,-n*(i%2?.48:.3));x.lineTo(n*.03,0);x.lineTo(0,n*(i%2?.48:.3));x.fill()}}),
 Square:cv(8,(x,n)=>{x.fillStyle='#fff';x.fillRect(0,0,n,n)})};TEX.fire=TEX.core;
const texOf=s=>{for(const k of ['implosion','shockwave','core_main','smoke','sparkles','Square','fire'])if(s.includes(k))return TEX[k.replace('_main','')];return null};
const mat4=(c,m=new T.Matrix4())=>m.set(c[3],c[4],c[5],c[0],c[6],c[7],c[8],c[1],c[9],c[10],c[11],c[2],0,0,0,1);
const at=(l,k)=>{if(k<=l[0][0])return l[0].slice(1);for(let i=1;i<l.length;i++)if(k<=l[i][0]){const a=l[i-1],b=l[i],u=(k-a[0])/Math.max(1e-6,b[0]-a[0]);return a.slice(1).map((v,j)=>v+(b[j+1]-v)*u)}return l[l.length-1].slice(1)};
const box=new T.BoxGeometry(1,1,1),ball=new T.SphereGeometry(.5,14,10),cyl=new T.CylinderGeometry(.5,.5,1,18);cyl.rotateZ(Math.PI/2);
const geo=(v,f)=>{const g=new T.BufferGeometry(),a=[];for(const t of f)for(const i of t)a.push(...v[i]);g.setAttribute('position',new T.Float32BufferAttribute(a,3));g.computeVertexNormals();return g};
const h=.5,wedge=geo([[-h,-h,-h],[h,-h,-h],[h,-h,h],[-h,-h,h],[-h,h,h],[h,h,h]],[[0,1,2],[0,2,3],[3,2,5],[3,5,4],[0,4,5],[0,5,1],[0,3,4],[1,5,2]]);
const corner=geo([[-h,-h,-h],[h,-h,-h],[h,-h,h],[-h,-h,h],[h,h,-h]],[[0,1,2],[0,2,3],[0,4,1],[1,4,2],[2,4,3],[3,4,0]]);
const SK={0:{skin:0xf1c9a0,top:0x3f9fc8,leg:0x2a3350},1:{skin:0xb9764c,top:0xc23a30,leg:0x5a1f22}};
const list=x=>Array.isArray(x)?x:[];for(const f of D.frames)for(const k of ["parts","beams","puffs"])f[k]=list(f[k]);
let live=[];
function draw(f){for(const m of live){S.remove(m);if(m.own)m.geometry.dispose();m.material.dispose()}live=[];
 const add=(m,own)=>{m.own=own;S.add(m);live.push(m);return m};
 f.bodies.forEach((b,who)=>b.forEach((c,i)=>{const [n,x,y,z]=D.sizes[i];const k=SK[who];const col=n==='Neck'||/Wrist/.test(n)?k.skin:/Shoulder|Elbow/.test(n)?k.skin:n==='Waist'?k.top:k.leg;
  const m=add(new T.Mesh(box,new T.MeshLambertMaterial({color:col})));m.matrixAutoUpdate=false;mat4(c,m.matrix);m.matrix.scale(new T.Vector3(x*.99,y,z*.99));
  if(n==='Neck'){for(const s of[-.25,.25]){const e=add(new T.Mesh(box,new T.MeshBasicMaterial({color:0x111111})));e.matrixAutoUpdate=false;mat4(c,e.matrix);e.matrix.multiply(new T.Matrix4().makeTranslation(s,.1,-.61));e.matrix.scale(new T.Vector3(.16,.28,.05))}}}));
 for(const [c,z,col,clear,shape,neon] of f.parts){const M=neon?T.MeshBasicMaterial:T.MeshLambertMaterial;const m=add(new T.Mesh(shape==1?ball:shape==2?cyl:shape==3?wedge:shape==4?corner:box,new M({color:new T.Color(col[0]/255,col[1]/255,col[2]/255),transparent:clear>.01,opacity:1-clear,side:shape>2?T.DoubleSide:T.FrontSide,depthWrite:clear<.5})));m.matrixAutoUpdate=false;mat4(c,m.matrix);m.matrix.scale(new T.Vector3(...z))}
 // camera
 if(CAM==='game'){const m=mat4(f.cam);m.decompose(cam.position,cam.quaternion,new T.Vector3());cam.fov=f.fov}
 else{const a=f.bodies[0][1],b=f.bodies[1][1];const mid=new T.Vector3((a[0]+b[0])/2,D.floor+4+Math.max(0,(a[1]+b[1])/2-D.floor-4)*.6,(a[2]+b[2])/2);const gap=Math.hypot(a[0]-b[0],a[1]-b[1],a[2]-b[2]);const d=Math.max(15,gap*.9+8)*ZOOM;cam.position.copy(mid).add(CAM==='front'?new T.Vector3(d*.7,d*.35,d*.7):new T.Vector3(0,d*.12,d));cam.lookAt(mid);cam.fov=55}
 cam.updateProjectionMatrix();cam.updateMatrixWorld();const eye=cam.position;eyeAt.copy(eye);
 // beams
 for(const b of f.beams){const A=mat4(b.a),B=mat4(b.b);const p0=new T.Vector3().setFromMatrixPosition(A),p3=new T.Vector3().setFromMatrixPosition(B);const xa=new T.Vector3().setFromMatrixColumn(A,0),xb=new T.Vector3().setFromMatrixColumn(B,0),za=new T.Vector3().setFromMatrixColumn(A,2);
  const p1=p0.clone().addScaledVector(xa,b.c0),p2=p3.clone().addScaledVector(xb,-b.c1);const n=Math.max(1,Math.min(20,b.n)),pos=[],col=[],uv=[],idx=[];const curve=new T.CubicBezierCurve3(p0,p1,p2,p3);
  for(let i=0;i<=n;i++){const k=i/n,p=curve.getPoint(k),t=curve.getTangent(k);if(t.lengthSq()<1e-6)t.set(0,1,0);const s=b.face?new T.Vector3().crossVectors(t,eye.clone().sub(p)).normalize():new T.Vector3().crossVectors(t,za).normalize();const w=(b.w0+(b.w1-b.w0)*k)/2;
   const c=at(b.color,k),a=1-at(b.clear,k)[0];for(const q of[-1,1]){pos.push(p.x+s.x*w*q,p.y+s.y*w*q,p.z+s.z*w*q);col.push(c[0]/255,c[1]/255,c[2]/255,a);uv.push(k,(q+1)/2)}if(i<n){const j=i*2;idx.push(j,j+1,j+2,j+1,j+3,j+2)}}
  const G=new T.BufferGeometry();G.setAttribute('position',new T.Float32BufferAttribute(pos,3));G.setAttribute('color',new T.Float32BufferAttribute(col,4));G.setAttribute('uv',new T.Float32BufferAttribute(uv,2));G.setIndex(idx);
  add(new T.Mesh(G,new T.MeshBasicMaterial({vertexColors:true,transparent:true,depthWrite:false,side:T.DoubleSide,map:texOf(b.tex)})),true).userData.d=p0.clone().add(p3).multiplyScalar(.5).distanceTo(eye)-(b.z||0)}
 // particles
 const R=new T.Vector3().setFromMatrixColumn(cam.matrixWorld,0),U=new T.Vector3().setFromMatrixColumn(cam.matrixWorld,1),by={};
 for(const p of f.puffs)(by[p[0]]??=[]).push(p);
 for(const id in by){const K=D.kinds[id-1],pos=[],col=[],uv=[],idx=[];
  for(const [,x,y,z,k,q,vx,vy,vz] of by[id]){const s=at(K.size,k)[0]/2,a=1-at(K.clear,k)[0],c=at(K.color,k),sq=at(K.squash,k)[0];let u=R.clone(),v=U.clone();const P=new T.Vector3(x,y,z),V=new T.Vector3(vx,vy,vz);
   if(K.face==='VelocityPerpendicular'&&V.lengthSq()>1e-9){V.normalize();u.crossVectors(V,Math.abs(V.y)>.9?new T.Vector3(1,0,0):new T.Vector3(0,1,0)).normalize();v.crossVectors(V,u)}
   else if(K.face==='VelocityParallel'&&V.lengthSq()>1e-9){v=V.normalize();u=new T.Vector3().crossVectors(v,eye.clone().sub(P)).normalize()}
   else{const C=Math.cos(q),Z=Math.sin(q);const n=u.clone().multiplyScalar(C).addScaledVector(v,Z);v=v.clone().multiplyScalar(C).addScaledVector(u,-Z);u=n}
   const su=s*(sq>0?1/(1+sq):1-sq),sv=s*(sq>0?1+sq:1/(1-sq));P.addScaledVector(eye.clone().sub(P).normalize(),K.front);const j=pos.length/3;
   for(const [e,w] of[[-1,-1],[1,-1],[1,1],[-1,1]]){pos.push(P.x+u.x*su*e+v.x*sv*w,P.y+u.y*su*e+v.y*sv*w,P.z+u.z*su*e+v.z*sv*w);col.push(c[0]/255,c[1]/255,c[2]/255,a);uv.push((e+1)/2,(w+1)/2)}idx.push(j,j+1,j+2,j,j+2,j+3)}
  const G=new T.BufferGeometry();G.setAttribute('position',new T.Float32BufferAttribute(pos,3));G.setAttribute('color',new T.Float32BufferAttribute(col,4));G.setAttribute('uv',new T.Float32BufferAttribute(uv,2));G.setIndex(idx);
  add(new T.Mesh(G,new T.MeshBasicMaterial({vertexColors:true,transparent:true,depthWrite:false,side:T.DoubleSide,map:texOf(K.tex),blending:K.glow>.75?T.AdditiveBlending:T.NormalBlending})),true).userData.d=new T.Vector3(...by[id][0].slice(1,4)).distanceTo(eye)-K.front}
 const dim=1+Math.min(0,f.dim)*2.2;hemi.intensity=2.0*dim;sun.intensity=1.7*dim;
 r.render(S,cam)}
window.shot=t=>{let b=D.frames[0];for(const f of D.frames)if(Math.abs(f.t-t)<Math.abs(b.t-t))b=f;draw(b);return [r.domElement.toDataURL('image/jpeg',.88),b.t,b.text]};
window.last=D.frames[D.frames.length-1].t;window.ready=true;
</script>`;
(async () => {
  const server = http.createServer((q, a) => {
    if (q.url === '/data') return fs.createReadStream(file).pipe(a);
    if (q.url.startsWith('/three/')) { a.setHeader('content-type', 'text/javascript'); return fs.createReadStream(path.join(THREE, q.url.slice(7))).pipe(a); }
    a.setHeader('content-type', 'text/html'); a.end(page);
  }).listen(0);
  const { chromium } = require('playwright');
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage();
  p.on('pageerror', e => console.error(String(e)));
  await p.goto('http://127.0.0.1:' + server.address().port);
  await p.waitForFunction(() => window.ready, null, { timeout: 30000 });
  const dir = fs.mkdtempSync('/tmp/film-');
  const from = +o.from, to = +o.to;
  const grab = async (list, name) => {
    let i = 0;
    for (const t of list) {
      const [url, at] = await p.evaluate(t => shot(t), t);
      const f = path.join(dir, name + String(i++).padStart(4, '0'));
      fs.writeFileSync(f + '.jpg', Buffer.from(url.split(',')[1], 'base64'));
      if (name === 's') execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', f + '.jpg', '-vf', `drawtext=text='${at.toFixed(2)}':x=8:y=8:fontsize=22:fontcolor=yellow:box=1:boxcolor=black@0.5`, '-q:v', '3', f + 'x.jpg']);
    }
  };
  if (sheet !== '-') {
    const n = +o.frames;
    await grab(Array.from({ length: n }, (_, i) => from + (to - from) * i / (n - 1)), 's');
    execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', path.join(dir, 's%04dx.jpg'), '-vf', `tile=${o.cols}x${Math.ceil(n / o.cols)}`, '-frames:v', '1', sheet]);
  }
  if (o.video) {
    const n = Math.round((to - from) * 60);
    await grab(Array.from({ length: n }, (_, i) => from + i / 60), 'v');
    execFileSync('ffmpeg', ['-v', 'error', '-y', '-framerate', String(60 / o.slow), '-i', path.join(dir, 'v%04d.jpg'), '-pix_fmt', 'yuv420p', '-crf', '20', o.video]);
  }
  fs.rmSync(dir, { recursive: true });
  await b.close(); server.close();
})();
