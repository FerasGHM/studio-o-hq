const { chromium } = require('playwright');
(async () => { const b = await chromium.launch(); const out = [];
  for (const [w, h, dpr] of [[1280,720,1],[800,450,1],[390,844,3],[320,568,2],[844,390,3]]) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: dpr }); const errs=[]; p.on('pageerror', e => errs.push(e.message));
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file:///tmp/echo-25f86e9/ventures/o-games/games/echo/dist/index.html'); await p.waitForSelector('.logo');
    const r = await p.evaluate(() => { const e = document.querySelector('.logo'); const b = e.getBoundingClientRect(); return { text: e.textContent, x: b.x, r: b.right, w: b.width, h: b.height, sw: e.scrollWidth, cw: e.clientWidth }; });
    const play = await p.evaluate(() => { const b = document.querySelector('#play').getBoundingClientRect(); return b.bottom <= innerHeight && b.top >= 0; });
    out.push({ vp: `${w}x${h}@${dpr}`, ...r, inside: r.x >= 0 && r.r <= w, playInView: play, errs }); await p.close(); }
  console.log(out.map(o => JSON.stringify(o)).join('\n')); await b.close(); })();
