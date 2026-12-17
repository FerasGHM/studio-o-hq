// Auditor probe (gate 3): play cave 1-1 exactly as its hint says, through real input events only.
// Desktop "Click to ping · Move to steer": page.mouse.move steers, page.mouse click pings.
// Phone "Tap to ping · Drag to steer": one finger drags (CDP touch events), a short tap pings.
// Touch steering is relative (drag delta x 1.35 / scale), so the finger is moved by the measured gain and re-grabbed at the
// centre when it nears the edge (a re-grab is held > 230 ms, so it does not ping).
// The steering decision uses the true geometry (a skilled player who has read the cave); only the INPUT is literal.
// Screen<->world mapping is measured from the game itself (move, settle, read bat.v). node probe-hint-literal.cjs <gameDir>
const { chromium } = require('playwright'); const path = require('path');
const dir = process.argv[2];
(async () => {
  const b = await chromium.launch();
  for (const touch of [false, true]) {
    const ctx = await b.newContext(touch ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
    const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + path.resolve(dir, 'dist/index.html') + '?e2e'); await p.waitForSelector('#play');
    if (touch) await p.tap('#play'); else await p.click('#play'); await p.waitForTimeout(400);
    const hint = await p.evaluate(() => (document.querySelector('.hint') || {}).textContent);
    const cdp = touch ? await ctx.newCDPSession(p) : null; const T = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
    // across axis: y on desktop, x in portrait
    const W = touch ? 390 : 1280, H = touch ? 844 : 720;
    const pt = a => touch ? { x: a, y: H * 0.75 } : { x: W * 0.5, y: a };
    let down = false;
    const steer = async a => { const q = pt(a); if (touch) { if (!down) { await T('touchStart', [{ ...q, id: 1 }]); down = true; } else await T('touchMove', [{ ...q, id: 1 }]); } else await p.mouse.move(q.x, q.y); };
    const pingIt = async () => { if (touch) { if (down) { await T('touchEnd', []); down = false; } const q = pt(touch ? W / 2 : H / 2); await T('touchStart', [{ ...q, id: 2 }]); await p.waitForTimeout(60); await T('touchEnd', []); } else await p.mouse.click(...Object.values(pt(await p.evaluate(() => 0) || (touch ? W / 2 : H / 2)))); };
    // first input starts the flight (a click / tap)
    if (touch) { await T('touchStart', [{ x: W / 2, y: H * 0.75, id: 1 }]); await p.waitForTimeout(60); await T('touchEnd', []); } else await p.mouse.click(W / 2, H / 2);
    await p.waitForFunction(() => window.__echo.state === 'play');
    // calibrate
    const cal = []; for (const a of touch ? [180, 215] : [250, 470]) { await steer(a); await p.waitForTimeout(700); cal.push([a, await p.evaluate(() => window.__echo.S.bat.v)]); }
    const k = (cal[1][1] - cal[0][1]) / (cal[1][0] - cal[0][0]), toScr = v => cal[0][0] + (v - cal[0][1]) / k;
    let lastPing = Date.now(), pings = 0, t0 = Date.now(), fx = W / 2;
    if (touch) { await T('touchEnd', []); await T('touchStart', [{ ...pt(fx), id: 1 }]); await p.waitForTimeout(260); }
    while (Date.now() - t0 < 60000) {
      const s = await p.evaluate(() => { const E = window.__echo, S = E.S, c = S.cave; if (E.state !== 'play') return { st: E.state }; let best = S.bat.v, bs = -1e9;
        for (let v = 20; v <= 520; v += 6) { let sc = 1e9; for (let du = 20; du <= 200; du += 20) { const u = S.bat.u + du; let d = Math.min(v - c.T(u), c.B(u) - v); sc = Math.min(sc, d); } if (sc > bs) { bs = sc; best = v; } }
        return { st: E.state, v: best }; });
      if (s.st !== 'play') break;
      if (!touch) await steer(Math.max(5, Math.min(H - 5, toScr(s.v))));
      else { const bv = await p.evaluate(() => window.__echo.S.bat.v); let nx = fx + Math.max(-25, Math.min(25, (s.v - bv) / k));
        if (nx < 15 || nx > W - 15) { await T('touchEnd', []); fx = W / 2; await T('touchStart', [{ ...pt(fx), id: 1 }]); await p.waitForTimeout(260); nx = fx; }
        fx = nx; await T('touchMove', [{ ...pt(fx), id: 1 }]); }
      if (Date.now() - lastPing > 1300) { lastPing = Date.now(); pings++; if (touch) { await T('touchStart', [{ ...pt(fx), id: 1 }, { x: W / 2, y: H * 0.3, id: 2 }]); await p.waitForTimeout(40); await T('touchEnd', [{ ...pt(fx), id: 1 }]); /* second finger taps while the first keeps steering (the hint's tap) */ } else { const q = pt(toScr(s.v)); await p.mouse.down(); await p.mouse.up(); } }
      await p.waitForTimeout(30);
    }
    const r = await p.evaluate(() => ({ st: window.__echo.state, attempts: window.__echo.save().plays, pct: Math.round(window.__echo.S.bat.u / window.__echo.S.cave.len * 100), pingsUsed: window.__echo.S.pingsUsed }));
    console.log(JSON.stringify({ device: touch ? '390x844 touch' : '1280x720 mouse', hint, calibration: cal, result: r, errors: errs }));
    await ctx.close();
  }
  await b.close();
})();
