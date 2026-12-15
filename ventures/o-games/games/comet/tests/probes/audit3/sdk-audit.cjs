// Auditor gate-3 stub-SDK test (independent of the builder's tests/sdk.mjs). Usage: node sdk-audit.cjs dist/index.html
// Stub: ad outcome per type from window.__plan; adStarted after START ms, adFinished DUR ms later. performance.now offset so the
// waits 61 s after load so the game's 60 s ad spacing is passed. Logs every SDK call with the scene at call time.
const { chromium } = require('playwright');
const file = process.argv[2]; const R = []; const ok = (c, m) => { R.push((c ? 'PASS ' : 'FAIL ') + m); };
const init = ({ device, plan, START = 30, DUR = 400 }) => {
  
  window.__plan = plan; window.__log = []; window.__texts = new Set();
  const ft = CanvasRenderingContext2D.prototype.fillText; CanvasRenderingContext2D.prototype.fillText = function (t, ...a) { window.__texts.add(String(t)); return ft.call(this, t, ...a); };
  const L = (n, x) => window.__log.push([n, x, window.__game && window.__game.scene, +performance.now().toFixed(0)]);
  const store = {}; const lv = {}; for (let i = 1; i < 120; i++) lv[i] = { done: true, stars: [false, false, false], best: 100, tries: 1 };
  store['ogames.comet.v1'] = JSON.stringify({ v: 1, levels: lv, skin: 'spark', endlessBest: 0, sfx: true, music: true, seenTut: true, lastLevel: 5 });
  window.CrazyGames = { SDK: { environment: 'crazygames', init: async () => {},
    game: { loadingStart() { L('loadingStart'); }, loadingStop() { L('loadingStop'); }, gameplayStart() { L('gameplayStart'); }, gameplayStop() { L('gameplayStop'); }, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: device }, locale: 'en-US' } },
    data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (type, cb) => { const r = (window.__plan[type] || ['unfilled']); const o = r.length > 1 ? r.shift() : r[0]; L('requestAd', type + ':' + o);
      setTimeout(() => { if (o === 'play') { L('adStarted', type); cb.adStarted && cb.adStarted(); setTimeout(() => { L('adFinished', type); cb.adFinished && cb.adFinished(); }, window.__DUR); } else { L('adError', o); cb.adError && cb.adError({ code: o }); } }, window.__START); } } } };
  window.__START = START; window.__DUR = DUR;
};
(async () => {
  const b = await chromium.launch();
  async function open(opts, vp = { width: 960, height: 540 }, extra = {}) {
    const ctx = await b.newContext({ viewport: vp, ...extra }); const p = await ctx.newPage(); const errs = [];
    p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text()));
    await p.route('**/sdk.crazygames.com/**', r => r.fulfill({ body: '', contentType: 'text/javascript' }));
    await p.addInitScript(init, opts); await p.goto('file://' + file); await p.waitForFunction(() => window.__game && window.__game.scene);
    return { p, errs, ctx };
  }
  const log = p => p.evaluate(() => window.__log);
  const clearLevel = async (p, i = 0) => { await p.evaluate(i => window.__game.startLevel(i), i); await p.waitForTimeout(600);
    await p.waitForTimeout(Math.max(0, 61000 - (await p.evaluate(() => performance.now())))); // game spaces midgames 60 s from page load
    // level 1 is solvable by the tutorial hold: press repeatedly until clear
    for (let k = 0; k < 400 && (await p.evaluate(() => window.__game.scene)) !== 'clear'; k++) { await p.evaluate(() => { const g = window.__game; if (g.scene === 'game' && g.st.mode === 'orbit' && (g.held || g.cue)) g.press(); }); await p.waitForTimeout(25); }
  };
  const dieEndless = async p => { await p.evaluate(() => window.__game.startEndless()); await p.waitForTimeout(500);
    for (let k = 0; k < 600 && (await p.evaluate(() => window.__game.scene)) !== 'over'; k++) { await p.evaluate(() => window.__game.press()); await p.waitForTimeout(40); } };
  const btnText = p => p.evaluate(() => [...document.querySelectorAll('#ui button, #ui .sub')].map(e => e.textContent.trim()));

  // A. Full launch: first midgame plays at a level break; ads mute audio only on adStarted; next level starts only after adFinished
  { const { p, errs } = await open({ device: 'desktop', plan: { midgame: ['play'], rewarded: ['play'] }, START: 300, DUR: 1500 });
    await clearLevel(p, 0); ok((await p.evaluate(() => window.__game.scene)) === 'clear', 'A clear card reached on 1-1');
    await p.waitForTimeout(500);
    await p.click('text=Next'); await p.waitForTimeout(100);
    // try to progress while ad is requested (before adStarted) and while playing: click Next again, overlay, Space
    await p.keyboard.press('Space'); await p.click('text=Next').catch(() => {}); await p.waitForTimeout(100);
    const s1 = await p.evaluate(() => ({ scene: window.__game.scene, lv: window.__game.lv.name }));
    await p.waitForTimeout(500); await p.keyboard.press('Space');
    const s2 = await p.evaluate(() => ({ scene: window.__game.scene, lv: window.__game.lv.name }));
    await p.waitForTimeout(2000);
    const L1 = await log(p);
    const req = L1.filter(x => x[0] === 'requestAd'); const fin = L1.find(x => x[0] === 'adFinished');
    ok(req.length === 1, 'A exactly one midgame request for one break (got ' + req.length + ')');
    ok(s1.scene === 'clear' && s2.scene === 'clear', `A cannot progress while midgame requested/playing (scene after extra clicks: ${s1.scene}/${s2.scene}, level ${s1.lv}/${s2.lv})`);
    ok(req.every(x => x[2] !== 'game'), 'A midgame never requested during gameplay (scene ' + req.map(x => x[2]) + ')');
    // B. rewarded offer now shows on the endless card
    await dieEndless(p); let t = await btnText(p); ok(t.some(x => /watch ad/.test(x)), 'B rewarded offer shown after an ad has played: ' + JSON.stringify(t));
    const before = (await log(p)).length;
    await p.click('text=Continue (watch ad)'); await p.click('text=Continue (watch ad)', { timeout: 300 }).catch(() => {});
    await p.waitForTimeout(150); const midScene = await p.evaluate(() => window.__game.scene);
    await p.waitForTimeout(2200);
    const L2 = (await log(p)).slice(before); ok(L2.filter(x => x[0] === 'requestAd').length === 1, 'B one rewarded request on double click');
    ok(midScene === 'over', 'B no revive before adFinished (scene during ad ' + midScene + ')');
    ok((await p.evaluate(() => window.__game.scene)) === 'game', 'B revived after adFinished');
    // die again in the same run: no second offer; Again triggers no midgame within 60 s
    for (let k = 0; k < 600 && (await p.evaluate(() => window.__game.scene)) !== 'over'; k++) { await p.evaluate(() => window.__game.press()); await p.waitForTimeout(40); }
    t = await btnText(p); ok(!t.some(x => /watch ad/.test(x)), 'B no second rewarded offer in the same run: ' + JSON.stringify(t));
    // new run, after 3+ minutes: offer shows on the card; Again on that card must not request a midgame
    await dieEndless(p); t = await btnText(p);
    const n0 = (await log(p)).length; ok(t.some(x => /watch ad/.test(x)), 'B offer again on next run death (frequency: every run) ' + JSON.stringify(t));
    await p.click('text=Again'); await p.waitForTimeout(600); const L3 = (await log(p)).slice(n0);
    ok(!L3.some(x => x[0] === 'requestAd'), 'B no midgame on Again from a card that offered rewarded');
    ok(errs.length === 0, 'A/B console errors: ' + JSON.stringify(errs));
    const gs = (await log(p)).filter(x => /gameplay|ad/.test(x[0])).map(x => x[0] + (x[1] ? ':' + x[1] : '') + '@' + x[2]);
    R.push('   A/B sequence: ' + gs.join(' '));
    // gameplayStart must not be called between adStarted and adFinished
    let inAd = false, bad = 0; for (const x of await log(p)) { if (x[0] === 'adStarted') inAd = true; if (x[0] === 'adFinished' || x[0] === 'adError') inAd = false; if (inAd && x[0] === 'gameplayStart') bad++; }
    ok(bad === 0, 'A/B no gameplayStart while an ad plays');
  }
  // C. rewarded adError (unfilled) -> No ad right now, no revive, no dead button
  { const { p } = await open({ device: 'desktop', plan: { midgame: ['play'], rewarded: ['unfilled'] } });
    await clearLevel(p, 0); await p.waitForTimeout(500); await p.click('text=Next'); await p.waitForTimeout(1200);
    await dieEndless(p); await p.click('text=Continue (watch ad)'); await p.waitForTimeout(400);
    const t = await btnText(p); ok(t.includes('No ad right now') && !t.some(x => /watch ad/.test(x)), 'C unfilled -> "No ad right now": ' + JSON.stringify(t));
    ok((await p.evaluate(() => window.__game.scene)) === 'over', 'C no revive on adError');
  }
  // D. Basic Launch (adsDisabled) and E. adblock: no rewarded offer ever, one request then none
  for (const code of ['adsDisabled', 'adblock']) { const { p, errs } = await open({ device: 'desktop', plan: { midgame: [code], rewarded: [code] } });
    await clearLevel(p, 0); await p.waitForTimeout(500); await p.click('text=Next'); await p.waitForTimeout(600);
    const sc = await p.evaluate(() => ({ s: window.__game.scene, l: window.__game.lv.name }));
    ok(sc.s === 'game', `${code}: game continues after adError (${JSON.stringify(sc)})`);
    await dieEndless(p); const t = await btnText(p); ok(!t.some(x => /watch ad/.test(x)), `${code}: no rewarded offer ` + JSON.stringify(t));
    await p.click('text=Again'); await p.waitForTimeout(500);
    const req = (await log(p)).filter(x => x[0] === 'requestAd'); ok(req.length === 1, `${code}: no further ad requests after the error (requests ${req.length})`);
    ok(errs.length === 0, `${code}: console errors ` + JSON.stringify(errs)); }
  // F. adCooldown on midgame: game continues; rewarded still not offered (no ad has played)
  { const { p } = await open({ device: 'desktop', plan: { midgame: ['adCooldown'], rewarded: ['play'] } });
    await clearLevel(p, 0); await p.waitForTimeout(500); await p.click('text=Next'); await p.waitForTimeout(600);
    ok((await p.evaluate(() => window.__game.scene)) === 'game', 'F adCooldown: game continues');
    await dieEndless(p); const t = await btnText(p); ok(!t.some(x => /watch ad/.test(x)), 'F no rewarded offer before any ad has played ' + JSON.stringify(t)); }
  // G. tutorial text by device type (fresh 1-1 with tutorial)
  for (const [device, vp, extra, want] of [['desktop', { width: 960, height: 540 }, {}, 'Click when dots reach the flag'], ['mobile', { width: 390, height: 844 }, { hasTouch: true, isMobile: true }, 'Tap when dots reach the flag'], ['tablet', { width: 1024, height: 768 }, { hasTouch: true }, 'Tap when dots reach the flag']]) {
    const { p } = await open({ device, plan: {} }, vp, extra); await p.evaluate(() => window.__game.startLevel(0)); await p.waitForTimeout(2500);
    const tx = await p.evaluate(() => [...window.__texts].filter(t => /when dots|TAP|Click/i.test(t)));
    ok(tx.includes(want) && !tx.some(t => /when dots/.test(t) && t !== want), `G ${device}: ${JSON.stringify(tx)}`); }
  console.log(R.join('\n')); await b.close();
})();
