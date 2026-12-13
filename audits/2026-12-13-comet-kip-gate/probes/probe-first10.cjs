// Auditor probe: first 10 seconds. Serves dist over HTTP, then measures
//  (a) time from navigation start until a tap is first accepted (comet launches), tapping every 50 ms from the first moment possible;
//  (b) death -> new attempt accepting a tap (tap spam after death), on 1-2;
//  (c) the same under slow 4G (1.6 Mbps, 150 ms RTT) + 4x CPU throttle.
// Usage: node probe-first10.cjs <distDir> <port>
const { chromium } = require('playwright');
const { spawn } = require('child_process');
const dist = process.argv[2], port = +(process.argv[3] || 8811);
(async () => {
  const srv = spawn('python3', ['-m', 'http.server', String(port), '--bind', '127.0.0.1'], { cwd: dist, stdio: 'ignore' });
  await new Promise(r => setTimeout(r, 800));
  const b = await chromium.launch();
  const out = [];
  for (const throttle of [false, true]) for (const [w, h, touch] of [[1280, 720, false], [390, 844, true], [844, 390, true]]) for (let rep = 0; rep < 3; rep++) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, hasTouch: touch, isMobile: touch });
    const p = await ctx.newPage();
    const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/ERR_|net::|Failed to load resource/.test(m.text())) errs.push(m.text()); });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    const cdp = await ctx.newCDPSession(p);
    if (throttle) {
      await cdp.send('Network.enable');
      await cdp.send('Network.emulateNetworkConditions', { offline: false, latency: 150, downloadThroughput: 1.6e6 / 8, uploadThroughput: 750e3 / 8 });
      await cdp.send('Emulation.setCPUThrottlingRate', { rate: 4 });
    }
    await p.goto(`http://127.0.0.1:${port}/index.html`, { waitUntil: 'commit' });
    // tap every 50 ms until a launch happens
    let firstLaunch = null, interactive = null, tries = 0;
    const t0 = Date.now();
    while (Date.now() - t0 < 20000) {
      const s = await p.evaluate(() => ({ ready: !!(window.__game && window.__game.st), fly: !!(window.__game && window.__game.st && window.__game.st.mode === 'fly'), nav: performance.now(), dcl: performance.timing.domInteractive - performance.timing.navigationStart })).catch(() => null);
      if (s && s.fly) { firstLaunch = s.nav; interactive = s.dcl; break; }
      if (touch) await p.touchscreen.tap(w / 2, h / 2).catch(() => {}); else await p.mouse.click(w / 2, h / 2).catch(() => {});
      tries++;
      await p.waitForTimeout(50);
    }
    // restart: go to 1-2, launch at once (a bad shot), measure death -> next accepted tap
    await p.evaluate(() => { localStorage.setItem('ogames.comet.v1', JSON.stringify({ v: 1, levels: { 0: { done: true, stars: [true, true, true], best: 100, tries: 1 } }, skin: 'spark', endlessBest: 0, sfx: true, music: true, seenTut: true, lastLevel: 1 })); });
    const restarts = [];
    await p.goto(`http://127.0.0.1:${port}/index.html?level=2`);
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game' && window.__game.lv.name === 'Two Step');
    for (let k = 0; k < 3; k++) {
      // wait for a launch angle that misses everything: tangent pointing away from the goal
      await p.waitForFunction(() => { const { st, lv } = window.__game; if (st.mode !== 'orbit' || st.dead) return false; const g = lv.planets[st.goal]; const vx = -Math.sin(st.a) * st.dir, vy = Math.cos(st.a) * st.dir; return ((g.x - st.x) * vx + (g.y - st.y) * vy) < -200; }, null, { polling: 16, timeout: 10000 });
      await p.evaluate(() => { window.__dt = null; const g = window.__game; const loop = () => { if (g.st.dead && window.__dt == null) window.__dt = performance.now(); if (window.__dt == null) requestAnimationFrame(loop); }; requestAnimationFrame(loop); });
      if (touch) await p.touchscreen.tap(w / 2, h / 2); else await p.mouse.click(w / 2, h / 2);
      await p.waitForFunction(() => window.__dt != null, null, { timeout: 10000, polling: 'raf' });
      // spam taps after death; first accepted launch time
      let acc = null; const s0 = Date.now();
      while (Date.now() - s0 < 5000) {
        if (touch) await p.touchscreen.tap(w / 2, h / 2); else await p.mouse.click(w / 2, h / 2);
        const r = await p.evaluate(() => { const st = window.__game.st; return !st.dead && st.mode === 'fly' ? performance.now() - window.__dt : null; });
        if (r != null) { acc = Math.round(r); break; }
        await p.waitForTimeout(20);
      }
      restarts.push(acc);
      await p.waitForFunction(() => window.__game.st.dead || window.__game.st.mode === 'orbit', null, { timeout: 10000 });
      await p.waitForFunction(() => !window.__game.st.dead && window.__game.st.mode === 'orbit', null, { timeout: 10000 });
    }
    out.push({ throttle, viewport: `${w}x${h}`, touch, rep, domInteractiveMs: interactive, firstAcceptedTapMs: firstLaunch && Math.round(firstLaunch), tapsSent: tries, deathToNextAcceptedTapMs: restarts, errors: errs });
    console.log(JSON.stringify(out[out.length - 1]));
    await ctx.close();
  }
  await b.close(); srv.kill();
})();
