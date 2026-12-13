// Auditor probe (gate 3): drawn cat size on the most zoomed-out call-outs. Screenshot at arrival + 1 s, then crop
// 80x80 CSS px around each cat (projected with __game.cam) for visual measurement, and report the scale-based size
// (1.014 x scale x boost, the drawing's body+tail width) next to the gate-2 probe metric (0.8 x scale, unboosted).
// node probe-catpx.cjs <gameDir> <shotDir>
const { chromium } = require('playwright');
const [dir, out] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch();
  for (const [w, h] of [[390, 844], [844, 390]]) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 2, hasTouch: true, isMobile: true });
    const p = await ctx.newPage(); await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + dir + '/dist/index.html?e2e'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    for (const L of [36, 38, 39, 3]) {
      await p.evaluate(L => window.__game.startLevel(L), L); await p.waitForFunction(() => window.__game.S.t > 3.4);
      const r = await p.evaluate(() => { const g = window.__game, c = g.cam, S = g.S; const sx = x => (x - c.x) * c.scale + c.ox, sy = y => c.oy - y * c.scale;
        return { s: c.scale, ox: c.ox, oy: c.oy, cx: c.x, cats: S.cats.filter(k => k.st !== 'saved' && k.st !== 'lost').map(k => [k.x, k.y]) }; });
      const big = Math.min(1.7, Math.max(1, 26 / (0.78 * 1.3 * r.s)));
      await p.screenshot({ path: `${out}/cats-${w}x${h}-L${L + 1}.png` });
      console.log(`${w}x${h} ${Math.floor(L / 10) + 1}-${L % 10 + 1}: scale ${r.s.toFixed(1)} css px/m, boost ${big.toFixed(2)}, cat ~${(1.014 * r.s * big).toFixed(0)} px drawn (gate-2 probe metric unboosted ${(0.8 * r.s).toFixed(0)} px)`);
    }
    await ctx.close();
  }
  await b.close();
})();
