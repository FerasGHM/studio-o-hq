// Contact sheets of every level (for design review). node tools/sheets.cjs [from] [to]
const {chromium}=require('playwright');const {execSync}=require('child_process');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:907,height:510}});
await p.route('**/sdk.crazygames.com/**',r=>r.abort());
const from=+(process.argv[2]||1),to=+(process.argv[3]||45);
for(let L=from;L<=to;L++){await p.goto('file://'+process.cwd()+'/dist/index.html?level='+L);await p.waitForTimeout(450);await p.screenshot({path:`/tmp/sheet_${L}.png`});}
await b.close();
execSync(`python3 -c "
from PIL import Image
import sys
fr,to=${from},${to}
ids=list(range(fr,to+1))
for s in range(0,len(ids),9):
  ch=ids[s:s+9];sheet=Image.new('RGB',(3*454,3*255))
  for k,i in enumerate(ch):
    im=Image.open(f'/tmp/sheet_{i}.png').resize((454,255));sheet.paste(im,((k%3)*454,(k//3)*255))
  sheet.save(f'/tmp/contact_{ch[0]}-{ch[-1]}.png')
"`);console.log('ok')})();
