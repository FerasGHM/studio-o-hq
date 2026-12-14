// Auditor gate 6: TRACE variant of probe-literal-browser.cjs (same policy, adds a 2 s trace of sim state). Original header:
// Auditor probe (gate 5): the 1-1 first-visit hint followed literally, with real input in the built game.
// Fresh save (first visit boots into 1-1). When the hand hint appears, press and HOLD on the fire and never let go;
// every 0.5 s slide the pointer onto the fire. Policy "biggest": the most-burning cell. Policy "arc": the player watches the
// arc preview and nudges the pointer (<= 2.5 m) until the predicted landing point is on fire (S.preview, read-only).
// A waiting cat is tapped after 1 s. Reports win/loss, saved %, stars, time. node probe-literal-browser.cjs <gameDir> <shotDir> <w> <h> <touch 0|1> <policy> <runs>
const { chromium } = require('playwright');
const [dir, out, W, H, T, POL = 'arc', RUNS = '3'] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch(); const res = [];
  for (let run = 0; run < +RUNS; run++) {
    const ctx = await b.newContext({ viewport: { width: +W, height: +H }, deviceScaleFactor: +T ? 2 : 1, isMobile: !!+T, hasTouch: !!+T });
    const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/sdk\.crazygames|ERR_FAILED/.test(m.text())) errs.push(m.text()); });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + dir + '/dist/index.html?e2e'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    await p.waitForFunction(() => !!document.querySelector('.hud .hint'), null, { timeout: 15000 });
    const tgt = () => p.evaluate(POL => { const G = window.__game, S = G.S, c = G.cam; if (!S) return null;
      const w = S.cats.find(c => c.st === 'wait'); 
      let best = null, bs = 0; for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > bs) { bs = S.burn[k]; best = k; }
      if (best == null) return { none: true, t: S.t, done: S.done, cat: w ? [w.x, w.y + 1] : null };
      let x = S.x0 + (best % S.NX + 0.5) * 0.5, y = ((best / S.NX | 0) + 0.5) * 0.5;
      if (POL === 'arc') { let bb = null; for (let dx = -2.5; dx <= 2.5; dx += 0.5) for (let dy = -2.5; dy <= 2.5; dy += 0.5) { const q = S.preview(x + dx, y + dy, 'jet'); if (q && q.fire) { const d = Math.hypot(dx, dy); if (!bb || d < bb.d) bb = { d, x: x + dx, y: y + dy }; } } if (bb) { x = bb.x; y = bb.y; } }
      const r = document.querySelector('canvas').getBoundingClientRect();
      return { sx: r.left + c.ox + x * c.scale, sy: r.top + c.oy - y * c.scale, t: S.t, done: S.done, cat: w ? [r.left + c.ox + w.x * c.scale, r.top + c.oy - (w.y + 1) * c.scale] : null };
    }, POL);
    const touch = !!+T; const yoff = touch ? 36 : 0; let down = false, catSeen = 0, shot = false;
    // touch: use CDP touch events so the finger can be held and dragged
    const cdp = touch ? await ctx.newCDPSession(p) : null;
    const press = async (x, y) => { if (touch) await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x, y: y + yoff }] }); else { await p.mouse.move(x, y); await p.mouse.down(); } down = true; };
    const move = async (x, y) => { if (touch) await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x, y: y + yoff }] }); else await p.mouse.move(x, y, { steps: 3 }); };
    const release = async () => { if (touch) await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] }); else await p.mouse.up(); down = false; };
    const t0 = Date.now(); let end = null;
    while (Date.now() - t0 < 150000) {
      const s = await p.evaluate(() => ({ scene: window.__game.scene, done: window.__game.S && window.__game.S.done }));
      if (s.scene !== 'game' || s.done) { end = s; break; }
      const g = await tgt(); if (!g) break;
      if (g.cat) { catSeen += 0.5; if (catSeen > 1) { if (down) await release(); if (touch) { await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: g.cat[0], y: g.cat[1] }] }); await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] }); } else await p.mouse.click(g.cat[0], g.cat[1]); catSeen = -3; } }
      else if (!g.none) { if (!down) await press(g.sx, g.sy); else await move(g.sx, g.sy); }
      if (Math.floor(g.t / 2) !== (globalThis.__lt ?? -1)) { globalThis.__lt = Math.floor(g.t / 2); const st = await p.evaluate(() => { const S = window.__game.S; let n = 0; for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) n++; return { t: +S.t.toFixed(1), sv: +(S.saved() * 100).toFixed(1), tank: +S.tank.toFixed(0), spr: !!S.spraying, ctlSpray: !!S.ctl.spray, burn: n, ax: +S.ctl.ax.toFixed(1), ay: +S.ctl.ay.toFixed(1), by: +S.basket.y.toFixed(1), cats: S.cats.map(c => c.st).join(',') }; }); console.log('  trace ' + JSON.stringify({ ...st, down, tx: g.none ? null : [+g.sx.toFixed(0), +g.sy.toFixed(0)] })); }
      if (!shot && g.t > 8) { shot = true; await p.screenshot({ path: `${out}/literal-${POL}-${W}x${H}-run${run}-t8.jpg`, quality: 70 }); }
      await p.waitForTimeout(500);
    }
    if (down) await release();
    await p.waitForTimeout(1500);
    const r = await p.evaluate(() => { const G = window.__game, S = G.S; const sv = Math.round(S.saved() * 100), lost = S.cats.filter(c => c.st === 'lost').length;
      return { scene: G.scene, lost: S.lost, done: S.done, t: +S.t.toFixed(1), saved: sv, stars: S.lost ? 0 : Math.max(1, G.lv.stars.filter(x => sv >= x).length - lost), endText: (document.querySelector('.card, .result, .end') || {}).innerText }; });
    await p.screenshot({ path: `${out}/literal-${POL}-${W}x${H}-run${run}-end.jpg`, quality: 70 });
    const line = `${W}x${H} ${+T ? 'touch' : 'mouse'} ${POL} run ${run}: ${r.done ? (r.lost ? 'LOST' : 'WON ' + r.stars + '*') : 'unfinished'} at sim t ${r.t}, saved ${r.saved}%  errors ${JSON.stringify(errs)}`;
    console.log(line); res.push(r); globalThis.__lt = -1; await ctx.close();
  }
  console.log(`wins ${res.filter(r => r.done && !r.lost).length}/${res.length}`); await b.close();
})();
