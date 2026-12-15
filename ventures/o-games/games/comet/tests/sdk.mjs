// CrazyGames SDK behaviour with a stub SDK (the real one is blocked here): the rewarded "Continue (watch ad)" offer,
// the midgame on the endless card, and device-specific tutorial text. One case per fix.   node tests/sdk.mjs
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const fails = [];
const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails.push(m); };
const b = await chromium.launch();

// stub SDK: ads behave per window.__adPlan[type] = 'play' | <adError code>; device type from opts.device
const stub = ({ device, plan, fresh, delay }) => {
  window.__adPlan = plan; const D = delay || { start: 20, dur: 50 }; window.__adCalls = []; window.__adLog = []; window.__texts = new Set();
  const ft = CanvasRenderingContext2D.prototype.fillText;
  CanvasRenderingContext2D.prototype.fillText = function (t, ...a) { window.__texts.add(String(t)); return ft.call(this, t, ...a); };
  const store = {};
  if (!fresh) { const lv = {}; for (let i = 0; i < 120; i++) lv[i] = { done: true, stars: [false, false, false], best: 100, tries: 1 };
    store['ogames.comet.v1'] = JSON.stringify({ v: 1, levels: lv, skin: 'spark', endlessBest: 0, sfx: false, music: false, seenTut: true, lastLevel: 5 }); }
  window.CrazyGames = { SDK: {
    environment: 'crazygames',
    init: async () => {},
    game: { loadingStart() {}, loadingStop() {}, gameplayStart() {}, gameplayStop() {}, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: device }, locale: 'en-US' } },
    data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (type, cb) => { window.__adCalls.push(type); const r = window.__adPlan[type] || 'unfilled';
      setTimeout(() => { if (r === 'play') { window.__adLog.push('start:' + window.__game.scene); cb.adStarted && cb.adStarted(); setTimeout(() => { window.__adLog.push('end:' + window.__game.scene); cb.adFinished && cb.adFinished(); }, D.dur); } else cb.adError && cb.adError({ code: r, message: r }); }, D.start); } },
  } };
};
async function open(opts, vp = { width: 960, height: 540 }) {
  const ctx = await b.newContext({ viewport: vp });
  const p = await ctx.newPage();
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(stub, opts);
  await p.clock.install();
  await p.goto('file://' + process.cwd() + '/dist/index.html');
  for (let i = 0; i < 200 && !(await p.evaluate(() => window.__game && window.__game.scene === 'game')); i++) await p.clock.runFor(50);
  p.errs = errs; return p;
}
// play a campaign level to a clear along its recorded route, then press Next (a level transition: the midgame break)
const clearAndNext = async (p, L = 10) => {
  await p.evaluate(L => { const g = window.__game; g.startLevel(L - 1); const waits = g.lv.route; let hop = 0, arrive = 0, was = true;
    g.onStep = st => { if (st.mode === 'orbit' && !was) arrive = st.t; was = st.mode === 'orbit';
      if (st.mode === 'orbit' && hop < waits.length && Math.round((st.t - arrive) * 120) >= waits[hop]) { hop++; g.press(); } }; }, L);
  for (let i = 0; i < 400 && !(await p.evaluate(() => window.__game.scene === 'clear')); i++) await p.clock.runFor(100);
  await p.evaluate(() => { window.__game.onStep = null; });
  await p.clock.runFor(1000);
  await p.evaluate(() => [...document.querySelectorAll('.btn.primary')].find(x => /Next|Finish/.test(x.textContent)).click());
  await p.clock.runFor(800);
};
// lose an endless run and wait for the game-over card
const endlessOver = async p => {
  await p.evaluate(() => window.__game.startEndless()); await p.clock.runFor(300);
  await p.evaluate(() => { const g = window.__game; g.st.mode = 'fly'; g.st.x = 5000; g.st.y = 5000; g.st.vx = 900; g.st.vy = 900; g.st.ft = 0.5; });
  await p.clock.runFor(1500);
  return p.evaluate(() => window.__game.scene === 'over');
};
const hasRewarded = p => p.evaluate(() => !!document.querySelector('[data-a=rewarded]'));
const clickAgain = async p => { await p.evaluate(() => [...document.querySelectorAll('.btn.primary')].find(x => /Again/.test(x.textContent)).click()); await p.clock.runFor(800); };

// 1. Basic Launch (ads disabled): no rewarded offer before any ad has played; the failed midgame (adsDisabled)
//    turns ads off for the session, so the offer never appears and no more ads are requested.
{
  const p = await open({ device: 'desktop', plan: { midgame: 'adsDisabled', rewarded: 'adsDisabled' } });
  ok(await endlessOver(p), 'basic: endless run ends on the game-over card');
  ok(!(await hasRewarded(p)), 'basic: no "Continue (watch ad)" before any ad has played');
  await p.clock.fastForward(61000);
  await clearAndNext(p);
  ok((await p.evaluate(() => window.__adCalls.join())) === 'midgame', 'basic: the level break requests one midgame');
  ok(await p.evaluate(() => window.__game.scene === 'game'), 'basic: play continues after adsDisabled');
  ok(await endlessOver(p), 'basic: second endless run ends');
  ok(!(await hasRewarded(p)), 'basic: still no rewarded offer after adsDisabled');
  await p.clock.fastForward(61000);
  await clickAgain(p);
  await p.clock.fastForward(61000); await clearAndNext(p, 12);
  ok((await p.evaluate(() => window.__adCalls.length)) === 1, 'basic: no further ad requests once ads are off for the session');
  ok(p.errs.length === 0, 'basic: no page errors ' + p.errs.join(' | '));
  await p.context().close();
}
// 1b. Rewarded offer cap: not offered again within 3 minutes, offered again after.
{
  const p = await open({ device: 'desktop', plan: { midgame: 'play', rewarded: 'play' } });
  await p.clock.fastForward(61000); await clearAndNext(p);
  ok(await endlessOver(p) && await hasRewarded(p), 'cap: first run offers rewarded');
  await clickAgain(p);
  ok(await endlessOver(p) && !(await hasRewarded(p)), 'cap: next run within 3 min does not');
  await p.clock.fastForward(181000); await clickAgain(p);
  ok(await endlessOver(p) && await hasRewarded(p), 'cap: offered again after 3 min');
  await p.context().close();
}
// 2. Adblock behaves the same as adsDisabled.
{
  const p = await open({ device: 'desktop', plan: { midgame: 'adblock', rewarded: 'adblock' } });
  await p.clock.fastForward(61000); await clearAndNext(p);
  ok(await endlessOver(p), 'adblock: endless run ends');
  ok(!(await hasRewarded(p)), 'adblock: no rewarded offer');
  await p.context().close();
}
// 3. Full Launch: after a midgame has played the offer shows; a watched rewarded ad revives once; the card that
//    offers rewarded does not request a midgame on "Again".
{
  const p = await open({ device: 'desktop', plan: { midgame: 'play', rewarded: 'play' } });
  await p.clock.fastForward(61000); await clearAndNext(p);
  ok((await p.evaluate(() => window.__adCalls.join())) === 'midgame', 'full: midgame played at the level break');
  ok(await endlessOver(p), 'full: endless run ends');
  ok(await hasRewarded(p), 'full: "Continue (watch ad)" shows once an ad has played');
  await p.clock.fastForward(61000);
  const n0 = await p.evaluate(() => window.__adCalls.length);
  await clickAgain(p);
  ok((await p.evaluate(() => window.__adCalls.length)) === n0, 'full: "Again" on a card offering rewarded requests no midgame');
  await p.clock.fastForward(181000); // the rewarded offer is capped to once per 3 minutes
  ok(await endlessOver(p), 'full: next endless run ends');
  await p.evaluate(() => document.querySelector('[data-a=rewarded]').click()); await p.clock.runFor(800);
  ok((await p.evaluate(() => window.__adCalls.at(-1))) === 'rewarded' && await p.evaluate(() => window.__game.scene === 'game'), 'full: a watched rewarded ad revives the run');
  ok(await p.evaluate(() => { const g = window.__game; g.st.mode = 'fly'; g.st.x = 5000; g.st.y = 5000; g.st.vx = 900; g.st.vy = 900; g.st.ft = 0.5; return true; }) && (await p.clock.runFor(1500), true) && !(await hasRewarded(p)), 'full: no second offer in the same run');
  ok(p.errs.length === 0, 'full: no page errors ' + p.errs.join(' | '));
  await p.context().close();
}
// 4. adError on the rewarded request (e.g. unfilled): nothing is paid, the button is replaced by "No ad right now".
{
  const p = await open({ device: 'desktop', plan: { midgame: 'play', rewarded: 'unfilled' } });
  await p.clock.fastForward(61000); await clearAndNext(p);
  ok(await endlessOver(p), 'error: endless run ends');
  await p.evaluate(() => document.querySelector('[data-a=rewarded]').click()); await p.clock.runFor(800);
  ok(await p.evaluate(() => window.__game.scene === 'over'), 'error: no revive on adError');
  ok(!(await hasRewarded(p)) && await p.evaluate(() => document.querySelector('[data-a=noad]')?.textContent === 'No ad right now'), 'error: button removed, "No ad right now" shown');
  await p.context().close();
}
// 4b. Second input while a midgame is requested or playing (gate 3): request 1 s, ad 1.5 s. Nothing may start play
//     until the ad finishes; exactly one request per break.
const prepClear = async (p, L) => {
  await p.evaluate(L => { const g = window.__game; g.startLevel(L - 1); const waits = g.lv.route; let hop = 0, arrive = 0, was = true;
    g.onStep = st => { if (st.mode === 'orbit' && !was) arrive = st.t; was = st.mode === 'orbit';
      if (st.mode === 'orbit' && hop < waits.length && Math.round((st.t - arrive) * 120) >= waits[hop]) { hop++; g.press(); } }; }, L);
  for (let i = 0; i < 400 && !(await p.evaluate(() => window.__game.scene === 'clear')); i++) await p.clock.runFor(100);
  await p.evaluate(() => { window.__game.onStep = null; }); await p.clock.runFor(1000);
};
for (const [name, act] of [
  ['double-click Next', async p => { const nx = () => p.evaluate(() => [...document.querySelectorAll('.btn.primary')].find(x => /Next/.test(x.textContent))?.click()); await nx(); await p.clock.runFor(150); await nx(); }],
  ['double-tap clear overlay', async p => { await p.mouse.click(20, 520); await p.clock.runFor(150); await p.mouse.click(20, 520); }],
  ['Space then Space during request', async p => { await p.keyboard.press('Space'); await p.clock.runFor(400); await p.keyboard.press('Space'); await p.clock.runFor(300); await p.mouse.click(20, 520); }],
]) {
  const p = await open({ device: 'desktop', plan: { midgame: 'play' }, delay: { start: 1000, dur: 1500 } });
  await p.clock.fastForward(61000); await prepClear(p, 10);
  const lv0 = await p.evaluate(() => window.__game.lv.name);
  await act(p);
  const mid = []; for (let t = 0; t < 4000; t += 100) { await p.clock.runFor(100); const [sc, ended] = await p.evaluate(() => [window.__game.scene, window.__adLog.some(x => x.startsWith('end'))]); if (ended) break; mid.push(sc); }
  await p.clock.runFor(1200);
  const r = await p.evaluate(() => ({ calls: window.__adCalls.length, log: window.__adLog, scene: window.__game.scene, lv: window.__game.lv.name }));
  ok(r.calls === 1 && mid.every(s => s === 'clear') && r.log.join() === 'start:clear,end:clear' && r.scene === 'game' && r.lv !== lv0,
    `double input (${name}): stays on the card until the ad ends, 1 request, then next level ${JSON.stringify(r)} ${mid.join('/')}`);
  ok(p.errs.length === 0, `double input (${name}): no page errors`);
  await p.context().close();
}
{
  const p = await open({ device: 'desktop', plan: { midgame: 'play' }, delay: { start: 1000, dur: 1500 } });
  // rewarded offer not shown (no ad played yet), so "Again" takes a midgame break
  ok(await endlessOver(p) && !(await hasRewarded(p)), 'double input (Again): card without rewarded offer');
  await p.clock.fastForward(61000);
  const ag = () => p.evaluate(() => [...document.querySelectorAll('.btn.primary')].find(x => /Again/.test(x.textContent))?.click());
  await ag(); await p.clock.runFor(150); await ag(); await p.keyboard.press('Space');
  const mid = []; for (let t = 0; t < 4000; t += 100) { await p.clock.runFor(100); const [sc, ended] = await p.evaluate(() => [window.__game.scene, window.__adLog.some(x => x.startsWith('end'))]); if (ended) break; mid.push(sc); }
  await p.clock.runFor(1200);
  const r = await p.evaluate(() => ({ calls: window.__adCalls.length, log: window.__adLog, scene: window.__game.scene }));
  ok(r.calls === 1 && mid.every(s => s === 'over') && r.log.join() === 'start:over,end:over' && r.scene === 'game',
    `double input (Again + Space): stays on the card until the ad ends, 1 request ${JSON.stringify(r)} ${mid.join('/')}`);
  await p.context().close();
}
// 5. Tutorial text follows the SDK device type (1-1 on a fresh save).
for (const [device, want] of [['desktop', 'Click when dots reach the flag'], ['mobile', 'Tap when dots reach the flag'], ['tablet', 'Tap when dots reach the flag']]) {
  const p = await open({ device, plan: {}, fresh: true });
  await p.clock.runFor(3000);
  const t = await p.evaluate(() => [...window.__texts].filter(x => /reach the flag/.test(x)));
  ok(t.length === 1 && t[0] === want, `tutorial (${device}): "${t.join('|')}"`);
  await p.context().close();
}
await b.close();
console.log(fails.length ? `${fails.length} FAILED` : 'sdk OK');
process.exit(fails.length ? 1 : 0);
