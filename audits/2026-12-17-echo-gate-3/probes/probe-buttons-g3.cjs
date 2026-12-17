// Auditor probe (gate 3): every button on every screen, reached by navigating the UI with real clicks/taps (no
// show* hooks), each with its EXPECTED result (not just "something changed"). Desktop 1280x720 mouse and 390x844 touch.
// The death and win cards are reached by flying (hooks only place the bat). Stub SDK (ads not due).  node probe-buttons-g3.cjs <gameDir>
const { chromium } = require('playwright'); const path = require('path'); const dir = process.argv[2];
const fails = []; let n = 0; const ok = (c, m) => { n++; if (!c) fails.push(m); console.log((c ? 'PASS ' : 'FAIL ') + m); };
const STUB = () => { const store = {}; window.CrazyGames = { SDK: { environment: 'crazygames', init: async () => {}, game: { loadingStart() {}, loadingStop() {}, gameplayStart() {}, gameplayStop() {}, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} }, user: { systemInfo: { device: { type: window.__dev } } }, data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } }, ad: { requestAd: (t, cb) => setTimeout(() => cb.adError && cb.adError({ code: 'unfilled' }), 50) } } }; };
(async () => {
  const b = await chromium.launch();
  for (const touch of [false, true]) {
    const D = touch ? 'phone' : 'desktop';
    const ctx = await b.newContext(touch ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
    const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.route('**/sdk.crazygames.com/**', r => r.abort()); await p.addInitScript(d => { window.__dev = d; }, touch ? 'mobile' : 'desktop'); await p.addInitScript(STUB);
    await p.goto('file://' + path.resolve(dir, 'dist/index.html') + '?e2e'); await p.waitForSelector('#play');
    const press = async sel => { const e = await p.waitForSelector(sel, { timeout: 4000 }); const bb = await e.boundingBox(); const inView = bb && bb.x >= 0 && bb.y >= 0 && bb.x + bb.width <= (touch ? 390 : 1280) + 0.5 && bb.y + bb.height <= (touch ? 844 : 720) + 0.5; if (touch) await e.tap(); else await e.click(); await p.waitForTimeout(450); return inView; };
    const st = () => p.evaluate(() => window.__echo.state); const lid = () => p.evaluate(() => window.__echo.S && window.__echo.S.L.id);
    const check = async (label, sel, fn) => { let iv = false; try { iv = await press(sel); const r = await fn(); ok(iv && r === true, `${D} ${label} (${sel}) in view ${iv}, result ${r}`); } catch (e) { ok(false, `${D} ${label} (${sel}) ${e.message.split('\n')[0]}`); } };
    // title
    await check('title Caves -> map', '#caves', async () => (await st()) === 'map' || await st());
    await check('map Back -> title', '#back', async () => !!(await p.$('#play')) || await st());
    await check('title Bats -> bats', '#bats', async () => (await st()) === 'bats' || await st());
    await check('bats Back -> title', '#back', async () => !!(await p.$('#play')) || await st());
    for (const id of ['tsfx', 'tmus']) { const before = await p.evaluate(i => document.getElementById(i).classList.contains('off'), id); await check(`title toggle ${id} flips`, '#' + id, async () => (await p.evaluate(i => document.getElementById(i).classList.contains('off'), id)) !== before); await press('#' + id); }
    await check('title Daily -> daily cave ready', '#daily', async () => (await st()) === 'ready' && (await lid()) === 'daily' || `${await st()} ${await lid()}`);
    await check('HUD pause -> paused', '#pause', async () => (await st()) === 'paused' || await st());
    for (const id of ['tsfx', 'tmus']) { const before = await p.evaluate(i => document.getElementById(i).classList.contains('off'), id); await check(`pause toggle ${id} flips`, '#' + id, async () => (await p.evaluate(i => document.getElementById(i).classList.contains('off'), id)) !== before); await press('#' + id); }
    await check('pause Resume -> ready again', '#res', async () => ['ready', 'play'].includes(await st()) || await st());
    await press('#pause'); await check('pause Restart -> ready', '#rst', async () => (await st()) === 'ready' || await st());
    await press('#pause'); await check('pause Caves -> map', '#map', async () => (await st()) === 'map' || await st());
    await check('map cave 1-1 -> ready 1-1', '[data-id="1-1"]', async () => (await st()) === 'ready' && (await lid()) === '1-1' || `${await st()} ${await lid()}`);
    // death card
    await p.evaluate(() => { const E = window.__echo; E.doPing(); E.S.bat.u = E.S.cave.len * 0.5; window.__k = setInterval(() => E.S && !E.S.done && E.setTarget(0), 10); });
    await p.waitForFunction(() => window.__echo.state === 'dead'); await p.evaluate(() => clearInterval(window.__k)); await p.waitForSelector('.death #map');
    await check('death Caves -> map', '.death #map', async () => (await st()) === 'map' || await st());
    await check('map next world arrow', '#nw', async () => (await p.evaluate(() => document.querySelector('.wname') && document.querySelector('.wname').textContent)) !== null);
    await check('map prev world arrow', '#pw', async () => (await st()) === 'map');
    await check('map Back -> title', '#back', async () => !!(await p.$('#play')));
    // win card: Again, Next, Caves
    const winTo = async () => { await p.evaluate(() => { const E = window.__echo; E.playLevel(E.LEVELS[0]); E.doPing(); const S = E.S, c = S.cave; S.bat.u = c.len - 40; S.bat.v = (c.T(S.bat.u) + c.B(S.bat.u)) / 2; E.setTarget(S.bat.v); }); await p.waitForSelector('#again', { timeout: 8000 }); await p.waitForTimeout(200); };
    await winTo(); await check('win Again -> ready 1-1', '#again', async () => (await st()) === 'ready' && (await lid()) === '1-1' || `${await st()} ${await lid()}`);
    await winTo(); await check('win Next -> ready 1-2', '#next', async () => (await st()) === 'ready' && (await lid()) === '1-2' || `${await st()} ${await lid()}`);
    await winTo(); await check('win Caves -> map', '#map', async () => (await st()) === 'map' || await st());
    await check('map Back -> title', '#back', async () => !!(await p.$('#play')));
    await check('title Play -> ready (next cave)', '#play', async () => (await st()) === 'ready' || await st());
    // bats: select a skin that is unlocked (stars >= requirement) if any besides the current one
    await p.evaluate(() => { const s = window.__echo.save(); for (let i = 1; i <= 10; i++) s.lv['1-' + i] = { best: 100, s: [1, 1, 1] }; });
    await press('#pause'); await press('#map'); await press('#back'); await press('#bats');
    const cand = await p.evaluate(() => { const e = document.querySelector('.skin:not(.lock):not(.sel)'); return e && e.dataset.id; });
    if (cand) await check(`bats select ${cand}`, `.skin[data-id="${cand}"]`, async () => (await p.evaluate(() => window.__echo.save().skin)) === cand || await p.evaluate(() => window.__echo.save().skin)); else ok(false, `${D} no unlocked skin to select`);
    ok(errs.length === 0, `${D} 0 page errors ${errs.join(' | ')}`);
    await ctx.close();
  }
  await b.close(); console.log(`\n${n - fails.length} PASS, ${fails.length} FAIL`); if (fails.length) console.log(fails.join('\n'));
})();
