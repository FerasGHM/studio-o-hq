// Auditor gate-4 delta: independent stub-SDK test of every exit from every card that can trigger a midgame.
// Usage: node break-exits.cjs path/to/dist/index.html
// Cards that can request a midgame: the level-clear card (Next / Finish, overlay tap, Space/Enter/ArrowUp/W, touch tap)
// and the endless game-over card when it shows no rewarded offer (Again). For each first input, a barrage of every
// other input is fired while the ad is requested (before adStarted) and while it plays. Outcomes: play, unfilled,
// adCooldown, adsDisabled, adblock (adError arrives after START ms).
// Harness: performance.now is offset (+61 s, adjustable via window.__off) so the game's own 60 s spacing is passed
// without waiting (rAF timestamps get the same offset so frame dt is unchanged); the stub request takes START=1000 ms and a played ad lasts DUR=1500 ms.
const { chromium } = require('playwright');
const file = process.argv[2]; const R = []; let fails = 0;
const ok = (c, m) => { if (!c) fails++; R.push((c ? 'PASS ' : 'FAIL ') + m); };
const init = ({ plan, START, DUR, device }) => {
  const pn = performance.now.bind(performance); window.__off = 61000; performance.now = () => pn() + window.__off;
  const raf = window.requestAnimationFrame.bind(window); window.requestAnimationFrame = f => raf(t => f(t + window.__off)); // keep rAF time on the same clock
  window.__plan = plan; window.__log = [];
  const G = () => window.__game;
  const L = (n, x) => window.__log.push([n, x || '', G() && G().scene, G() && G().lv && G().lv.name, Math.round(pn())]);
  const store = {}; const lv = {}; for (let i = 1; i < 120; i++) lv[i] = { done: true, stars: [false, false, false], best: 100, tries: 1 };
  store['ogames.comet.v1'] = JSON.stringify({ v: 1, levels: lv, skin: 'spark', endlessBest: 0, sfx: false, music: false, lastLevel: 0 });
  window.CrazyGames = { SDK: { environment: 'crazygames', init: async () => {},
    game: { loadingStart() {}, loadingStop() {}, gameplayStart() { L('gameplayStart'); }, gameplayStop() { L('gameplayStop'); }, happytime() {}, settings: {}, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: device } } }, data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (type, cb) => { const r = window.__plan[type] || ['unfilled']; const o = r.length > 1 ? r.shift() : r[0]; L('requestAd', type + ':' + o);
      setTimeout(() => { if (o === 'play') { L('adStarted', type); cb.adStarted(); setTimeout(() => { L('adFinished', type); cb.adFinished(); }, DUR); }
                         else { L('adError', o); cb.adError({ code: o }); } }, START); } } } };
};
const START = 1000, DUR = 1500;
(async () => {
  const b = await chromium.launch();
  async function open(plan, touch = false) {
    const ctx = await b.newContext(touch ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 960, height: 540 } });
    const p = await ctx.newPage(); const errs = [];
    p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text()));
    await p.route('**/sdk.crazygames.com/**', r => r.fulfill({ body: '', contentType: 'text/javascript' }));
    await p.addInitScript(init, { plan, START, DUR, device: touch ? 'mobile' : 'desktop' });
    await p.goto('file://' + file); await p.waitForFunction(() => window.__game && window.__game.scene);
    return { p, ctx, errs };
  }
  const scene = p => p.evaluate(() => ({ s: window.__game.scene, l: window.__game.lv && window.__game.lv.name, m: window.__game.st && window.__game.st.mode }));
  const toClear = async (p, i) => {
    await p.evaluate(i => window.__game.startLevel(i), i); await p.waitForTimeout(400);
    if (i === 0) { for (let k = 0; k < 400 && (await scene(p)).s !== 'clear'; k++) { await p.evaluate(() => { const g = window.__game; if (g.scene === 'game' && g.st.mode === 'orbit' && g.held) g.press(); }); await p.waitForTimeout(25); } }
    else { // harness shortcut for the last level: launch, then put the goal ring just ahead of the comet so it is caught
      await p.evaluate(() => window.__game.press()); await p.waitForTimeout(30);
      await p.evaluate(() => { const g = window.__game, st = g.st, lv = g.lv; const gi = lv.planets.findIndex(q => q.goal); const q = lv.planets[gi];
        const v = Math.hypot(st.vx, st.vy) || 1; delete q.path; q.x = st.x + st.vx / v * (q.o + 4); q.y = st.y + st.vy / v * (q.o + 4); });
      for (let k = 0; k < 100 && (await scene(p)).s !== 'clear'; k++) await p.waitForTimeout(25);
    }
    await p.waitForTimeout(600); // clearT > 0.35
  };
  const toOver = async p => { await p.evaluate(() => window.__game.startEndless()); await p.waitForTimeout(400);
    for (let k = 0; k < 600 && (await scene(p)).s !== 'over'; k++) { await p.evaluate(() => window.__game.press()); await p.waitForTimeout(40); }
    await p.waitForTimeout(300); };
  const overlayClick = async (p, touch) => { if (touch) await p.touchscreen.tap(20, 60); else await p.mouse.click(20, 60); };
  const clickBtn = (p, sel) => p.evaluate(sel => { const e = [...document.querySelectorAll('#ui button')].find(x => x.textContent.trim() === sel || x.getAttribute('aria-label') === sel); if (e) { e.click(); return true; } return false; }, sel);
  // the barrage: every other way off the card
  async function barrage(p, touch, card) {
    const main = card === 'clear' ? (await p.evaluate(() => [...document.querySelectorAll('#ui button')].some(b => b.textContent.trim() === 'Finish')) ? 'Finish' : 'Next') : 'Again';
    await clickBtn(p, main); await overlayClick(p, touch);
    for (const k of ['Space', 'Enter', 'ArrowUp', 'KeyW', 'KeyR', 'KeyP']) await p.keyboard.press(k);
    await clickBtn(p, 'Replay'); await clickBtn(p, 'Levels');
    await p.evaluate(() => { window.dispatchEvent(new Event('blur')); document.querySelector('canvas').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true })); });
  }
  const firstInputs = {
    clear: [['Next button', p => clickBtn(p, 'Next')], ['overlay click', p => overlayClick(p, false)], ['Space', p => p.keyboard.press('Space')], ['Enter', p => p.keyboard.press('Enter')], ['ArrowUp', p => p.keyboard.press('ArrowUp')], ['KeyW', p => p.keyboard.press('KeyW')]],
  };
  async function runCase(name, plan, card, first, opts = {}) {
    const { p, ctx, errs } = await open(plan, opts.touch);
    if (card === 'clear') await toClear(p, opts.level || 0); else await toOver(p);
    const at = await scene(p); const n0 = (await p.evaluate(() => window.__log.length));
    if (at.s !== card) { ok(false, `${name}: card not reached (${JSON.stringify(at)})`); await ctx.close(); return; }
    const offerShown = await p.evaluate(() => [...document.querySelectorAll('#ui button')].some(b => /watch ad/.test(b.textContent)));
    await first(p);
    await p.waitForTimeout(120); await barrage(p, opts.touch, card); const s1 = await scene(p);     // during request
    const playing = plan.midgame[0] === 'play';
    await p.waitForTimeout(START + 200); if (playing) await barrage(p, opts.touch, card); const s2 = await scene(p); // during ad (or just after error)
    await p.waitForTimeout(playing ? DUR + 900 : 900);
    const s3 = await scene(p);
    const L = (await p.evaluate(() => window.__log)).slice(n0);
    const req = L.filter(x => x[0] === 'requestAd');
    const iEnd = L.findIndex(x => x[0] === 'adFinished' || x[0] === 'adError');
    const beforeEnd = iEnd < 0 ? L : L.slice(0, iEnd);
    let inAd = false, gsDuringAd = 0; for (const x of L) { if (x[0] === 'adStarted') inAd = true; if (x[0] === 'adFinished' || x[0] === 'adError') inAd = false; if (inAd && x[0] === 'gameplayStart') gsDuringAd++; }
    const sceneAtStart = L.filter(x => x[0] === 'adStarted').map(x => x[2] + '/' + x[3]);
    const dest = card === 'clear' ? (opts.level ? 'map' : 'game') : 'game';
    const expectLv = card === 'clear' && !opts.level ? 'Two Step' : null;
    const line = `${name} [${plan.midgame[0]}]`;
    if (opts.expectNoAd) {
      ok(req.length === 0 && !offerShown === false, `${line}: offer shown and no midgame requested (requests ${req.length}, offer ${offerShown})`);
    } else {
      ok(req.length === 1, `${line}: exactly 1 requestAd (got ${req.length})`);
      ok(s1.s === card && (!playing || s2.s === card), `${line}: stays on card until adFinished/adError (during request: ${s1.s}/${s1.l}; ${playing ? 'during ad' : 'after error'}: ${s2.s}/${s2.l})`);
      ok(!beforeEnd.some(x => x[0] === 'gameplayStart') && gsDuringAd === 0, `${line}: no gameplayStart before the ad ends`);
      if (playing) ok(sceneAtStart.every(x => x.startsWith(card + '/')), `${line}: adStarted while on card (${sceneAtStart})`);
      ok(s3.s === dest && (!expectLv || s3.l === expectLv), `${line}: proceeds once after the break to ${dest}${expectLv ? ' ' + expectLv : ''} (got ${s3.s}/${s3.l})`);
    }
    ok(errs.length === 0, `${line}: 0 console errors ${errs.length ? JSON.stringify(errs) : ''}`);
    R.push('   log: ' + L.filter(x => /ad|gameplayStart/.test(x[0])).map(x => `${x[0]}${x[1] ? ':' + x[1] : ''}@${x[2]}/${x[3]}`).join(' '));
    await ctx.close();
  }
  const outcomes = ['play', 'unfilled', 'adCooldown', 'adsDisabled', 'adblock'];
  // 1. clear card, every first input, ad plays
  for (const [n, f] of firstInputs.clear) await runCase('clear 1-1 / ' + n, { midgame: ['play'] }, 'clear', f);
  // 2. clear card, double-click Next and double overlay tap, every adError outcome
  for (const o of outcomes.slice(1)) {
    await runCase('clear 1-1 / double-click Next', { midgame: [o] }, 'clear', async p => { await clickBtn(p, 'Next'); await p.waitForTimeout(150); await clickBtn(p, 'Next'); });
    await runCase('clear 1-1 / Space+click', { midgame: [o] }, 'clear', async p => { await p.keyboard.press('Space'); await p.waitForTimeout(80); await overlayClick(p, false); });
  }
  // 3. touch: double tap on the clear overlay (mobile viewport, touch events)
  for (const o of ['play', 'unfilled']) await runCase('clear 1-1 / touch double tap overlay', { midgame: [o] }, 'clear', async p => { await p.touchscreen.tap(20, 60); await p.waitForTimeout(120); await p.touchscreen.tap(20, 60); }, { touch: true });
  // 4. last level: Finish (goes to map after the break)
  for (const o of ['play', 'unfilled']) await runCase('clear 3-21 / double-click Finish', { midgame: [o] }, 'clear', async p => { await clickBtn(p, 'Finish'); await p.waitForTimeout(150); await clickBtn(p, 'Finish'); }, { level: 85 });
  // 5. endless over card with no offer (no ad has played yet): Again, all outcomes
  for (const o of outcomes) await runCase('endless over / double-click Again', { midgame: [o], rewarded: ['play'] }, 'over', async p => { await clickBtn(p, 'Again'); await p.waitForTimeout(150); await clickBtn(p, 'Again'); });
  // 6. rewarded cap: once per 3 minutes. After a played midgame: first death offers; second death within 180 s does not and
  //    Again then asks for a midgame only if the 60 s spacing allows; after +181 s the offer returns.
  { const { p, ctx, errs } = await open({ midgame: ['play'], rewarded: ['play'] });
    await toClear(p, 0); await clickBtn(p, 'Next'); await p.waitForTimeout(START + DUR + 600);
    const offer = async () => p.evaluate(() => [...document.querySelectorAll('#ui button')].some(b => /watch ad/.test(b.textContent)));
    await toOver(p); const o1 = await offer();
    let n0 = await p.evaluate(() => window.__log.length); await clickBtn(p, 'Again'); await p.waitForTimeout(400);
    let req = (await p.evaluate(() => window.__log)).slice(n0).filter(x => x[0] === 'requestAd');
    ok(o1 && req.length === 0, `cap: first death after a played ad offers rewarded (${o1}); Again on that card requests no midgame (${req.length})`);
    await p.evaluate(() => { window.__off += 30000; }); await toOver(p); const o2 = await offer();
    ok(!o2, `cap: death 30+ s later in a new run shows no offer (${o2})`);
    await p.evaluate(() => { window.__off += 181000; }); await toOver(p); const o3 = await offer();
    ok(o3, `cap: offer returns after 3 min (${o3})`);
    ok(errs.length === 0, 'cap: 0 console errors');
    await ctx.close(); }
  // 7. offer card: Again goes straight to a run, no ad (rewarded never forced)
  console.log(R.join('\n')); console.log(fails ? `RESULT ${fails} FAIL` : 'RESULT ALL PASS'); await b.close();
})();
