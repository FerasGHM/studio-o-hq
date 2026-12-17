// Smoke test: every button on every screen (title, map, garage, in-game HUD, pause, result card) is clicked once from a
// fresh copy of that screen. Each click must throw no page error, must do something (the screen or game state changes,
// or the button toggles), and any toast it shows must clear within 3 s. Stub SDK so the ad paths run.
// node tests/buttons.mjs
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const fails = [];
const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails.push(m); };
const b = await chromium.launch();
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
// screens: how to open a fresh copy (in page), and where its buttons are
const SCREENS = {
  title: { open: () => window.__game.showTitle(), sel: '.overlay button' },
  map: { open: () => { window.__game.save().cash = 3000; window.__game.showMap(0); }, sel: '.overlay button:not([disabled])' },
  garage: { open: () => { const s = window.__game.save(); s.cash = 3000; s.up = { pressure: 0, tank: 0, pump: 0, ladder: 0 }; window.__game.showGarage(() => window.__game.showTitle()); }, sel: '.overlay button:not([disabled])' },
  hud: { open: () => window.__game.startDaily(), sel: '#ui button:not(.overlay button):not([disabled])' }, // daily: all three nozzles
  pause: { open: () => { window.__game.startLevel(0); window.__game.togglePause(); }, sel: '.overlay button' },
  card: { open: () => { window.__game.startLevel(1); window.__game.finish(); }, sel: '.overlay .card button' },
};
const snap = p => p.evaluate(() => JSON.stringify({ sc: window.__game.scene, ov: [...document.querySelectorAll('.overlay')].map(o => o.className + o.textContent.length), li: window.__game.li,
  cash: window.__game.save().cash, up: window.__game.save().up, sfx: window.__game.save().sfx, mus: window.__game.save().music, noz: window.__game.S && window.__game.S.ctl.nozzle, paused: !!document.querySelector('.overlay.pause, .overlay .pausecard'),
  btn: [...document.querySelectorAll('#ui button')].map(b => b.className + (b.disabled ? 'd' : '')).join(), goto: window.__game.S && window.__game.S.ctl.goto, drive: window.__game.S && window.__game.S.ctl.drive, by: window.__game.S && +window.__game.S.basket.y.toFixed(1) }));
for (const dev of ['desktop', 'mobile']) {
  const ctx = await b.newContext(dev === 'mobile' ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
  const p = await ctx.newPage();
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(d => { window.__dev = d; }, dev);
  await p.addInitScript(stub);
  await p.goto('file://' + process.cwd() + '/dist/index.html?e2e');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
  await p.evaluate(() => { const s = window.__game.save(); s.played = 1; s.stars = Object.assign(s.stars || {}, { 0: 3, 1: 3 }); });
  for (const [name, sc] of Object.entries(SCREENS)) {
    await p.evaluate(sc.open); await p.waitForTimeout(400);
    const n = await p.evaluate(s => document.querySelectorAll(s).length, sc.sel);
    ok(n > 0, `${dev} ${name}: has buttons (${n})`);
    for (let i = 0; i < n; i++) {
      await p.evaluate(sc.open); await p.waitForTimeout(400);
      const label = await p.evaluate(([s, i]) => { const e = document.querySelectorAll(s)[i]; return e ? (e.dataset.a || e.dataset.u || e.dataset.n || e.dataset.l || e.dataset.i || e.getAttribute('aria-label') || e.className) : null; }, [sc.sel, i]);
      if (label == null) { ok(false, `${dev} ${name} #${i}: button missing on reopen`); continue; }
      const e0 = errs.length; let before = await snap(p);
      const cur = await p.evaluate(([s, i]) => / on\b|\bon /.test(' ' + document.querySelectorAll(s)[i].className + ' '), [sc.sel, i]); // already selected: a no-op is right
      const hold = async (j, ms) => { const bb = await p.locator(sc.sel).nth(j).boundingBox(); await p.mouse.move(bb.x + bb.width / 2, bb.y + bb.height / 2); await p.mouse.down(); await p.waitForTimeout(ms); await p.mouse.up(); };
      if (label === '-1') { await hold(i - 1, 900); await p.waitForTimeout(300); before = await snap(p); } // raise the ladder first: at the bottom, down is a no-op
      if (label === '1' || label === '-1') await hold(i, 600); // ladder buttons are hold-to-move
      else await p.locator(sc.sel).nth(i).click({ force: true, timeout: 3000 });
      await p.waitForTimeout(450);
      const after = await snap(p);
      const toastTxt = await p.evaluate(() => { const t = document.querySelector('.toast.on'); return t ? t.textContent : null; });
      const toastOn = toastTxt != null;
      let cleared = true;
      // the toast this click showed must be gone 3 s later; a different later toast (e.g. the daily level's timed hint) doesn't count
      if (toastOn) { await p.waitForTimeout(3000); cleared = await p.evaluate(t0 => { const t = document.querySelector('.toast.on'); return !t || t.textContent !== t0; }, toastTxt); }
      const newErr = errs.slice(e0);
      ok(newErr.length === 0 && (after !== before || toastOn || cur) && cleared, `${dev} ${name} [${label}]: no error, reacts${toastOn ? ', toast clears' : ''}${newErr.length ? ' ERR ' + newErr.join(' | ') : ''}${after === before && !toastOn ? (cur ? ' (already selected: no-op)' : ' (no visible change)') : ''}`);
    }
  }
  // a toast on its own (no card) also clears
  await p.evaluate(() => window.__game.startLevel(0)); await p.waitForTimeout(300);
  ok(errs.length === 0, `${dev}: no page errors overall ${errs.join(' | ')}`);
  await ctx.close();
}
await b.close();
console.log(fails.length ? `\n${fails.length} FAILED` : '\nALL PASS');
process.exit(fails.length ? 1 : 0);
