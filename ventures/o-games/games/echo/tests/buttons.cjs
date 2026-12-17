// Every button on every screen (title, map, bats, HUD, pause, death card, win card), clicked once from a fresh copy of
// that screen, on desktop and on a touch phone. Each click must throw no page error and must do something.
// Stub SDK so the ad paths run.   node tests/buttons.cjs   (needs: node tools/build.mjs)
const { chromium } = require('playwright'); const path = require('path');
const fails = []; const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails.push(m); };
const stub = () => {
  const store = {};
  window.CrazyGames = { SDK: {
    environment: 'crazygames', init: async () => {},
    game: { loadingStart() {}, loadingStop() {}, gameplayStart() {}, gameplayStop() {}, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: window.__dev || 'desktop' }, locale: 'en-US' } },
    data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (t, cb) => setTimeout(() => { cb.adStarted && cb.adStarted(); setTimeout(() => cb.adFinished && cb.adFinished(), 100); }, 100) },
  } };
};
const SCREENS = {
  title: { open: () => window.__echo.showTitle(), sel: '#ui button' },
  map: { open: () => window.__echo.showMap(0), sel: '#ui button:not([disabled]):not(.lock)' },
  map2: { open: () => window.__echo.showMap(1), sel: '#ui button:not([disabled]):not(.lock)' },
  bats: { open: () => window.__echo.showBats(), sel: '#ui button:not(.lock):not(.sel)' }, // the bat you already fly does nothing by design
  hud: { open: () => { const E = window.__echo; E.playLevel(E.LEVELS[0]); E.begin(); }, sel: '#ui button' },
  pause: { open: () => { const E = window.__echo; E.playLevel(E.LEVELS[0]); E.begin(); E.pause(); }, sel: '#ui .overlay button' },
  death: { open: () => { const E = window.__echo; E.playLevel(E.LEVELS[2]); E.begin(); E.S.bat.u = E.S.cave.len * 0.6; E.finish(false); }, sel: '#ui .overlay button', wait: 700 },
  win: { open: () => { const E = window.__echo; E.playLevel(E.LEVELS[0]); E.finish(true); }, sel: '#ui .overlay button', wait: 1700 },
};
const snap = p => p.evaluate(() => JSON.stringify({ st: window.__echo.state, ui: document.getElementById('ui').innerHTML.length, h: document.getElementById('ui').innerHTML.slice(0, 400),
  S: window.__echo.S && window.__echo.S.L.id + ':' + window.__echo.S.t.toFixed(2), sv: JSON.stringify(window.__echo.save()), toast: !!document.querySelector('.toast') }));
(async () => {
  const b = await chromium.launch();
  for (const dev of ['desktop', 'mobile']) {
    const ctx = await b.newContext(dev === 'mobile' ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
    const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.addInitScript(d => { window.__dev = d; }, dev); await p.addInitScript(stub);
    await p.goto('file://' + path.resolve('dist/index.html') + '?e2e'); await p.waitForSelector('#play');
    // unlock world 2 and a skin, and let one ad play so the rewarded offer can appear
    await p.evaluate(() => { const s = window.__echo.save(); for (let i = 1; i <= 10; i++) s.lv['1-' + i] = { best: 100, s: [1, 1, 1] }; });
    await p.evaluate(() => { const E = window.__echo; E.playLevel(E.LEVELS[0]); E.finish(true); }); await p.waitForTimeout(1700);
    await p.evaluate(() => window.__echo.adDue()); await p.click('#map'); await p.waitForTimeout(600);
    ok(await p.evaluate(() => window.__echo.adStatus()) === 'ok', `${dev}: a midgame ad played at a break`);
    for (const [name, sc] of Object.entries(SCREENS)) {
      await p.evaluate(sc.open); await p.waitForTimeout(sc.wait || 400);
      const n = await p.evaluate(s => document.querySelectorAll(s).length, sc.sel);
      ok(n > 0, `${dev} ${name}: has buttons (${n})`);
      for (let i = 0; i < n; i++) {
        await p.evaluate(sc.open); await p.waitForTimeout(sc.wait || 400);
        const label = await p.evaluate(([s, i]) => { const e = document.querySelectorAll(s)[i]; return e ? (e.id || e.dataset.id || e.getAttribute('aria-label') || e.className) : null; }, [sc.sel, i]);
        if (label == null) { ok(false, `${dev} ${name} #${i}: missing on reopen`); continue; }
        const e0 = errs.length, before = await snap(p);
        const h = await p.evaluate(([s, i]) => { const e = document.querySelectorAll(s)[i]; e.setAttribute('data-t', '1'); return true; }, [sc.sel, i]);
        if (dev === 'mobile') await p.tap('[data-t]'); else await p.click('[data-t]');
        await p.waitForTimeout(700);
        const after = await snap(p);
        ok(errs.length === e0 && after !== before, `${dev} ${name}: "${label}" works${errs.length > e0 ? ' ERR ' + errs.slice(e0).join(' | ') : ''}`);
      }
    }
    await ctx.close();
  }
  await b.close(); console.log(fails.length ? `${fails.length} FAILED` : 'ALL PASS'); process.exit(fails.length ? 1 : 0);
})();
