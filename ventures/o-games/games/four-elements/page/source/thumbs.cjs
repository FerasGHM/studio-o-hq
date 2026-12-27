// node thumbs.cjs <json: {F,L,C,T,D: {src,pos,scale,f}}> <outdir>
const {chromium}=require('playwright'),fs=require('fs'),path=require('path');
const cfg=JSON.parse(fs.readFileSync(process.argv[2])),out=process.argv[3];
const b=p=>'data:image/png;base64,'+fs.readFileSync(p).toString('base64');
const font=fs.readFileSync(path.join(__dirname,'page/m.woff2')).toString('base64');
const css=`@font-face{font-family:M;src:url(data:font/woff2;base64,${font})}*{margin:0;box-sizing:border-box}body{width:1920px;height:1080px;overflow:hidden;background:#000;position:relative;font-family:M;font-style:italic}
.i{position:absolute;inset:0;background-size:cover;background-repeat:no-repeat}
.t{position:absolute;color:#fff;-webkit-text-stroke:18px #0d1020;paint-order:stroke fill;text-transform:uppercase;line-height:.95;filter:drop-shadow(0 8px 14px #0009)}
.bar{display:flex;gap:10px;transform:skewX(-12deg)}.bar i{height:14px;flex:1;box-shadow:0 0 0 5px #0d1020}`;
const bar=w=>`<div class=bar style="width:${w}px"><i style="background:#ff5a2a"></i><i style="background:#3da0ff"></i><i style="background:#c98b4b"></i><i style="background:#cfeeee"></i></div>`;
const img=(k,x='')=>{const c=cfg[k];return `<div class=i style="background-image:url(${b(c.src)});background-size:${c.size||'cover'};background-position:${c.pos||'center'};filter:${c.f||'none'};${x}"></div>`};
// four slanted strips
const strip=(k,i)=>{const s=170,w=(1920+s)/4,l=i*w,r=l+w;return `<div style="position:absolute;inset:0;clip-path:polygon(${l+(i?7:0)}px 0,${r-7}px 0,${r-7-s}px 1080px,${l+(i?7:0)-s}px 1080px)"><div style="position:absolute;top:0;height:1080px;left:${l-s}px;width:${w+s}px">${img(k)}</div></div>`};
const pages={
 '1-four-elements':`<div style="position:absolute;inset:0;background:#fff"></div>${['F4','L4','C4','T4'].map(strip).join('')}<div style="position:absolute;left:0;right:0;top:56px;display:flex;flex-direction:column;align-items:center;gap:22px"><div class=t style="position:static;font-size:210px">Fourstorm</div>${bar(1120)}</div>`,
};
const cap=(k,t)=>`${img(k)}<div style="position:absolute;left:70px;top:64px"><div class=t style="position:static;font-size:112px">${t}</div><div style="height:22px"></div>${bar(520)}</div>`;
Object.assign(pages,{'2-fire':cap('F','Become the fire'),'3-water':cap('L','Call the deep'),'4-earth':cap('C','Raise a giant'),'5-air':cap('T','Ride the storm')});
if(cfg.D)pages['6-battle']=cap('D','Duel. Team up.<br>Brawl.');
(async()=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:1920,height:1080}});
for(const[n,h]of Object.entries(pages)){await p.setContent(`<style>${css}</style>${h}`);await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:`${out}/${n}.jpg`,type:'jpeg',quality:93})}
await br.close()})();
