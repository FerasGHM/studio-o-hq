// Auditor gate 8 (delta): independent stub-SDK checks of the da9837a SDK change set. Written by the Auditor, not
// derived from the builder's tests/sdk.mjs. Usage: node auditor-sdk.mjs <douse dir with dist/>
// Stub: window.CrazyGames.SDK with per-type ad plans. A plan entry is 'play', 'startfail:<code>' (adStarted, then
// adError) or an adError code; an array is consumed one entry per request (last entry repeats).
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const G = process.argv[2];
const fails = []; let n = 0;
const ok = (c, m) => { n++; console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails.push(m); };
const b = await chromium.launch();

function stub({ env, device, plan, errAsString }) {
  if (env === 'none') return;
  window.__plan = plan; window.__calls = [];
  const take = t => { const p = window.__plan[t]; if (Array.isArray(p)) return p.length > 1 ? p.shift() : p[0]; return p || 'unfilled'; };
  const sys = device === undefined ? { locale: 'en-US' } : { device: { type: device }, locale: 'en-US' };
  window.CrazyGames = { SDK: {
    environment: env, init: async () => {},
    game: { loadingStart() {}, loadingStop() {}, gameplayStart() {}, gameplayStop() {}, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: sys },
    data: { getItem: () => null, setItem() {} },
    ad: { requestAd(type, cb) {
      window.__calls.push(type); const r = take(type);
      setTimeout(() => {
        if (r === 'play') { cb.adStarted && cb.adStarted(); setTimeout(() => cb.adFinished && cb.adFinished(), 100); }
        else if (r.startsWith('startfail:')) { cb.adStarted && cb.adStarted(); setTimeout(() => cb.adError && cb.adError({ code: r.slice(10), message: 'x' }), 100); }
        else cb.adError && cb.adError(errAsString ? r : { code: r, message: r });
      }, 30);
    } },
  } };
}
async function open(o, vp = { width: 1280, height: 720 }, ctxo = {}) {
  const ctx = await b.newContext({ viewport: vp, ...ctxo });
  const p = await ctx.newPage(); p.errs = [];
  p.on('pageerror', e => p.errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/Failed to load resource: net::ERR_FAILED/.test(m.text())) p.errs.push('console: ' + m.text()); });
  // the only expected failed request is the SDK script this probe blocks (its console line is filtered above)
  p.on('requestfailed', r => { if (!/sdk\.crazygames\.com/.test(r.url())) p.errs.push('requestfailed: ' + r.url()); });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(stub, o);
  await p.clock.install();
  await p.goto('file://' + G + '/dist/index.html?e2e');
  for (let i = 0; i < 300 && !(await p.evaluate(() => window.__game && window.__game.scene === 'game')); i++) await p.clock.runFor(50);
  return p;
}
const card = async p => { await p.evaluate(() => window.__game.finish()); await p.clock.runFor(1200); };
const offer = p => p.evaluate(() => { const d = document.querySelector('[data-a=double]'); return d ? d.textContent : null; });
const calls = p => p.evaluate(() => (window.__calls || []).join(','));
const cash = p => p.evaluate(() => window.__game.save().cash);
const toastTxt = p => p.evaluate(() => { const t = document.querySelector('.toast.on'); return t ? t.textContent : ''; });
// leave the card via Retry after the 3-minute spacing, so a midgame is due; returns once back in play
const breakNow = async p => { await p.clock.fastForward(185000); await p.click('[data-a=retry]'); await p.clock.runFor(1500); };
const inGame = p => p.evaluate(() => window.__game.scene === 'game');

// A. Basic Launch: SDK loaded, every request answers adsDisabled. Four cards, three breaks.
{
  const p = await open({ env: 'crazygames', device: 'desktop', plan: { midgame: 'adsDisabled', rewarded: 'adsDisabled' } });
  const seen = [];
  for (let k = 0; k < 4; k++) { await card(p); seen.push(await offer(p)); if (k < 3) { await breakNow(p); ok(await inGame(p), `A basic: back in play after break ${k + 1}`); } }
  ok(seen.every(x => x === null), `A basic: no "Watch ad" on any of 4 cards (${JSON.stringify(seen)})`);
  ok((await calls(p)) === 'midgame', `A basic: exactly one ad request in the session, a midgame (got "${await calls(p)}")`);
  ok(p.errs.length === 0, 'A basic: 0 page/console errors ' + p.errs.join(' | '));
  await p.context().close();
}
// A2. SDK script present but environment 'disabled' (another host): no ad calls, no offer.
{
  const p = await open({ env: 'disabled', device: 'mobile', plan: { midgame: 'play', rewarded: 'play' } });
  await card(p); ok((await offer(p)) === null, 'A2 env disabled: no offer');
  await breakNow(p); await card(p);
  ok((await calls(p)) === '', 'A2 env disabled: no ad requests');
  ok(await p.evaluate(() => !document.querySelector('.ladder .lbtn')), 'A2 env disabled: SDK device ignored, fine pointer -> no touch buttons');
  ok(p.errs.length === 0, 'A2: 0 errors ' + p.errs.join(' | '));
  await p.context().close();
}
// B. Full Launch: first midgame unfilled (no ad started -> still no offer), second midgame plays (offer appears).
//    Rewarded: started-then-failed -> no pay, button gone, notice; unfilled -> same; play -> pays exactly the offer + toast.
{
  const p = await open({ env: 'crazygames', device: 'desktop', plan: { midgame: ['unfilled', 'play'], rewarded: ['startfail:other', 'unfilled', 'play'] } });
  await card(p); ok((await offer(p)) === null, 'B full: no offer before any ad');
  await breakNow(p); await card(p);
  ok((await offer(p)) === null, 'B full: midgame unfilled (never started) -> still no offer');
  await breakNow(p); ok(await inGame(p), 'B full: back in play after a played midgame'); await card(p);
  ok((await offer(p)) !== null, 'B full: offer appears once a midgame has actually started');
  // 1) ad starts then errors
  let c0 = await cash(p);
  await p.click('[data-a=double]'); await p.clock.runFor(600);
  ok((await cash(p)) === c0, `B startfail: no reward (${c0} -> ${await cash(p)})`);
  ok((await offer(p)) === null, 'B startfail: button removed');
  ok(/No ad now/.test(await toastTxt(p)), `B startfail: notice shown ("${await toastTxt(p)}")`);
  // 2) next card: unfilled
  await p.clock.runFor(2500); await p.click('[data-a=retry]'); await p.clock.runFor(800); await card(p);
  const off2 = await offer(p);
  ok(off2 !== null, 'B: offer re-appears on the next card (ad state stays ok after a non-disabling error)');
  c0 = await cash(p);
  await p.dblclick('[data-a=double]').catch(() => {}); await p.clock.runFor(600);
  ok((await cash(p)) === c0, 'B unfilled: no reward');
  ok((await offer(p)) === null && /No ad now/.test(await toastTxt(p)), 'B unfilled: button removed with notice');
  // 3) next card: watched
  await p.clock.runFor(2500); await p.click('[data-a=retry]'); await p.clock.runFor(800); await card(p);
  const txt = await offer(p); const total = +((txt || '').match(/\$(\d+)/) || [0, 0])[1];
  c0 = await cash(p);
  const before = (await calls(p)).split(',').filter(x => x === 'rewarded').length;
  await p.click('[data-a=double]'); await p.click('[data-a=double]', { timeout: 300 }).catch(() => {}); await p.clock.runFor(600);
  const after = (await calls(p)).split(',').filter(x => x === 'rewarded').length;
  ok(after - before === 1, `B play: a double click requests one ad (${after - before})`);
  ok(total > 0 && (await cash(p)) === c0 + total, `B play: pays exactly the offered $${total} (${c0} -> ${await cash(p)})`);
  ok((await toastTxt(p)) === `+$${total} added`, `B play: reward toast "${await toastTxt(p)}"`);
  ok((await p.evaluate(() => document.querySelector('.bal').textContent)) === '$' + (c0 + total), 'B play: card balance updated');
  ok((await offer(p)) === null, 'B play: button gone after reward');
  ok(p.errs.length === 0, 'B: 0 errors ' + p.errs.join(' | '));
  await p.context().close();
}
// C. Adblock: midgame errors adblock (object and, separately, bare-string form). No penalty, ads off for the session.
for (const errAsString of [false, true]) {
  const tag = errAsString ? 'C adblock(string)' : 'C adblock';
  const p = await open({ env: 'crazygames', device: 'desktop', plan: { midgame: 'adblock', rewarded: 'adblock' }, errAsString });
  await card(p); await breakNow(p); ok(await inGame(p), `${tag}: play continues after adblock`);
  await card(p); ok((await offer(p)) === null, `${tag}: no offer`);
  await breakNow(p); await card(p); await breakNow(p);
  ok((await calls(p)) === 'midgame', `${tag}: one request only, then ads off ("${await calls(p)}")`);
  ok(await inGame(p), `${tag}: still playable after 3 breaks`);
  ok(p.errs.length === 0, `${tag}: 0 errors ` + p.errs.join(' | '));
  await p.context().close();
}
// D. Device type. Each row: [label, stub opts, viewport, context opts, expect touch UI]
const rows = [
  ['SDK mobile, 800x450 mouse', { env: 'crazygames', device: 'mobile', plan: {} }, { width: 800, height: 450 }, {}, true],
  ['SDK tablet, 1080x607 mouse', { env: 'crazygames', device: 'tablet', plan: {} }, { width: 1080, height: 607 }, {}, true],
  ['SDK desktop, touch laptop 1280x720', { env: 'crazygames', device: 'desktop', plan: {} }, { width: 1280, height: 720 }, { hasTouch: true, isMobile: true }, false],
  ['SDK desktop, 1280x720 mouse', { env: 'crazygames', device: 'desktop', plan: {} }, { width: 1280, height: 720 }, {}, false],
  ['SDK without device field, phone', { env: 'crazygames', device: undefined, plan: {} }, { width: 390, height: 844 }, { hasTouch: true, isMobile: true }, true],
  ['off-portal (no SDK), phone 390x844', { env: 'none' }, { width: 390, height: 844 }, { hasTouch: true, isMobile: true }, true],
  ['off-portal (no SDK), desktop mouse', { env: 'none' }, { width: 1280, height: 720 }, {}, false],
];
for (const [label, o, vp, co, touch] of rows) {
  const p = await open(o, vp, co);
  await p.clock.runFor(6000); // first-visit spray hint appears about 3.7 s in
  const r = await p.evaluate(() => ({ ladder: !!document.querySelector('.ladder .lbtn'), keys: !!document.querySelector('.hud .keys, .keys'),
    hint: (document.querySelector('.hint') || {}).textContent || '' }));
  ok(r.ladder === touch && r.keys === !touch, `D ${label}: ladder=${r.ladder} keys=${r.keys} (want touch=${touch})`);
  ok(touch ? /Hold on the fire/.test(r.hint) : /Hold the mouse/.test(r.hint), `D ${label}: hint "${r.hint}"`);
  // a multi-nozzle call-out: labels carry the key number only on desktop
  const lab = await p.evaluate(async () => { for (let i = 1; i < 40; i++) { window.__game.startLevel(i); if (window.__game.lv.nozzles.length > 1) break; }
    const s = document.querySelector('.noz small'); return s ? s.textContent : null; });
  ok(lab !== null && (touch ? !/^\d/.test(lab) : /^\d /.test(lab)), `D ${label}: nozzle label "${lab}"`);
  ok(p.errs.length === 0, `D ${label}: 0 errors ` + p.errs.join(' | '));
  await p.context().close();
}
// E. Pause keys: Escape does nothing and play keeps running; P and the on-screen button pause; P resumes.
{
  const p = await open({ env: 'crazygames', device: 'desktop', plan: {} });
  await p.clock.runFor(1000);
  const t0 = await p.evaluate(() => window.__game.S.t);
  await p.keyboard.press('Escape'); await p.clock.runFor(1000);
  const st = await p.evaluate(() => ({ ov: !!document.querySelector('.overlay'), t: window.__game.S.t }));
  ok(!st.ov && st.t > t0, `E Escape: no pause, sim time advances (${t0?.toFixed?.(2)} -> ${st.t?.toFixed?.(2)})`);
  await p.keyboard.press('KeyP'); await p.clock.runFor(300);
  ok(await p.evaluate(() => /Paused/.test(document.querySelector('.overlay h2')?.textContent || '')), 'E P: pauses');
  await p.keyboard.press('Escape'); await p.clock.runFor(300);
  ok(await p.evaluate(() => !!document.querySelector('.overlay')), 'E Escape while paused: stays paused (no toggle)');
  await p.keyboard.press('KeyP'); await p.clock.runFor(300);
  ok(await p.evaluate(() => !document.querySelector('.overlay')), 'E P: resumes');
  await p.click('[data-a=pause]'); await p.clock.runFor(300);
  ok(await p.evaluate(() => !!document.querySelector('.overlay')), 'E on-screen button: pauses');
  await p.click('[data-a=resume]'); await p.clock.runFor(300);
  ok(await p.evaluate(() => !document.querySelector('.overlay')), 'E Resume button: resumes');
  ok(p.errs.length === 0, 'E: 0 errors ' + p.errs.join(' | '));
  await p.context().close();
}
await b.close();
console.log(`\n${n - fails.length}/${n} pass` + (fails.length ? `; FAILED: ${fails.length}` : ''));
process.exit(fails.length ? 1 : 0);
