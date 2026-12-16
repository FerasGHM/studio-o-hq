// Midgame ad at a break: a double click / double tap / Enter (Space is the hose key, so the game reserves it) on Next or Retry while the ad loads must not start
// play under the ad. The player stays on the result card (buttons inert) until the ad ends or errors, and each break
// makes exactly one ad request. Stub SDK (the real one is blocked).   node tests/adbreak.mjs
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const fails = [];
const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails.push(m); };
const b = await chromium.launch();
const LOAD = 1500, PLAY = 2000; // ms: ad request -> adStarted, adStarted -> adFinished (or adError after LOAD)

const stub = ({ LOAD, PLAY, mode }) => {
  window.__log = []; const L = (...a) => window.__log.push([performance.now(), ...a]);
  const store = {};
  window.CrazyGames = { SDK: {
    environment: 'crazygames', init: async () => {},
    game: { loadingStart() {}, loadingStop() {}, gameplayStart() { L('gameplayStart'); }, gameplayStop() { L('gameplayStop'); }, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: 'desktop' }, locale: 'en-US' } },
    data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (type, cb) => { L('request', type);
      if (mode === 'error') setTimeout(() => { L('adError'); cb.adError && cb.adError({ code: 'unfilled' }); }, LOAD);
      else setTimeout(() => { L('adStarted'); cb.adStarted && cb.adStarted(); setTimeout(() => { L('adFinished'); cb.adFinished && cb.adFinished(); }, PLAY); }, LOAD); } },
  } };
};
async function open(mode, touch) {
  const ctx = await b.newContext(touch ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
  const p = await ctx.newPage();
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(stub, { LOAD, PLAY, mode });
  await p.clock.install();
  await p.goto('file://' + process.cwd() + '/dist/index.html?e2e');
  for (let i = 0; i < 200 && !(await p.evaluate(() => window.__game && window.__game.scene === 'game')); i++) await p.clock.runFor(50);
  // freeze time: only runFor/fastForward move it, so slow input on a loaded machine can't let the ad finish unseen
  await p.clock.pauseAt(await p.evaluate(() => Date.now() + 100));
  p.errs = errs; return p;
}
// one break: finish the call-out, wait past the 3-minute ad spacing, then hammer the button
async function trial(name, mode, touch, btn, how) {
  const p = await open(mode, touch);
  await p.evaluate(() => window.__game.finish());
  await p.clock.runFor(1500);
  await p.clock.fastForward(181000);
  await p.evaluate(() => { window.__log.length = 0; window.__li0 = window.__game.li; window.__S0 = window.__game.S; });
  const sel = `[data-a=${btn}]`;
  if (how === 'dblclick') await p.dblclick(sel);
  else if (how === 'tap') { await p.tap(sel); await p.clock.runFor(60); if (await p.$(sel)) await p.tap(sel).catch(() => {}); else await p.touchscreen.tap(195, 600); }
  else { await p.focus(sel); await p.keyboard.press(how); await p.clock.runFor(60); await p.keyboard.press(how); }
  // during the load and the ad: sample every 100 ms
  let startedUnder = false, cardGone = false, extraClicks = 0;
  const end = LOAD + (mode === 'error' ? 0 : PLAY);
  for (let t = 0; t < end - 150; t += 100) {
    await p.clock.runFor(100);
    const s = await p.evaluate(sel => ({ newS: window.__game.S !== window.__S0, card: !!document.querySelector('.card h2'), btn: !!document.querySelector(sel) }), sel);
    if (s.newS) startedUnder = true;
    if (!s.card) cardGone = true;
    if (s.btn && t % 500 === 0) { extraClicks++; await p.click(sel, { force: true, timeout: 500 }).catch(() => {}); }
  }
  await p.clock.runFor(1200);
  const log = await p.evaluate(() => window.__log.map(x => x[1]));
  const after = await p.evaluate(() => ({ newS: window.__game.S !== window.__S0, card: !!document.querySelector('.card h2'), scene: window.__game.scene }));
  const reqs = log.filter(x => x === 'request').length;
  const gsBefore = log.indexOf('gameplayStart') >= 0 && log.indexOf('gameplayStart') < log.indexOf(mode === 'error' ? 'adError' : 'adFinished');
  ok(reqs === 1, `${name}: one ad request per break (${reqs})`);
  ok(!startedUnder && !gsBefore, `${name}: play does not start under the ad`);
  ok(!cardGone, `${name}: the result card stays until the ad ${mode === 'error' ? 'errors' : 'ends'}`);
  ok(after.newS && !after.card && after.scene === 'game', `${name}: play starts after the ad (${log.join(' > ')})`);
  ok(p.errs.length === 0, `${name}: no page errors ${p.errs.join(' | ')}`);
  await p.context().close();
}
for (const [btn, how, touch] of [['next', 'dblclick'], ['retry', 'dblclick'], ['next', 'tap', 1], ['retry', 'tap', 1], ['next', 'Enter'], ['retry', 'Enter']])
  await trial(`${btn} ${how}${touch ? ' (touch)' : ''}`, 'play', touch, btn, how);
await trial('next dblclick, ad errors', 'error', 0, 'next', 'dblclick');
await b.close();
console.log(fails.length ? `\n${fails.length} FAILED` : '\nALL PASS');
process.exit(fails.length ? 1 : 0);
