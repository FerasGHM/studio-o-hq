// End-to-end checks in headless Chromium: node tests/e2e.cjs  (needs: node tools/build.mjs)
const { chromium } = require('playwright'); const path = require('path');
let fails = 0; const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails++; };
(async () => {
  const b = await chromium.launch();
  for (const [w, h, touch] of [[1280, 720, false], [390, 844, true]]) {
    const p = await b.newPage({ viewport: { width: w, height: h }, hasTouch: touch });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/ERR_FAILED/.test(m.text())) errs.push(m.text()); });
    const t0 = Date.now(); await p.goto('file://' + path.resolve('dist/index.html') + '?e2e');
    await p.waitForSelector('#play', { timeout: 5000 }); ok(Date.now() - t0 < 5000, `${w}x${h} title interactive in ${Date.now() - t0} ms`);
    if (touch) await p.tap('#play'); else await p.click('#play');
    await p.waitForTimeout(300); ok(await p.evaluate(() => window.__echo.state) === 'ready', 'one click from title to the cave');
    if (touch) await p.touchscreen.tap(w / 2, h / 2); else await p.keyboard.press('Space');
    await p.waitForTimeout(400); ok(await p.evaluate(() => window.__echo.state === 'play' && window.__echo.S.t > 0), 'first input starts the flight');
    // autopilot through 1-1 (follows the true centre line; this checks the win flow, not the difficulty)
    await p.evaluate(() => { const E = window.__echo; let lp = 0; window.__auto = setInterval(() => { const S = E.S; if (!S || S.done) return; const c = S.cave, u = S.bat.u + 70; E.setTarget((c.T(u) + c.B(u)) / 2); if (S.t - lp > 1.4) { lp = S.t; E.doPing(); } }, 20); });
    let st = ''; for (let i = 0; i < 90 && st !== 'won' && st !== 'dead'; i++) { await p.waitForTimeout(400); st = await p.evaluate(() => window.__echo.state); }
    ok(st === 'won', '1-1 can be finished (state ' + st + ')');
    await p.waitForTimeout(1800);
    ok(await p.$('#next') !== null, 'result card shows Next');
    const sv = await p.evaluate(() => window.__echo.save().lv['1-1']); ok(sv && sv.best === 100 && sv.s[0] === 1, 'clear saved with the exit star');
    await p.evaluate(() => clearInterval(window.__auto));
    // death and retry speed
    await p.evaluate(() => { const E = window.__echo; E.playLevel(E.LEVELS[1]); E.doPing(); });
    await p.keyboard.down('ArrowUp'); st = '';
    for (let i = 0; i < 40 && st !== 'dead'; i++) { await p.waitForTimeout(150); st = await p.evaluate(() => window.__echo.state); }
    await p.keyboard.up('ArrowUp'); ok(st === 'dead', 'flying into the ceiling kills');
    await p.waitForTimeout(600); ok(await p.$('.pct') !== null, 'death shows % reached');
    const r0 = Date.now(); await p.keyboard.press('Space');
    await p.waitForFunction(() => window.__echo.state === 'play', null, { timeout: 2000 }); ok(Date.now() - r0 < 500, `retry flies again in ${Date.now() - r0} ms with one input`);
    await p.waitForTimeout(200); await p.keyboard.press('Escape'); await p.waitForTimeout(200);
    ok(await p.evaluate(() => window.__echo.state) === 'play', 'Escape does not pause (restricted key)');
    await p.keyboard.press('KeyP'); await p.waitForTimeout(200);
    ok(await p.evaluate(() => window.__echo.state) === 'paused', 'P pauses');
    const tP = await p.evaluate(() => window.__echo.S.t); await p.waitForTimeout(500); ok(await p.evaluate(() => window.__echo.S.t) === tP, 'sim frozen while paused');
    await p.click('#res'); await p.waitForTimeout(300); ok(await p.evaluate(() => window.__echo.state) === 'play', 'Resume works');
    ok(await p.$('#pause') !== null, 'on-screen pause button for touch');
    ok(errs.length === 0, 'no page or console errors ' + errs.join(' | '));
    await p.close();
  }
  await b.close(); console.log(fails ? `${fails} FAILED` : 'ALL PASS'); process.exit(fails ? 1 : 0);
})();
