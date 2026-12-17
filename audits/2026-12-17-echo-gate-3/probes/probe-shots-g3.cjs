// Gate-3 variant of probe-shots.cjs: the only change is P instead of Escape to open the pause card (Escape is unbound by design in 72a5f53).
// Auditor screenshots. node probe-shots.cjs <gameDir> <outDir> <w>x<h> <dpr> <tag>
// Freezes the frame loop (rAF hold) at chosen sim times so each shot shows an exact moment.
const { chromium } = require('playwright'); const path = require('path');
const [dir, out, size, dprS, tag] = process.argv.slice(2); const [w, h] = size.split('x').map(Number); const dpr = +dprS;
(async () => {
  const b = await chromium.launch();
  const touch = h > w;
  const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr, hasTouch: touch, isMobile: touch });
  await ctx.addInitScript(() => { const o = window.requestAnimationFrame.bind(window); window.__hold = false; window.__rafo = o; window.requestAnimationFrame = cb => { if (window.__hold) { window.__pending = cb; return 0; } return o(cb); }; });
  const p = await ctx.newPage();
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/ERR_FAILED|sdk\.crazygames/.test(m.text())) errs.push(m.text()); });
  await p.goto('file://' + path.resolve(dir, 'dist/index.html') + '?e2e'); await p.waitForTimeout(1200);
  const shot = async n => { await p.screenshot({ path: `${out}/${tag}-${n}.png` }); };
  const hold = () => p.evaluate(() => { window.__hold = true; });
  const go = () => p.evaluate(() => { window.__hold = false; const cb = window.__pending; window.__pending = null; if (cb) window.__rafo(cb); });
  const waitT = async (t, max = 20000) => { await p.waitForFunction(t => { const S = window.__echo.S; return S && (S.t >= t || S.done); }, t, { timeout: max }); await hold(); await p.waitForTimeout(80); };
  // omni autopilot (auditor's own): picks the clearest v a little ahead using the real geometry
  const autopilot = (pingEvery = 1.2) => p.evaluate((pe) => {
    const E = window.__echo; clearInterval(window.__auto); let lp = 0;
    const dp = (s, x, y) => { const q = s.pts; let ins = false, d = 1e9; for (let i = 0, j = q.length - 1; i < q.length; j = i++) { const [xi, yi] = q[i], [xj, yj] = q[j]; if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) ins = !ins; const dx = xj - xi, dy = yj - yi, l2 = dx * dx + dy * dy || 1; const t = Math.max(0, Math.min(1, ((x - xi) * dx + (y - yi) * dy) / l2)); const ex = xi + dx * t - x, ey = yi + dy * t - y; d = Math.min(d, ex * ex + ey * ey); } return ins ? 0 : Math.sqrt(d); };
    window.__auto = setInterval(() => { const S = E.S; if (!S || S.done || E.state !== 'play') return; const c = S.cave; let best = S.bat.v, bs = -1;
      for (let v = 20; v <= 520; v += 6) { let sc = 1e9; for (let du = 20; du <= 160; du += 20) { const u = S.bat.u + du; let d = Math.min(v - c.T(u), c.B(u) - v); for (const s of c.solids) if (u > s.x0 - 40 && u < s.x1 + 40) d = Math.min(d, dp(s, u, v)); for (const k of c.rocks) if (k.state !== 'gone' && Math.abs(k.u - u) < k.w / 2 + 14) d = Math.min(d, v - (c.T(k.u) + k.y + k.h)); for (const sp of c.spiders) if (Math.abs(sp.u - u) < 20) d = Math.min(d, v - sp.v - 16); sc = Math.min(sc, d - Math.abs(v - S.bat.v) * 0.02 * du / 20); } if (sc > bs) { bs = sc; best = v; } }
      E.setTarget(best); if (S.t - lp > pe) { lp = S.t; E.doPing(); } }, 16); }, pingEvery);
  const place = (id, kind, before) => p.evaluate(([id, kind, before]) => { const E = window.__echo; E.playLevel(E.LEVELS.find(l => l.id === id)); const S = E.S, c = S.cave;
    let u = before; if (kind === 'plug') u = c.solids.find(s => s.kind === 'plug').x0 - before; else if (kind === 'rock') u = c.rocks[0].u - before; else if (kind === 'crystal') u = c.solids.find(s => s.kind === 'crystal').x0 - before; else if (kind === 'spider') u = c.spiders[0].u - before;
    S.bat.u = u; S.bat.v = (c.T(u) + c.B(u)) / 2; E.setTarget(S.bat.v); return Math.round(u); }, [id, kind, before]);
  const st = () => p.evaluate(() => { const E = window.__echo; return { state: E.state, t: E.S && +E.S.t.toFixed(2), u: E.S && Math.round(E.S.bat.u) }; });
  const log = [];

  await shot('01-title');
  // 1-1 from the title, as a new player: one click, then the hint, then the first input
  await p.click('#play'); await p.waitForTimeout(500); await shot('02-ready');
  if (touch) await p.touchscreen.tap(w / 2, h / 2); else await p.mouse.click(w / 2, h / 2);
  await autopilot(1.6);
  for (const t of [0.25, 0.7, 1.6, 2.8, 4.5, 8]) { await waitT(t); await shot('03-first10-t' + t); log.push(['1-1', t, await st()]); await go(); }
  // forks: plug lit by a ping from 650 before it
  await p.evaluate(() => clearInterval(window.__auto));
  for (const [id, kind, bef, times] of [['1-7', 'plug', 640, [0.8, 1.8]], ['2-2', 'rock', 520, [0.45, 0.9, 1.5]], ['3-1', 'crystal', 380, [0.45, 1.0]], ['4-1', 'spider', 420, [0.55, 2.6]]]) {
    log.push([id, kind, await place(id, kind, bef)]);
    await p.evaluate(() => window.__echo.doPing());
    for (const t of times) { await waitT(t); await shot(`04-${id}-${kind}-t${t}`); await go(); }
  }
  // death and reveal on 1-3: fly into the first tooth
  await p.evaluate(() => { const E = window.__echo; E.playLevel(E.LEVELS[2]); const S = E.S, c = S.cave, s = c.solids.find(s => s.kind === 'tooth'); S.bat.u = s.x0 - 380; S.bat.v = s.cy; E.setTarget(s.cy); E.doPing(); window.__dt = setInterval(() => { if (E.S && !E.S.done) E.setTarget(s.cy); }, 10); });
  await p.waitForFunction(() => window.__echo.state === 'dead', null, { timeout: 8000 });
  await p.waitForTimeout(140); await hold(); await p.waitForTimeout(60); await shot('05-death-reveal-0.14s'); await go();
  await p.waitForTimeout(700); await shot('06-death-card');
  await p.evaluate(() => clearInterval(window.__dt));
  // win card on 1-1
  await p.evaluate(() => { const E = window.__echo; E.playLevel(E.LEVELS[0]); E.doPing(); }); await autopilot(1.4);
  await p.waitForFunction(() => ['won', 'dead'].includes(window.__echo.state), null, { timeout: 60000 });
  log.push(['1-1 run', await st()]);
  await p.waitForTimeout(2600); await shot('07-result');
  await p.evaluate(() => clearInterval(window.__auto));
  // map, bats, pause
  await p.evaluate(() => { document.querySelector('#map') && document.querySelector('#map').click(); }); await p.waitForTimeout(600); await shot('08-map');
  await p.evaluate(() => document.querySelector('#back').click()); await p.waitForTimeout(300); await shot('09-title-returning');
  await p.evaluate(() => document.querySelector('#bats').click()); await p.waitForTimeout(400); await shot('10-bats');
  await p.evaluate(() => { const E = window.__echo; E.playLevel(E.LEVELS[30]); E.doPing(); }); await p.waitForTimeout(900); await p.keyboard.press('KeyP'); await p.waitForTimeout(400); await shot('11-pause'); // g3: P, since Escape is no longer bound
  // mid-play on later worlds
  await p.evaluate(() => document.querySelector('#res').click());
  for (const id of ['2-8', '3-8', '4-9']) { await p.evaluate(id => { const E = window.__echo; E.playLevel(E.LEVELS.find(l => l.id === id)); E.doPing(); }, id); await autopilot(0.9); await waitT(5); await shot('12-mid-' + id); await go(); }
  console.log(JSON.stringify(log)); console.log(errs.length ? 'ERRORS ' + errs.join(' | ') : 'no page or console errors');
  await b.close();
})();
