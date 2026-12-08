// Auditor probe: play chosen call-outs with the builder's brain at three viewports, screenshot at fixed times,
// and record whether every parking spot, every building and every cat window is on screen.
// node probe-shots.cjs <gameDir> <outDir>
const { chromium } = require('playwright');
const fs = require('fs');
const [dir, out] = process.argv.slice(2);
const brain = fs.readFileSync(dir + '/tools/brain.cjs', 'utf8');
const LV = [1, 2, 4, 9, 13, 19, 21, 27, 30, 33, 37, 40];
const VP = [['desk', 1280, 720, 1, false], ['portrait', 390, 844, 2, true], ['land', 844, 390, 2, true]];
(async () => {
  const b = await chromium.launch();
  const report = [];
  for (const [vn, w, h, dpr, touch] of VP) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr, hasTouch: touch, isMobile: touch });
    const p = await ctx.newPage();
    const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/sdk\.crazygames|ERR_FAILED/.test(m.text())) errs.push(m.text()); });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + dir + '/dist/index.html?e2e');
    await p.addScriptTag({ content: brain });
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
    // first-visit screen exactly as a new player sees it, 3 s after boot
    await p.waitForTimeout(3000);
    await p.screenshot({ path: `${out}/${vn}-firstvisit.jpg`, quality: 70 });
    for (const n of LV) {
      await p.evaluate(i => window.__game.startLevel(i), n - 1);
      await p.waitForFunction(() => window.__game.S.truck.to == null, null, { timeout: 8000 });
      const vis = await p.evaluate(() => {
        const g = window.__game, c = g.cam, lv = g.lv, S = g.S, W = innerWidth;
        const sx = x => c.ox + x * c.scale;
        return { spots: lv.spots.map((s, i) => ({ i, x: Math.round(sx(s.x)), on: sx(s.x) > 0 && sx(s.x) < W })),
          blds: lv.buildings.map(b => ({ l: Math.round(sx(b.x)), r: Math.round(sx(b.x + b.w)), full: sx(b.x) >= 0 && sx(b.x + b.w) <= W })),
          scale: +c.scale.toFixed(1), catPx: +(c.scale * 0.8).toFixed(0) };
      });
      const mem = {}; const t0 = Date.now(); let k = 0; const at = [600, 6000, 14000];
      while (Date.now() - t0 < 14500 && (await p.evaluate(() => window.__game.scene)) === 'game') {
        await p.evaluate(m => { const g = window.__game, S = g.S; if (S.truck.to == null) { window.__think(S, g.lv, window.__m || (window.__m = {}), 0.8); g.setAim(S.ctl.ax, S.ctl.ay, S.ctl.spray); } }, mem);
        if (k < at.length && Date.now() - t0 >= at[k]) { await p.screenshot({ path: `${out}/${vn}-L${n}-${k}.jpg`, quality: 70 }); k++; }
        await p.waitForTimeout(50);
      }
      await p.evaluate(() => { window.__m = {}; });
      report.push({ vp: vn, level: n, ...vis });
    }
    report.push({ vp: vn, errors: errs });
    await ctx.close();
  }
  fs.writeFileSync(`${out}/../probe-shots.json`, JSON.stringify(report, null, 1));
  await b.close();
})();
