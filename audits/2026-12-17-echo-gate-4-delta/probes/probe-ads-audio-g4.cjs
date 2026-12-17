// Auditor probe (gate 4, new): game AudioContext for the WHOLE ad, under a continuous input barrage, then resume after.
// Independent of tests/adbreak.cjs and of the game's hooks for ad timing: same stub/ad-due method as probe-ads-g3.cjs
// (fly two caves, then offset performance.now/rAF by +200 s). In-page monitor:
//   - AudioContext.prototype.resume is wrapped: every resume() call while an ad is on (adStarted..adFinished/adError) is logged.
//   - a 4 ms setInterval and a 'statechange' listener log the context state; any 'running' seen after the context first
//     reached 'suspended' inside the ad window is a leak.
// Barrage, repeated until the ad ends: every card button (click or tap), backdrop clicks/dblclicks or taps, keys
// (Space Enter R P M Escape ArrowUp ArrowDown W S KeyX Tab), window focus/blur/pageshow, and tab hidden->visible.
// After the ad: the context must be 'running' within 800 ms (or, for case H, stay suspended while the tab is still hidden
// at ad end and resume once shown). Inputs still in flight when the ad ends are swallowed so they cannot pause the game.   node probe-ads-audio-g4.cjs <gameDir>
const { chromium } = require('playwright'); const path = require('path');
const dir = process.argv[2]; const LOAD = 900, PLAY = 2400;
const fails = []; let passes = 0; const ok = (c, m) => { if (c) passes++; else fails.push(m); console.log((c ? 'PASS ' : 'FAIL ') + m); };
const init = ({ LOAD, PLAY }) => {
  const pn = performance.now.bind(performance); window.__poff = 0; performance.now = () => pn() + window.__poff;
  const raf = window.requestAnimationFrame.bind(window); window.requestAnimationFrame = cb => raf(t => cb(t + window.__poff));
  let vis = 'visible'; Object.defineProperty(document, 'visibilityState', { get: () => vis }); Object.defineProperty(document, 'hidden', { get: () => vis === 'hidden' });
  window.__setVis = v => { vis = v; document.dispatchEvent(new Event('visibilitychange')); };
  // From the moment the ad ends, barrage inputs that were already in flight are swallowed (window capture phase), so a late
  // P or Space from the harness cannot pause or start play and blur the 'resumes after the ad' reading.
  ['keydown', 'keyup', 'pointerdown', 'pointerup', 'mousedown', 'mouseup', 'click', 'dblclick', 'touchstart', 'touchend'].forEach(t => window.addEventListener(t, e => { if (window.__mon && window.__mon.block) { e.stopImmediatePropagation(); e.preventDefault && t !== 'touchstart' && e.preventDefault(); } }, { capture: true }));
  const AC = window.AudioContext; window.__acs = []; window.__mon = { on: false, sawSusp: false, leaks: [], resumeCalls: 0, samples: 0, tSusp: null, tStart: null };
  const R = AC.prototype.resume; AC.prototype.resume = function () { if (window.__mon.on) window.__mon.resumeCalls++; return R.call(this); };
  const look = (c, why) => { const M = window.__mon; if (!M.on) return; M.samples++; if (c.state === 'suspended' && !M.sawSusp) { M.sawSusp = true; M.tSusp = pn() - M.tStart; } else if (c.state === 'running' && M.sawSusp) M.leaks.push([Math.round(pn() - M.tStart), why]); };
  window.AudioContext = function (...a) { const c = new AC(...a); window.__acs.push(c); c.addEventListener('statechange', () => look(c, 'statechange')); setInterval(() => look(c, 'poll'), 4); return c; }; window.AudioContext.prototype = AC.prototype;
  window.__log = []; const L = (...a) => window.__log.push([Math.round(pn()), ...a]); const store = {};
  window.__mode = { midgame: 'play', rewarded: 'play' };
  window.CrazyGames = { SDK: { environment: 'crazygames', init: async () => L('init'),
    game: { loadingStart: () => L('loadingStart'), loadingStop: () => L('loadingStop'), gameplayStart: () => L('gameplayStart'), gameplayStop: () => L('gameplayStop'), happytime: () => L('happytime'), settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: window.__dev || 'desktop' } } },
    data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (type, cb) => { const m = window.__mode[type]; L('request', type);
      setTimeout(() => {
        if (m === 'play' || m === 'starterr') { L('adStarted', type); Object.assign(window.__mon, { on: true, block: false, sawSusp: false, leaks: [], resumeCalls: 0, samples: 0, tSusp: null, tStart: pn() }); cb.adStarted && cb.adStarted();
          setTimeout(() => { window.__mon.on = false; window.__mon.block = true; window.__mon.preEnd = (window.__acs[0] || {}).state; if (m === 'play') { L('adFinished', type); cb.adFinished && cb.adFinished(); } else { L('adError', type, 'other'); cb.adError && cb.adError({ code: 'other' }); } }, PLAY); }
        else { L('adError', type, m); cb.adError && cb.adError({ code: m }); }
      }, LOAD); } } } };
};
let b;
async function open(dev, touch) {
  const ctx = await b.newContext(touch ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
  const p = await ctx.newPage(); p.errs = []; p.on('pageerror', e => p.errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/ERR_FAILED/.test(m.text())) p.errs.push(m.text()); });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(d => { window.__dev = d; }, dev); await p.addInitScript(init, { LOAD, PLAY });
  await p.goto('file://' + path.resolve(dir, 'dist/index.html') + '?e2e'); await p.waitForSelector('#play');
  if (touch) await p.tap('#play'); else await p.click('#play'); await p.waitForTimeout(300);
  return p;
}
const st = p => p.evaluate(() => window.__echo.state);
const acState = p => p.evaluate(() => (window.__acs[0] || {}).state || 'none');
async function win(p, idx = 0) {
  await p.evaluate(i => { const E = window.__echo; E.playLevel(E.LEVELS[i]); const S = E.S, c = S.cave; E.doPing(); S.bat.u = c.len - 40; S.bat.v = (c.T(S.bat.u) + c.B(S.bat.u)) / 2; E.setTarget(S.bat.v); }, idx);
  await p.waitForFunction(() => window.__echo.state === 'won', null, { timeout: 10000 }); await p.waitForSelector('#ui .overlay #again', { timeout: 5000 }); await p.waitForTimeout(250);
}
async function die(p, frac = 0.6, idx = 2) {
  await p.waitForTimeout(500); await p.evaluate(([i, f]) => { const E = window.__echo; E.playLevel(E.LEVELS[i]); E.doPing(); const S = E.S; S.bat.u = S.cave.len * f; window.__k = setInterval(() => { if (E.S && !E.S.done) E.setTarget(0); }, 10); }, [idx, frac]);
  await p.waitForFunction(() => window.__echo.state === 'dead', null, { timeout: 10000 }); await p.evaluate(() => clearInterval(window.__k)); await p.waitForSelector('#ui .overlay.death', { timeout: 5000 }); await p.waitForTimeout(150);
}
async function makeDue(p) { await win(p, 0); await win(p, 1); await p.evaluate(() => { window.__poff += 200000; }); }
async function openCard(p, kind) {
  if (kind === 'win') await win(p, 3);
  else if (kind === 'death') await die(p);
  else { await p.evaluate(() => { const E = window.__echo; E.playLevel(E.LEVELS[4]); E.doPing(); }); await p.waitForTimeout(300); await p.keyboard.press('KeyP'); await p.waitForSelector('#ui .overlay #res'); }
}
const adOn = p => p.evaluate(() => window.__mon.on);
async function barrageUntilEnd(p, touch, opts = {}) {
  let rounds = 0;
  while (await adOn(p)) {
    rounds++;
    for (const s of ['#next', '#again', '#map', '#rev', '#res', '#rst', '#pause', '.ibtn']) { const e = await p.$(s); if (e) { if (touch) await e.tap({ force: true, timeout: 200 }).catch(() => {}); else await e.click({ force: true, timeout: 200 }).catch(() => {}); } }
    if (touch) { await p.touchscreen.tap(195, 300); await p.touchscreen.tap(195, 60); await p.touchscreen.tap(30, 800); }
    else { await p.mouse.click(640, 200); await p.mouse.dblclick(640, 60); await p.mouse.down(); await p.mouse.up(); }
    for (const k of ['Space', 'Enter', 'KeyR', 'KeyP', 'KeyM', 'Escape', 'ArrowUp', 'ArrowDown', 'KeyW', 'KeyS', 'KeyX', 'Tab']) await p.keyboard.press(k);
    await p.evaluate(() => { window.dispatchEvent(new Event('blur')); window.dispatchEvent(new Event('focus')); window.dispatchEvent(new Event('pageshow')); });
    if (!opts.noVis) { await p.evaluate(() => { if (window.__mon.on) window.__setVis('hidden'); }); await p.waitForTimeout(60); await p.evaluate(() => { if (document.visibilityState === 'hidden') window.__setVis('visible'); }); } // hide only while the ad is on: hiding during play pauses by design
    if (opts.hideAtEnd && rounds === 2) { await p.evaluate(() => window.__setVis('hidden')); while (await adOn(p)) await p.waitForTimeout(50); break; }
  }
  return rounds;
}
async function check(p, name, touch, opts = {}) {
  await p.waitForFunction(() => window.__mon.on, null, { timeout: 5000 });
  const s0 = await p.evaluate(() => window.__mon.tStart && (window.__acs[0] || {}).state);
  const rounds = await barrageUntilEnd(p, touch, opts);
  const M = await p.evaluate(() => window.__mon);
  ok(M.sawSusp && M.leaks.length === 0 && M.resumeCalls === 0 && M.preEnd === 'suspended',
    `${name}: suspended for the whole ad (suspended after ${M.tSusp == null ? '-' : M.tSusp.toFixed(1)} ms, ${M.samples} samples, ${rounds} barrage rounds, running-leaks ${M.leaks.length}${M.leaks.length ? ' first at ' + JSON.stringify(M.leaks[0]) : ''}, resume() calls during ad ${M.resumeCalls}, state at ad end ${M.preEnd})`);
  if (opts.hideAtEnd) {
    await p.waitForTimeout(600); const h = await acState(p);
    ok(h === 'suspended', `${name}: tab still hidden after the ad: stays suspended (${h})`);
    await p.evaluate(() => window.__setVis('visible')); await p.waitForTimeout(400);
  } else await p.waitForTimeout(800);
  const a = await acState(p); const s = await st(p);
  ok(a === 'running', `${name}: audio resumes after the ad (${a}, game state ${s})`);
  ok(p.errs.length === 0, `${name}: 0 errors ${p.errs.join(' | ')}`);
}
(async () => {
  b = await chromium.launch();
  // M. midgame ads from every break, desktop and touch
  for (const [kind, btn, touch] of [['win', 'next', 0], ['win', 'again', 1], ['win', 'map', 0], ['death', 'map', 0], ['death', 'map', 1], ['pause', 'map', 0], ['pause', 'map', 1], ['win', 'next', 1]]) {
    const name = `midgame ${kind} card ${btn}${touch ? ' (touch)' : ''}`;
    const p = await open(touch ? 'mobile' : 'desktop', touch); await makeDue(p); await openCard(p, kind);
    if (touch) await p.tap('#' + btn); else await p.click('#' + btn);
    await check(p, name, touch); await p.context().close();
  }
  // R. rewarded ads, desktop and touch
  for (const touch of [0, 1]) {
    const name = `rewarded${touch ? ' (touch)' : ''}`;
    const p = await open(touch ? 'mobile' : 'desktop', touch); await makeDue(p); if (touch) await p.tap('#map'); else await p.click('#map');
    await p.waitForTimeout(LOAD + PLAY + 800); await p.evaluate(() => { window.__mon.block = false; window.__mon.leaks = []; window.__mon.resumeCalls = 0; }); await die(p, 0.6);
    const hasRev = !!(await p.$('#rev')); ok(hasRev, `${name}: "Keep flying" offered after a played midgame ad`);
    if (hasRev) { if (touch) await p.tap('#rev'); else await p.click('#rev'); await check(p, name, touch); }
    await p.context().close();
  }
  // H. tab hidden near the end of the ad and still hidden when it ends (midgame from win card, and rewarded)
  { const p = await open('desktop', 0); await makeDue(p); await openCard(p, 'win'); await p.click('#next'); await check(p, 'midgame win next, tab hidden at ad end', 0, { hideAtEnd: true }); await p.context().close(); }
  // S. started-then-error ad: suspended during, resumes after
  { const p = await open('desktop', 0); await makeDue(p); await openCard(p, 'death'); await p.evaluate(() => { window.__mode.midgame = 'starterr'; }); await p.click('#map'); await check(p, 'midgame death map, ad starts then errors', 0); await p.context().close(); }
  await b.close(); console.log(`\n${passes} PASS, ${fails.length} FAIL`); if (fails.length) console.log('FAILED:\n' + fails.join('\n'));
})().catch(e => { console.error(e); process.exit(1); });
