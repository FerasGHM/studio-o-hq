// Screenshots: node tools/shot.cjs <level> <w>x<h> <outPrefix> [times...]
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const [lvl = '1-1', size = '1280x720', out = '/tmp/echo', ...times] = process.argv.slice(2);
  const [w, h] = size.split('x').map(Number);
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 1, hasTouch: h > w });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
  await p.goto('file://' + path.resolve('dist/index.html') + '?e2e');
  await p.waitForTimeout(900);
  await p.screenshot({ path: `${out}-title.png` });
  await p.evaluate(l => { const E = window.__echo; E.playLevel(E.LEVELS.find(x => x.id === l)); }, lvl);
  await p.waitForTimeout(700);
  await p.screenshot({ path: `${out}-ready.png` });
  // autopilot: follow the cave centre a little ahead, ping every 1.1 s
  await p.evaluate(() => { const E = window.__echo; E.doPing(); let lastP = 0; window.__auto = setInterval(() => { const S = E.S; if (!S || S.done) return; const c = S.cave; const u = S.bat.u + 90; E.setTarget((c.T(u) + c.B(u)) / 2 + Math.sin(S.t * 2) * 10); if (S.t - lastP > 1.1) { lastP = S.t; E.doPing(); } }, 30); });
  const ts = times.length ? times.map(Number) : [1.2, 3, 6];
  let prev = 0;
  for (const t of ts) { await p.waitForTimeout((t - prev) * 1000); prev = t; await p.screenshot({ path: `${out}-t${t}.png` }); }
  const st = await p.evaluate(() => ({ state: window.__echo.state, t: window.__echo.S.t, u: window.__echo.S.bat.u, done: window.__echo.S.done }));
  console.log(JSON.stringify(st), errs.length ? 'ERRORS: ' + errs.join(' | ') : 'no errors');
  await b.close();
})();
