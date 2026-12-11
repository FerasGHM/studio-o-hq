// Clean gameplay frames for store covers: the bot aims at the hottest fire, HUD and toasts hidden.
// node tools/cover-frames.cjs [outdir]   -> <name>-<t>.png
const { chromium } = require('playwright'); const path = require('path');
const out = process.argv[2] || '/tmp/cov';
const shots = [ // name, level index, css viewport, device scale, seconds to grab
  ['wide-1-1', 0, [1280, 720], 3, [4.5]],
  ['wide-3floors', 14, [1280, 720], 3, [6]],
  ['wide-tower', 35, [1280, 720], 3, [6]],
  ['tall-1-1', 0, [600, 900], 3, [4.5]],
  ['tall-tower', 35, [600, 900], 3, [6]],
  ['tall-3floors', 14, [600, 900], 3, [6]],
];
(async () => {
  const b = await chromium.launch();
  for (const [name, li, [w, h], dsf, ts] of shots) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: dsf });
    await p.goto('file://' + path.resolve(__dirname, '../dist/preview/index.html'));
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
    await p.evaluate(li => window.__game.startLevel(li), li);
    await p.evaluate(() => { window.__cover = 1; });
    await p.addStyleTag({ content: '#ui,.toast{display:none!important}canvas{cursor:none}' });
    const t0 = Date.now(); let i = 0;
    while (i < ts.length) {
      await p.evaluate(() => {
        const g = window.__game, S = g.S; if (!S || S.truck.to != null) return;
        let best = null, bs = -1e9; const N0 = S.nozzle();
        for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) { const x = S.x0 + (k % S.NX + 0.5) * 0.5, y = ((k / S.NX | 0) + 0.5) * 0.5; const dx = Math.abs(x - N0.x), sc = S.burn[k] - Math.abs(y - N0.y) * 0.15 - Math.abs(dx - 5) * 0.12; /* a long arc reads best on a cover */ if (sc > bs) { bs = sc; best = [x, y]; } }
        if (best) g.setAim(best[0], best[1] + 0.5, S.tank > 5);
      });
      await p.waitForTimeout(50);
      if (Date.now() - t0 >= ts[i] * 1000) await p.screenshot({ path: `${out}/${name}-${ts[i++]}.png` });
    }
    await p.close();
  }
  await b.close();
})();
