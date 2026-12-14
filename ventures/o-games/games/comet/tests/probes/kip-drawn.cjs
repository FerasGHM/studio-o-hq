// Builder probe: Kip's DRAWN radius in CSS px (camera zoom x the renderer's minimum-size scale), sampled on every level
// for 2 s from the start. Usage: node tests/probes/kip-drawn.cjs <dist/index.html>
const { chromium } = require('playwright');
(async () => { const b = await chromium.launch(); const file = process.argv[2];
  for (const [w, h] of [[390, 844], [360, 640], [844, 390], [800, 450]]) {
    const p = await b.newPage({ viewport: { width: w, height: h } }); await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + file + '?dev'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    const n = await p.evaluate(() => window.__game.save && 85); let min = 99, minAt = 0, below = 0;
    for (let i = 0; i < 85; i++) {
      await p.evaluate(i => window.__game.startLevel(i), i);
      let lv = 99; for (let k = 0; k < 4; k++) { await p.waitForTimeout(250); lv = Math.min(lv, await p.evaluate(() => window.__game.kipPx)); }
      if (lv < min) { min = lv; minAt = i + 1; } if (lv < 7.99) below++;
    }
    console.log(JSON.stringify({ viewport: `${w}x${h}`, minKipPx: +min.toFixed(2), at: minAt, levelsBelow8: below }));
    await p.close(); }
  await b.close(); })();
