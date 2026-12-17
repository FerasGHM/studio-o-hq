// Ad rules, with a stub SDK (the real one is blocked):
//  - a midgame break: double click, double tap, Enter or Space on Next (win card) or Caves (death card) while the ad loads
//    must not start play under the ad; the card stays, inert, until the ad ends or errors; one request per break;
//  - rewarded "Keep flying" appears only after an ad has actually played; a failed rewarded ad never revives and shows
//    "No ad right now"; an adsDisabled / adblock error turns ads off for the session.   node tests/adbreak.cjs
const { chromium } = require('playwright'); const path = require('path');
const fails = []; const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails.push(m); };
const LOAD = 1500, PLAY = 2000;
const stub = ({ LOAD, PLAY, mode }) => {
  window.__log = []; const L = (...a) => window.__log.push(a.join(':')); const store = {};
  window.CrazyGames = { SDK: {
    environment: 'crazygames', init: async () => {},
    game: { loadingStart() {}, loadingStop() {}, gameplayStart() { L('gameplayStart'); }, gameplayStop() { L('gameplayStop'); }, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: window.__dev || 'desktop' }, locale: 'en-US' } },
    data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (type, cb) => { L('request', type); const m = window.__mode || mode;
      if (m !== 'play') setTimeout(() => { L('adError'); cb.adError && cb.adError({ code: m }); }, LOAD);
      else setTimeout(() => { L('adStarted'); cb.adStarted && cb.adStarted(); setTimeout(() => { L('adFinished'); cb.adFinished && cb.adFinished(); }, PLAY); }, LOAD); } },
  } };
};
let b;
async function open(mode, touch) {
  const ctx = await b.newContext(touch ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
  const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(() => { window.__acs = []; const AC = window.AudioContext; window.AudioContext = function (...a) { const c = new AC(...a); window.__acs.push(c); return c; }; window.AudioContext.prototype = AC.prototype;
    let vis = 'visible'; Object.defineProperty(document, 'visibilityState', { get: () => vis }); Object.defineProperty(document, 'hidden', { get: () => vis === 'hidden' }); window.__setVis = v => { vis = v; document.dispatchEvent(new Event('visibilitychange')); }; });
  await p.addInitScript(d => { window.__dev = d; }, touch ? 'mobile' : 'desktop'); await p.addInitScript(stub, { LOAD, PLAY, mode });
  await p.clock.install();
  await p.goto('file://' + path.resolve('dist/index.html') + '?e2e');
  for (let i = 0; i < 200 && !(await p.$('#play')); i++) await p.clock.runFor(50);
  await p.clock.pauseAt(await p.evaluate(() => Date.now() + 100));
  p.errs = errs; return p;
}
async function card(p, kind) {
  await p.evaluate(k => { const E = window.__echo; const s = E.save(); for (let i = 1; i <= 3; i++) s.lv['1-' + i] = s.lv['1-' + i] || { best: 100, s: [1, 0, 0] };
    E.playLevel(E.LEVELS[1]); if (k === 'death') { E.begin(); E.S.bat.u = E.S.cave.len * 0.6; } E.finish(k === 'win'); E.adDue(); }, kind);
  await p.clock.runFor(1800);
}
async function trial(name, mode, touch, kind, btn, how) {
  const p = await open(mode, touch); await card(p, kind);
  await p.evaluate(() => { window.__log.length = 0; window.__S0 = window.__echo.S; window.__st0 = window.__echo.state; });
  const sel = '#' + btn;
  if (how === 'dblclick') await p.dblclick(sel);
  else if (how === 'tap') { await p.tap(sel); await p.clock.runFor(60); await p.tap(sel, { force: true, timeout: 500 }).catch(() => {}); await p.touchscreen.tap(195, 300); }
  else { await p.focus(sel); await p.keyboard.press(how); await p.clock.runFor(60); await p.keyboard.press(how); await p.keyboard.press('Space'); }
  let under = false, gone = false;
  const end = LOAD + (mode === 'play' ? PLAY : 0);
  for (let t = 0; t < end - 150; t += 100) {
    await p.clock.runFor(100);
    const s = await p.evaluate(() => ({ newS: window.__echo.S !== window.__S0, st: window.__echo.state, card: !!document.querySelector('#ui .overlay') }));
    if (s.newS || s.st === 'play' || s.st === 'ready' || s.st === 'map') under = true;
    if (!s.card) gone = true;
    if (t % 500 === 0) { await p.click(sel, { force: true, timeout: 300 }).catch(() => {}); await p.keyboard.press('Space'); await p.mouse.click(640, 360).catch(() => {}); }
  }
  await p.clock.runFor(1500);
  const log = await p.evaluate(() => window.__log);
  const st = await p.evaluate(() => window.__echo.state);
  const reqs = log.filter(x => x.startsWith('request')).length;
  ok(reqs === 1, `${name}: one ad request per break (${reqs})`);
  ok(!under, `${name}: nothing starts under the ad`);
  ok(!gone, `${name}: the card stays until the ad ${mode === 'play' ? 'ends' : 'errors'}`);
  ok(st === (btn === 'next' ? 'ready' : 'map'), `${name}: the game moves on after the ad (state ${st}; ${log.join(' > ')})`);
  ok(p.errs.length === 0, `${name}: no page errors ${p.errs.join(' | ')}`);
  await p.context().close();
}
(async () => {
  b = await chromium.launch();
  for (const [kind, btn, how, touch] of [['win', 'next', 'dblclick'], ['win', 'next', 'tap', 1], ['win', 'next', 'Enter'], ['win', 'next', 'Space'], ['death', 'map', 'dblclick'], ['death', 'map', 'tap', 1], ['death', 'map', 'Enter']])
    await trial(`${kind} ${btn} ${how}${touch ? ' (touch)' : ''}`, 'play', touch, kind, btn, how);
  await trial('win next dblclick, ad errors', 'unfilled', 0, 'win', 'next', 'dblclick');
  // game audio stays suspended for the whole ad: key presses, taps, focus, and the tab hidden then shown
  { const p = await open('play', 0); await p.keyboard.press('KeyM'); await card(p, 'win');
    await p.click('#next'); await p.clock.runFor(LOAD + 300);
    const ac = () => p.evaluate(() => (window.__acs[0] || {}).state);
    const s0 = await ac();
    await p.keyboard.press('ArrowUp'); await p.keyboard.press('KeyM'); await p.mouse.click(640, 360); await p.evaluate(() => window.dispatchEvent(new Event('focus'))); await p.clock.runFor(400);
    const s1 = await ac();
    await p.evaluate(() => window.__setVis('hidden')); await p.clock.runFor(300); await p.evaluate(() => window.__setVis('visible')); await p.clock.runFor(500);
    const s2 = await ac();
    await p.clock.runFor(PLAY + 600); const s3 = await ac();
    ok(s0 === 'suspended' && s1 === 'suspended' && s2 === 'suspended', `audio stays suspended during the ad (start ${s0}, after input ${s1}, after hide/show ${s2})`);
    ok(s3 === 'running', `audio resumes after the ad (${s3})`);
    await p.context().close(); }
  // rewarded offer rules
  { const p = await open('play', 0); await card(p, 'death');
    ok(!(await p.$('#rev')), 'no rewarded offer before any ad has played');
    await p.click('#map'); await p.clock.runFor(LOAD + PLAY + 600);
    await card(p, 'death'); ok(!!(await p.$('#rev')), 'rewarded offer appears once an ad has played');
    await p.evaluate(() => { window.__mode = 'unfilled'; }); await p.click('#rev'); await p.clock.runFor(LOAD + 300);
    const r = await p.evaluate(() => ({ st: window.__echo.state, rev: !!document.querySelector('#rev'), toast: (document.querySelector('.toast') || {}).textContent }));
    ok(r.st === 'dead' && !r.rev && r.toast === 'No ad right now', `failed rewarded: no revive, button gone, toast (${JSON.stringify(r)})`);
    await p.context().close(); }
  for (const code of ['adsDisabled', 'adblock']) {
    const p = await open(code, 0); await card(p, 'win'); await p.click('#map'); await p.clock.runFor(LOAD + 600);
    const s = await p.evaluate(() => window.__echo.adStatus());
    await card(p, 'death'); const rev = !!(await p.$('#rev'));
    await p.evaluate(() => { window.__log.length = 0; }); await p.click('#map'); await p.clock.runFor(LOAD + 600);
    const reqs = await p.evaluate(() => window.__log.filter(x => x.startsWith('request')).length);
    ok(s === 'off' && !rev && reqs === 0, `${code}: ads off for the session (status ${s}, offer ${rev}, later requests ${reqs})`);
    await p.context().close();
  }
  await b.close(); console.log(fails.length ? `${fails.length} FAILED` : 'ALL PASS'); process.exit(fails.length ? 1 : 0);
})();
