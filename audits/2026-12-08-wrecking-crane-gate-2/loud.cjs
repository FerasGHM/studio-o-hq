const { chromium } = require('playwright'); const fs=require('fs');
const D='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/assets/sfx/';
(async()=>{ const b=await chromium.launch(); const p=await b.newPage(); await p.goto('about:blank');
 for (const f of fs.readdirSync(D).filter(x=>x.endsWith('.mp3'))) {
  const b64=fs.readFileSync(D+f).toString('base64');
  const r=await p.evaluate(async b64=>{const bin=Uint8Array.from(atob(b64),c=>c.charCodeAt(0)); const ac=new OfflineAudioContext(1,44100,44100); const buf=await ac.decodeAudioData(bin.buffer); const d=buf.getChannelData(0); let pk=0,s=0; for(const v of d){pk=Math.max(pk,Math.abs(v)); s+=v*v;} return {dur:buf.duration.toFixed(2), peak:(20*Math.log10(pk)).toFixed(1), rms:(10*Math.log10(s/d.length)).toFixed(1)};},b64);
  console.log(f, JSON.stringify(r)); }
 await b.close(); })();
