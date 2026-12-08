// Gate 8: every contract at rest (1.6 s after start), 1280x720@1, for a given build. Usage: node all8.cjs <index.html> <outdir> [dpr] [w] [h]
const { chromium } = require('playwright');
const [G, O, dpr='1', w='1280', h='720'] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch(); const errs=[];
  const p = await b.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: +dpr });
  p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type()==='error'||m.type()==='warning') errs.push(m.type()+': '+m.text()); });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + G); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  for (let n = 1; n <= 40; n++) { await p.evaluate(n => window.__game.startLevel(n - 1), n); await p.waitForTimeout(1600); await p.screenshot({ path: `${O}/l${String(n).padStart(2,'0')}.png` }); }
  console.log('console errors/warnings:', JSON.stringify(errs));
  await b.close();
})();
