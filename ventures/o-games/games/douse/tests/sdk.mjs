// CrazyGames SDK behaviour with a stub SDK (the real one is blocked): the rewarded "Watch ad" offer, device detection
// for touch controls, and the pause keys. One case per fix in the gate-7 SDK change set.   node tests/sdk.mjs
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const fails = [];
const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails.push(m); };
const b = await chromium.launch();

// stub SDK: ads behave per window.__adPlan[type] = 'play' | <adError code>; device type from opts.device
const stub = ({ device, plan }) => {
  window.__adPlan = plan; window.__adCalls = [];
  const store = {};
  window.CrazyGames = { SDK: {
    environment: 'crazygames',
    init: async () => {},
    game: { loadingStart() {}, loadingStop() {}, gameplayStart() {}, gameplayStop() {}, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: device }, locale: 'en-US' } },
    data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (type, cb) => { window.__adCalls.push(type); const r = window.__adPlan[type] || 'unfilled';
      setTimeout(() => { if (r === 'play') { cb.adStarted && cb.adStarted(); setTimeout(() => cb.adFinished && cb.adFinished(), 50); } else cb.adError && cb.adError({ code: r, message: r }); }, 20); } },
  } };
};
async function open(opts, vp = { width: 960, height: 540 }, extra = {}) {
  const ctx = await b.newContext({ viewport: vp, ...extra });
  const p = await ctx.newPage();
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(stub, opts);
  if (opts.clock) await p.clock.install();
  await p.goto('file://' + process.cwd() + '/dist/index.html?e2e');
  if (opts.clock) for (let i = 0; i < 200 && !(await p.evaluate(() => window.__game && window.__game.scene === 'game')); i++) await p.clock.runFor(50);
  else await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
  p.errs = errs; return p;
}
const winCard = async p => { await p.evaluate(() => window.__game.finish()); await p.waitForSelector('.card h2'); };
const hasDouble = p => p.evaluate(() => !!document.querySelector('[data-a=double]'));

// 1a. Basic Launch: ads disabled. No rewarded offer before any ad has played, and a failed midgame (adsDisabled)
//     turns ads off for the session, so the offer never appears.
{
  const p = await open({ device: 'desktop', plan: { midgame: 'adsDisabled', rewarded: 'adsDisabled' }, clock: true });
  await winCard(p);
  ok(!(await hasDouble(p)), 'basic launch: no "Watch ad" on the first result card (no ad has played yet)');
  await p.clock.fastForward(181000); // past the 3-minute midgame spacing
  await p.click('[data-a=next]'); await p.clock.runFor(500);
  ok((await p.evaluate(() => window.__adCalls.join())) === 'midgame', 'basic launch: the break requests one midgame');
  ok(await p.evaluate(() => window.__game.scene === 'game'), 'basic launch: play continues after adsDisabled');
  await winCard(p);
  ok(!(await hasDouble(p)), 'basic launch: still no "Watch ad" after adsDisabled');
  await p.clock.fastForward(181000);
  await p.click('[data-a=next]'); await p.clock.runFor(500);
  ok((await p.evaluate(() => window.__adCalls.length)) === 1, 'basic launch: no more ad requests once ads are off for the session');
  ok(p.errs.length === 0, 'basic launch: no page errors ' + p.errs.join(' | '));
  await p.context().close();
}
// 1b. Full Launch: once a midgame has played, the offer shows; a watched ad pays out and the button goes away.
//     If the next rewarded request fails (unfilled), the button is removed with a message and nothing is paid.
{
  const p = await open({ device: 'desktop', plan: { midgame: 'play', rewarded: 'play' }, clock: true });
  await winCard(p);
  ok(!(await hasDouble(p)), 'full launch: no offer before the first ad has played');
  await p.clock.fastForward(181000);
  await p.click('[data-a=next]'); await p.clock.runFor(1000);
  await winCard(p);
  ok(await hasDouble(p), 'full launch: "Watch ad" shows once an ad has played');
  const total = await p.evaluate(() => +document.querySelector('[data-a=double]').textContent.replace(/\D/g, ''));
  const cash0 = await p.evaluate(() => window.__game.save().cash);
  await p.click('[data-a=double]'); await p.clock.runFor(1000);
  const cash1 = await p.evaluate(() => window.__game.save().cash);
  ok(cash1 === cash0 + total && total > 0, `full launch: watched rewarded ad pays +$${total} (${cash0} -> ${cash1})`);
  ok(!(await hasDouble(p)), 'full launch: the button is gone after the reward');
  await p.evaluate(() => { window.__adPlan.rewarded = 'unfilled'; });
  await p.click('[data-a=retry]'); await p.clock.runFor(1000);
  await winCard(p);
  ok(await hasDouble(p), 'full launch: offer shows on the next card');
  const cash2 = await p.evaluate(() => window.__game.save().cash);
  await p.click('[data-a=double]'); await p.clock.runFor(1000);
  ok(!(await hasDouble(p)), 'unfilled: the button is removed, not silently re-enabled');
  ok((await p.evaluate(() => window.__game.save().cash)) === cash2, 'unfilled: no reward without an ad');
  ok(/No ad now/.test(await p.evaluate(() => document.querySelector('.toast')?.textContent || '')), 'unfilled: the player is told to try later');
  ok(p.errs.length === 0, 'full launch: no page errors ' + p.errs.join(' | '));
  await p.context().close();
}
// 2. Device type comes from the SDK: a mobile device gets the touch ladder buttons even with a fine pointer,
//    and an SDK "desktop" gets none even on a touch screen.
{
  const p = await open({ device: 'mobile', plan: {} });
  ok(await p.evaluate(() => !!document.querySelector('.ladder .lbtn')), 'SDK mobile (fine pointer): touch ladder buttons shown');
  await p.context().close();
  const q = await open({ device: 'desktop', plan: {} }, { width: 390, height: 844 }, { hasTouch: true, isMobile: true });
  ok(await q.evaluate(() => !document.querySelector('.ladder .lbtn')), 'SDK desktop (coarse pointer): no touch ladder buttons');
  await q.context().close();
  const r = await open({ device: 'tablet', plan: {} });
  ok(await r.evaluate(() => !!document.querySelector('.ladder .lbtn')), 'SDK tablet: touch ladder buttons shown');
  await r.context().close();
}
// 3. Escape no longer pauses; P still does.
{
  const p = await open({ device: 'desktop', plan: {} });
  await p.waitForTimeout(600);
  await p.keyboard.press('Escape'); await p.waitForTimeout(200);
  ok(await p.evaluate(() => !document.querySelector('.overlay')), 'Escape does not pause');
  await p.keyboard.press('KeyP'); await p.waitForTimeout(200);
  ok(await p.evaluate(() => !!document.querySelector('.overlay')), 'P pauses');
  await p.context().close();
}
await b.close();
console.log(fails.length ? `\n${fails.length} FAILED` : '\nALL PASS');
process.exit(fails.length ? 1 : 0);
