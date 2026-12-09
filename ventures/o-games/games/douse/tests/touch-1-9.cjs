// Touch-only run of 1-9 "Next Door" on a 390x844 phone held upright (gate pass line: completable with touch only).
// Input is real touch events at screen coordinates (CDP Input.dispatchTouchEvent) plus taps on the on-screen drive
// button and on waiting cats. It reads game state only to decide where a player would look; it never calls setAim.
// node tests/touch-1-9.cjs [level#=9] [w=390] [h=844]
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const [lvN = '9', w = '390', h = '844'] = process.argv.slice(2);
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: +w, height: +h }, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
  const p = await ctx.newPage();
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + path.resolve(__dirname, '../dist/index.html') + '?e2e');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
  await p.evaluate(n => window.__game.startLevel(n - 1), +lvN);
  const cdp = await ctx.newCDPSession(p);
  const touch = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y, id: 1 }] });
  let down = false, drives = 0, taps = 0, t0 = Date.now(), res = null;
  const up = async () => { if (down) { await touch('touchEnd'); down = false; } };
  while (Date.now() - t0 < 150000) {
    const st = await p.evaluate(() => {
      const g = window.__game, S = g.S, c = g.cam;
      if (!S || g.scene !== 'game') return { scene: g.scene };
      const sx = x => c.ox + x * c.scale, sy = y => c.oy - y * c.scale;
      const wait = S.cats.find(k => k.st === 'wait');
      let best = null, bs = -1e9; const N0 = S.nozzle();
      for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) {
        const x = S.x0 + (k % S.NX + 0.5) * 0.5, y = ((k / S.NX | 0) + 0.5) * 0.5, X = sx(x), Y = sy(y);
        if (X < 8 || X > c.W - 8 || Y < 70 || Y > c.H - 200) continue;
        const sc = S.burn[k] - Math.abs(y - N0.y) * 0.15 - Math.abs(x - N0.x) * 0.04; if (sc > bs) { bs = sc; best = [x, y]; }
      }
      // like a player watching the arc preview: nudge the finger until the drawn arc lands on the flame
      if (best) {
        let pick = best, pd = 1e9;
        for (let dy = -1.5; dy <= 2.5; dy += 0.25) { const pv = S.preview(best[0], best[1] + dy, S.ctl.nozzle); if (pv.hit == null) continue; const d = Math.hypot(pv.x - best[0], pv.y - best[1]); if (d < pd) { pd = d; pick = [best[0], best[1] + dy]; } }
        best = [sx(pick[0]), sy(pick[1])];
      }
      const drv = document.querySelector('.drv.fire'); const r = drv && drv.getBoundingClientRect();
      return { scene: 'game', done: S.done, lost: S.lost, saved: S.saved(), driving: S.driving || S.truck.to != null,
        cat: wait ? (sx(wait.x) > 10 && sx(wait.x) < c.W - 10 ? [sx(wait.x), sy(wait.y + 0.45)] : (() => { const r = document.querySelector(`.cats .cat[data-i="${S.cats.indexOf(wait)}"]`).getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; })()) : null, fire: best, burning: S.burning, drv: r ? [r.x + r.width / 2, r.y + r.height / 2] : null };
    });
    if (st.done || st.scene !== 'game') { res = st; break; }
    if (st.driving) { await up(); await p.waitForTimeout(250); continue; }
    if (st.cat) { if (taps === 6 && process.env.DBG) console.log(await p.evaluate(() => { const S = window.__game.S, c = S.cats.find(k => k.st === 'wait'), lv = window.__game.lv; return JSON.stringify({ cat: [c.b, c.f, c.x, c.y], B: [S.basket.x, S.basket.y, S.basket.minY, S.basket.maxY], spot: S.truck.spot, to: S.truck.to, goto: S.ctl.goto, drive: S.ctl.drive, ky: S.ctl.ky, wins: S.windows.filter(w => w.b === c.b).map(w => [w.f, w.side, w.x, w.y]), spots: lv.spots }); })); await up(); await p.touchscreen.tap(st.cat[0], st.cat[1]); taps++; await p.waitForTimeout(600); continue; }
    if (!st.fire && st.drv) { await up(); await p.touchscreen.tap(st.drv[0], st.drv[1]); drives++; await p.waitForTimeout(400); continue; }
    if (st.fire) { const [x, y] = [st.fire[0], st.fire[1] + 36 - 10]; if (!down) { await touch('touchStart', x, y); down = true; } else await touch('touchMove', x, y); }
    else await up();
    await p.waitForTimeout(250);
  }
  await up();
  const fin = await p.evaluate(() => { const g = window.__game, S = g.S; return { scene: g.scene, done: S && S.done, lost: S && S.lost, saved: S && Math.round(S.saved() * 100), cats: S && S.cats.map(c => c.st).join(',') }; });
  console.log(JSON.stringify({ level: +lvN, viewport: `${w}x${h}`, secs: ((Date.now() - t0) / 1000).toFixed(0), drives, catTaps: taps, ...fin, errors: errs }));
  await b.close();
  process.exit(fin.done && !fin.lost ? 0 : 1);
})();
