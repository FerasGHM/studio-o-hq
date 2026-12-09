// UI screenshots: win card, death, map, bats, pause. node tools/ui-shots.cjs <w>x<h> <prefix>
const { chromium } = require('playwright'); const path = require('path');
(async () => {
  const [size = '1280x720', out = '/tmp/ui'] = process.argv.slice(2); const [w, h] = size.split('x').map(Number);
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: w, height: h }, hasTouch: h > w });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + path.resolve('dist/index.html') + '?e2e'); await p.waitForTimeout(700);
  const auto = () => p.evaluate(() => { const E = window.__echo; let lp = 0; clearInterval(window.__auto); window.__auto = setInterval(() => { const S = E.S; if (!S || S.done) return; const c = S.cave; const u = S.bat.u + 70; let v = (c.T(u) + c.B(u)) / 2; for (const s of c.solids) if (u > s.x0 - 40 && u < s.x1 + 40) { const up = s.cy > v ? -1 : 1; v = up < 0 ? (c.T(u) + s.y0) / 2 : (s.y1 + c.B(u)) / 2; } E.setTarget(v); if (S.t - lp > 1.3) { lp = S.t; E.doPing(); } }, 20); });
  await p.evaluate(() => window.__echo.playLevel(window.__echo.LEVELS[0])); await auto(); await p.evaluate(() => window.__echo.doPing());
  for (let i = 0; i < 80; i++) { await p.waitForTimeout(500); const st = await p.evaluate(() => window.__echo.state); if (st === 'won' || st === 'dead') break; }
  await p.waitForTimeout(2600); await p.screenshot({ path: `${out}-end.png` });
  console.log('end state', await p.evaluate(() => [window.__echo.state, Math.round(window.__echo.S.bat.u), window.__echo.S.cave.len, window.__echo.S.pingsUsed]));
  await p.evaluate(() => { window.__echo.playLevel(window.__echo.LEVELS[2]); window.__echo.doPing(); window.__echo.setTarget(20); });
  await p.waitForTimeout(1500); await p.screenshot({ path: `${out}-dead.png` });
  await p.keyboard.press('Escape'); await p.waitForTimeout(300);
  await p.evaluate(() => { document.querySelector('#map') && document.querySelector('#map').click(); }); await p.waitForTimeout(500); await p.screenshot({ path: `${out}-map.png` });
  await p.evaluate(() => { document.querySelector('#back').click(); }); await p.waitForTimeout(300);
  await p.evaluate(() => { document.querySelector('#bats').click(); }); await p.waitForTimeout(400); await p.screenshot({ path: `${out}-bats.png` });
  console.log(errs.length ? 'ERRORS ' + errs.join('|') : 'no page errors'); await b.close();
})();
