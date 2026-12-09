// Lights the whole cave at a given strength and screenshots several spots, to look for seams in the rock.
// node tools/seam-shot.cjs <level> <w>x<h> <outPrefix> <alpha> u1 u2 ...
const { chromium } = require('playwright'); const path = require('path');
(async () => {
  const [lvl, size, out, al, ...us] = process.argv.slice(2); const [w, h] = size.split('x').map(Number);
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 1 });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + path.resolve('dist/index.html') + '?e2e'); await p.waitForTimeout(800);
  await p.evaluate(l => { const E = window.__echo; E.playLevel(E.LEVELS.find(x => x.id === l)); E.doPing(); }, lvl);
  await p.waitForTimeout(300);
  for (const u of us.map(Number)) {
    await p.evaluate(([u, al]) => { const S = window.__echo.S; S.fade = 1e6; S.bat.u = u; S.bat.v = (S.cave.T(u) + S.cave.B(u)) / 2; S.bat.vu = 0;
      for (const a of [S.litTop, S.litBot]) a.fill(S.t - 1); for (const a of [S.strTop, S.strBot]) a.fill(al); for (const s of S.cave.solids) s.lit = S.t - 1; S.done = null; S.paused = true; window.__freeze = true; }, [u, Number(al)]);
    await p.waitForTimeout(250); await p.screenshot({ path: `${out}-u${u}.png` });
  }
  await b.close();
})();
