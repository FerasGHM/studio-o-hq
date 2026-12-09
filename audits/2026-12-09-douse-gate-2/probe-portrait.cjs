// Auditor probe (gate 2, defect 3): for all 40 call-outs at 390x844 and 844x390 (DPR 2, touch), at the moment the
// truck parks: how much of the truck is on screen, is the cab on screen, is the basket on screen, is every burning
// building fully on screen, building-height share of the screen, and the drive-button state (enabled / pulsing "fire").
// node probe-portrait.cjs <gameDir>
const { chromium } = require('playwright');
const dir = process.argv[2];
(async () => {
  const b = await chromium.launch();
  for (const [w, h] of [[390, 844], [844, 390]]) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: 2, hasTouch: true, isMobile: true });
    const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + dir + '/dist/index.html?e2e');
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
    let fails = { truckPart: 0, cab: 0, basket: 0, burnBld: 0, h55: 0 };
    for (let n = 1; n <= 40; n++) {
      await p.evaluate(i => window.__game.startLevel(i), n - 1);
      await p.waitForFunction(() => window.__game.S && window.__game.S.truck.to == null && window.__game.S.truck.spot != null, null, { timeout: 10000 });
      await p.waitForTimeout(700);
      const r = await p.evaluate(() => {
        const g = window.__game, c = g.cam, S = g.S, lv = g.lv, W = innerWidth, H = innerHeight;
        const sx = x => c.ox + x * c.scale, sy = y => c.oy - y * c.scale, d = S.truck.dir;
        const tL = Math.min(S.truck.x - 3.6 * d, S.truck.x + 3.8 * d), tR = Math.max(S.truck.x - 3.6 * d, S.truck.x + 3.8 * d);
        const vis = (a, z) => Math.max(0, Math.min(W, sx(z)) - Math.max(0, sx(a))) / (sx(z) - sx(a));
        const cabA = Math.min(S.truck.x + 2 * d, S.truck.x + 3.8 * d), cabB = Math.max(S.truck.x + 2 * d, S.truck.x + 3.8 * d);
        const bx = S.basket.x, by = S.basket.y;
        const burnB = new Set(); for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) { const x = S.x0 + (k % S.NX + 0.5) * 0.5; lv.buildings.forEach((B, i) => { if (x >= B.x && x <= B.x + B.w) burnB.add(i); }); }
        const bl = [...burnB].map(i => { const B = lv.buildings[i]; return { i, full: sx(B.x) >= -1 && sx(B.x + B.w) <= W + 1 }; });
        const faced = lv.buildings.reduce((a, B, i) => Math.abs(B.x - S.basket.x) < Math.abs(lv.buildings[a].x - S.basket.x) ? i : a, 0);
        const FB = lv.buildings[faced], bh = (FB.floors.length * 3 + (FB.roof === 'gable' ? FB.w / 2.6 : 0.5)) * c.scale;
        const drv = [...document.querySelectorAll('.drv')].map(e => (e.disabled ? 'x' : e.classList.contains('fire') ? 'F' : 'o')).join('');
        return { truckVis: vis(tL, tR), cab: vis(cabA, cabB), basket: sx(bx) > 0 && sx(bx) < W && sy(by) > 0 && sy(by) < H, bl, hPct: bh / H, drv, catPx: c.scale * 0.8, scale: c.scale };
      });
      const allBurnOn = r.bl.every(x => x.full);
      if (r.truckVis < 0.5) fails.truckPart++; if (r.cab < 0.99) fails.cab++; if (!r.basket) fails.basket++; if (!allBurnOn) fails.burnBld++; if (r.hPct < 0.55) fails.h55++;
      console.log(`${w}x${h} ${Math.floor((n - 1) / 10) + 1}-${(n - 1) % 10 + 1}`.padEnd(16) + `truck ${(r.truckVis * 100).toFixed(0)}% cab ${(r.cab * 100).toFixed(0)}% basket ${r.basket ? 'on' : 'OFF'} burning bldgs ${r.bl.map(x => 'b' + x.i + (x.full ? ':on' : ':OFF')).join(',') || '-'} bldgH ${(r.hPct * 100).toFixed(0)}% drive[${r.drv}] cat ${r.catPx.toFixed(0)}px`);
    }
    console.log(`${w}x${h} SUMMARY truck<50% visible ${fails.truckPart}/40, cab not fully on ${fails.cab}/40, basket off ${fails.basket}/40, a burning building not fully on ${fails.burnBld}/40, faced-building height <55% ${fails.h55}/40; errors ${errs.length}`);
    await ctx.close();
  }
  await b.close();
})();
