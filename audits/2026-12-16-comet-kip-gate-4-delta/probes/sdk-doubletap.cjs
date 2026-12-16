// Auditor gate-3: does a second input during a pending midgame start play under the ad? Stub SDK: adStarted after START ms,
// adFinished 1500 ms later. Cases: double-click Next (150 ms apart); tap on the clear overlay twice; Again double-click on the endless card.
const { chromium } = require('playwright'); const file = process.argv[2];
const init = ({ START }) => { window.__log = []; const L = (n, x) => window.__log.push([n, x, window.__game && window.__game.scene, window.__game && window.__game.lv && window.__game.lv.name]);
  const store = {}; const lv = {}; for (let i = 1; i < 120; i++) lv[i] = { done: true, stars: [false, false, false], best: 100, tries: 1 };
  store['ogames.comet.v1'] = JSON.stringify({ v: 1, levels: lv, skin: 'spark', endlessBest: 0, sfx: false, music: false, lastLevel: 0 });
  window.CrazyGames = { SDK: { environment: 'crazygames', init: async () => {}, game: { loadingStart() {}, loadingStop() {}, gameplayStart() { L('gameplayStart'); }, gameplayStop() { L('gameplayStop'); }, happytime() {}, settings: {}, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: 'desktop' } } }, data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (type, cb) => { L('requestAd', type); setTimeout(() => { L('adStarted', type); cb.adStarted(); setTimeout(() => { L('adFinished', type); cb.adFinished(); }, 1500); }, START); } } } };
};
(async () => { const b = await chromium.launch();
  for (const [name, START, act] of [['double-click Next', 800, async p => { await p.click('text=Next'); await p.waitForTimeout(150); await p.click('text=Next').catch(e => 'gone'); }],
                                    ['tap clear overlay twice', 800, async p => { await p.mouse.click(30, 500); await p.waitForTimeout(150); await p.mouse.click(30, 500); }],
                                    ['single click Next only', 800, async p => { await p.click('text=Next'); }]]) {
    const p = await b.newPage({ viewport: { width: 960, height: 540 } }); await p.route('**/sdk.crazygames.com/**', r => r.fulfill({ body: '' }));
    await p.addInitScript(init, { START }); await p.goto('file://' + file); await p.waitForFunction(() => window.__game && window.__game.scene);
    await p.waitForTimeout(Math.max(0, 61000 - await p.evaluate(() => performance.now())));
    await p.evaluate(() => window.__game.startLevel(0)); await p.waitForTimeout(500);
    for (let k = 0; k < 400 && (await p.evaluate(() => window.__game.scene)) !== 'clear'; k++) { await p.evaluate(() => { const g = window.__game; if (g.held) g.press(); }); await p.waitForTimeout(25); }
    await p.waitForTimeout(600); await act(p); await p.waitForTimeout(3000);
    const L = await p.evaluate(() => window.__log.filter(x => /ad/.test(x[0])).map(x => `${x[0]}@${x[2]}/${x[3]}`));
    console.log(name, '->', L.join(' '));
    await p.close(); }
  await b.close(); })();
