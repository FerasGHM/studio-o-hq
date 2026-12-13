const G = process.env.GAME;
const { bounds } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js');
const [W,H]=[390,844]; const ROT = W < H * 0.8, VW = ROT ? H : W, VH = ROT ? W : H;
const zMax = Math.min(VW / 620, VH / 400);
const r = LEVELS.map((lv,i)=>{const lb=bounds(lv);const z=Math.min(zMax,Math.min(VW / (lb.x1 - lb.x0 + 120), VH / (lb.y1 - lb.y0 + 150)));return [i+1,lv.name,+(11*z).toFixed(1)];});
console.log(r.filter(x=>x[2]<8).map(x=>x.join(' ')).join('\n')); console.log('below 8px:', r.filter(x=>x[2]<8).length);
