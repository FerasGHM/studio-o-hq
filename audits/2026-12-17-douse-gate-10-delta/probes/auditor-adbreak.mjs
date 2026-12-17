// Auditor gate-9 independent probe (written blind of tests/adbreak.mjs logic). Run from the douse game dir:
//   node <this> [dir]
// Part A: results-card ad break. Stub CrazyGames SDK with a slow fill (LOAD ms to adStarted, PLAY ms to adFinished) or
// an adError. Every 50 ms during the break we sample: card present, card buttons disabled, scene, S identity,
// gameplayStart count, request count. Pass = 1 request, card stays to adFinished/adError, no new S / gameplayStart before it,
// then play starts after it.
// Part B: regression probes on code touched by the diff: title Levels/Garage, map Garage, results Garage/Levels,
// toast auto-hide.
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const dir = process.argv[2] || process.cwd();
const LOAD = 1200, PLAY = 2500;
let nfail = 0; const R = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) nfail++; };
const br = await chromium.launch();

function stubInit({ LOAD, PLAY, mode }) {
  const st = {}; window.__ev = [];
  const ev = e => window.__ev.push([Math.round(performance.now()), e]);
  window.CrazyGames = { SDK: {
    environment: 'crazygames', init: async () => {},
    game: { loadingStart() {}, loadingStop() {}, gameplayStart() { ev('gameplayStart'); }, gameplayStop() { ev('gameplayStop'); }, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: 'desktop' }, locale: 'en-US' } },
    data: { getItem: k => (k in st ? st[k] : null), setItem: (k, v) => { st[k] = String(v); } },
    ad: { requestAd(type, cb) { ev('request:' + type);
      if (mode === 'error') setTimeout(() => { ev('adError'); cb.adError({ code: 'unfilled' }); }, LOAD);
      else setTimeout(() => { ev('adStarted'); cb.adStarted(); setTimeout(() => { ev('adFinished'); cb.adFinished(); }, PLAY); }, LOAD);
    } },
  } };
}

async function page(mode, mobile) {
  const ctx = await br.newContext(mobile ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
  const p = await ctx.newPage(); p.errs = [];
  p.on('pageerror', e => p.errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(stubInit, { LOAD, PLAY, mode });
  await p.clock.install();
  await p.goto('file://' + dir + '/dist/index.html');
  for (let i = 0; i < 300; i++) { if (await p.evaluate(() => window.__game && window.__game.scene === 'game')) break; await p.clock.runFor(50); }
  await p.clock.pauseAt(await p.evaluate(() => Date.now() + 1000));
  return p;
}
// reach a result card with the 3-minute spacing elapsed so the break will request an ad
async function toCard(p) {
  await p.evaluate(() => window.__game.finish());
  await p.clock.runFor(2000);
  await p.clock.fastForward(185000);
  await p.evaluate(() => { window.__ev.length = 0; window.__S0 = window.__game.S; });
}

async function breakCase(name, mode, mobile, act) {
  const p = await page(mode, mobile); await toCard(p);
  const t0 = await p.evaluate(() => performance.now());
  await act(p);
  const endEv = mode === 'error' ? 'adError' : 'adFinished';
  let leak = false, gone = false, enabled = false, samples = 0, poke = 0;
  for (let k = 0; k < 400; k++) {
    await p.clock.runFor(50);
    const s = await p.evaluate(e => ({ done: window.__ev.some(x => x[1] === e), newS: window.__game.S !== window.__S0, gs: window.__ev.some(x => x[1] === 'gameplayStart'),
      card: !!document.querySelector('.overlay .card'), en: [...document.querySelectorAll('.overlay .card button')].some(b => !b.disabled), scene: window.__game.scene }), endEv);
    if (s.done) break;
    samples++;
    if (s.newS || s.gs || s.scene !== 'game') leak = leak || s.newS || s.gs;
    if (!s.card) gone = true;
    if (s.en) enabled = true;
    // keep hammering every 500 ms during the break: every card button, the overlay, Space and Enter
    if (k % 10 === 5) { poke++;
      for (const a of ['next', 'retry', 'garage', 'levels', 'double']) await p.click(`.card [data-a=${a}]`, { force: true, timeout: 200 }).catch(() => {});
      if (mobile) { await p.touchscreen.tap(20, 20); await p.touchscreen.tap(195, 700); } else await p.mouse.click(20, 20);
      await p.keyboard.press('Space'); await p.keyboard.press('Enter');
    }
  }
  await p.clock.runFor(1500);
  const ev = await p.evaluate(() => window.__ev.map(x => x[1]));
  const fin = await p.evaluate(() => ({ newS: window.__game.S !== window.__S0, card: !!document.querySelector('.overlay .card'), scene: window.__game.scene, ov: !!document.querySelector('.overlay') }));
  const reqs = ev.filter(e => e.startsWith('request')).length;
  const iEnd = ev.indexOf(endEv), iGs = ev.indexOf('gameplayStart');
  R(reqs === 1, `${name}: exactly one ad request (${reqs})`);
  R(!leak && (iGs === -1 || iGs > iEnd), `${name}: no play / gameplayStart under the ad`);
  R(!gone, `${name}: card stayed up across ${samples} samples until ${endEv}`);
  R(!enabled, `${name}: every card button disabled during the break`);
  R(fin.newS && fin.scene === 'game' && !fin.ov && iGs > iEnd, `${name}: play starts after ${endEv} [${ev.join(' > ')}] pokes=${poke}`);
  R(p.errs.length === 0, `${name}: no page errors ${p.errs.join(' | ')}`);
  await p.context().close();
}

const dbl = sel => async p => { await p.dblclick(sel); };
await breakCase('A1 Next double-click', 'play', 0, dbl('[data-a=next]'));
await breakCase('A2 Next tap then double-tap overlay (touch)', 'play', 1, async p => {
  await p.tap('[data-a=next]'); await p.clock.runFor(40);
  const bb = await p.evaluate(() => { const o = document.querySelector('.overlay'); if (!o) return [20, 20]; const r = o.getBoundingClientRect(); return [r.left + 10, r.top + 10]; });
  await p.touchscreen.tap(...bb); await p.clock.runFor(40); await p.touchscreen.tap(...bb);
  await p.tap('[data-a=next]', { force: true, timeout: 200 }).catch(() => {});
});
await breakCase('A3 Next Space x2', 'play', 0, async p => { await p.focus('[data-a=next]'); await p.keyboard.press('Space'); await p.clock.runFor(30); await p.keyboard.press('Space'); });
await breakCase('A4 Next Enter x2', 'play', 0, async p => { await p.focus('[data-a=next]'); await p.keyboard.press('Enter'); await p.clock.runFor(30); await p.keyboard.press('Enter'); });
await breakCase('A5 Retry double-click', 'play', 0, dbl('[data-a=retry]'));
await breakCase('A6 Retry double-tap (touch)', 'play', 1, async p => { await p.tap('[data-a=retry]'); await p.clock.runFor(40); await p.tap('[data-a=retry]', { force: true, timeout: 200 }).catch(() => {}); });
await breakCase('A7 Next double-click, ad errors', 'error', 0, dbl('[data-a=next]'));
await breakCase('A8 Retry Enter x2, ad errors (touch)', 'error', 1, async p => { await p.focus('[data-a=retry]'); await p.keyboard.press('Enter'); await p.keyboard.press('Enter'); });

// ---- Part B: regressions on code the diff touched
async function plain() { const p = await page('play', 0); return p; }
{ // B1 title Levels, B2 title Garage, B3 map Garage
  for (const [name, setup, sel, want] of [
    ['B1 title screen Levels button opens the map', p => p.evaluate(() => window.__game.showTitle()), '[data-a=levels]', () => !!document.querySelector('.overlay .node')],
    ['B2 title screen Garage button opens the garage', p => p.evaluate(() => window.__game.showTitle()), '[data-a=garage]', () => !!document.querySelector('.overlay .ups')],
    ['B3 map Garage button opens the garage', p => p.evaluate(() => window.__game.showMap()), '[data-a=garage]', () => !!document.querySelector('.overlay .ups')],
  ]) {
    const p = await plain(); await setup(p); await p.clock.runFor(200);
    await p.click('.overlay ' + sel); await p.clock.runFor(300);
    const got = await p.evaluate(want);
    R(got && p.errs.length === 0, `${name} (opened=${got}; page errors: ${p.errs.join(' | ') || 'none'})`);
    await p.context().close();
  }
}
{ // B4/B5 results card Garage and Levels (no break in progress) still work
  for (const [name, sel, want] of [['B4 results Garage', 'garage', () => !!document.querySelector('.overlay .ups')], ['B5 results Levels', 'levels', () => !!document.querySelector('.overlay .node')]]) {
    const p = await plain(); await p.evaluate(() => window.__game.finish()); await p.clock.runFor(2000);
    await p.click(`.card [data-a=${sel}]`); await p.clock.runFor(300);
    const got = await p.evaluate(want);
    R(got && p.errs.length === 0, `${name} opens (opened=${got}; errors: ${p.errs.join(' | ') || 'none'})`);
    await p.context().close();
  }
}
{ // B6 toast hides itself (1.8 s default). Title Daily twice -> "Come back tomorrow" toast, or call toast via a locked map tab.
  const p = await plain(); await p.evaluate(() => window.__game.showMap(0)); await p.clock.runFor(200);
  const locked = await p.$('.tab.locked');
  if (locked) { await locked.click(); } else { await p.evaluate(() => window.__game.showTitle()); }
  await p.clock.runFor(200);
  const on1 = await p.evaluate(() => { const t = document.querySelector('.toast'); return t ? [t.textContent, t.classList.contains('on')] : null; });
  await p.clock.runFor(5000);
  const on2 = await p.evaluate(() => { const t = document.querySelector('.toast'); return t ? [t.textContent, t.classList.contains('on'), getComputedStyle(t).opacity] : null; });
  R(on1 && on1[1], `B6a toast shown (${JSON.stringify(on1)})`);
  R(on2 && !on2[1] && +on2[2] === 0, `B6b toast hidden 5 s later (${JSON.stringify(on2)})`);
  await p.screenshot({ path: process.env.SHOTDIR ? process.env.SHOTDIR + '/toast-stuck-5s.png' : '/tmp/toast-stuck-5s.png' });
  // and it then sits over live gameplay
  await p.evaluate(() => window.__game.startLevel(0)); await p.clock.runFor(3000);
  const on3 = await p.evaluate(() => { const t = document.querySelector('.toast'); return [t.textContent, t.classList.contains('on'), getComputedStyle(t).opacity, window.__game.scene]; });
  R(!on3[1], `B6c toast not still showing during play 8 s later (${JSON.stringify(on3)})`);
  await p.screenshot({ path: process.env.SHOTDIR ? process.env.SHOTDIR + '/toast-over-play.png' : '/tmp/toast-over-play.png' });
  await p.context().close();
}
await br.close();
console.log(nfail ? `\n${nfail} FAILED` : '\nALL PASS');
process.exit(nfail ? 1 : 0);
