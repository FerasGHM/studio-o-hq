// Auditor gate 8 (delta): screenshots of the result card right after a watched rewarded ad ("+$X added") and after an
// unfilled one ("No ad now. Try later."), at 1280x720, 390x844 and 844x390. Also reports whether the toast box
// overlaps the card's buttons and whether it is fully on screen. node auditor-toast-shots.cjs <douse dir> <shots dir>
const { chromium } = require('playwright');
const [G, S] = process.argv.slice(2);
function stub(plan) {
  window.__plan = plan;
  window.CrazyGames = { SDK: { environment: 'crazygames', init: async () => {},
    game: { loadingStart() {}, loadingStop() {}, gameplayStart() {}, gameplayStop() {}, happytime() {}, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: 'desktop' } } }, data: { getItem: () => null, setItem() {} },
    ad: { requestAd(t, cb) { const r = t === 'midgame' ? 'play' : window.__plan; setTimeout(() => { if (r === 'play') { cb.adStarted(); setTimeout(() => cb.adFinished(), 50); } else cb.adError({ code: r }); }, 20); } } } };
}
(async () => {
  const b = await chromium.launch(); let bad = 0;
  for (const [w, h, touch] of [[1280, 720, 0], [390, 844, 1], [844, 390, 1]]) for (const plan of ['play', 'unfilled']) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: touch ? 2 : 1, hasTouch: !!touch, isMobile: !!touch });
    const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.route('**/sdk.crazygames.com/**', r => r.abort()); await p.addInitScript(stub, plan); await p.clock.install();
    await p.goto('file://' + G + '/dist/index.html?e2e');
    for (let i = 0; i < 300 && !(await p.evaluate(() => window.__game && window.__game.scene === 'game')); i++) await p.clock.runFor(50);
    await p.evaluate(() => window.__game.finish()); await p.clock.runFor(1200);
    await p.clock.fastForward(185000); await p.click('[data-a=retry]'); await p.clock.runFor(1500);
    await p.evaluate(() => window.__game.finish()); await p.clock.runFor(1200);
    await p.click('[data-a=double]'); await p.clock.runFor(500);
    const r = await p.evaluate(() => { const t = document.querySelector('.toast.on'); if (!t) return null; const a = t.getBoundingClientRect();
      const hit = [...document.querySelectorAll('.card button')].filter(x => { const c = x.getBoundingClientRect(); return !(c.right < a.left || c.left > a.right || c.bottom < a.top || c.top > a.bottom); }).map(x => x.dataset.a || x.className);
      return { text: t.textContent, box: [a.left, a.top, a.right, a.bottom].map(Math.round), onscreen: a.left >= 0 && a.top >= 0 && a.right <= innerWidth && a.bottom <= innerHeight, overlapsButtons: hit }; });
    const f = `${S}/toast-${plan}-${w}x${h}.png`; await p.screenshot({ path: f });
    const okk = r && r.onscreen && r.overlapsButtons.length === 0 && errs.length === 0; if (!okk) bad++;
    console.log(`${w}x${h} ${plan}: ${JSON.stringify(r)} errors ${JSON.stringify(errs)} -> ${okk ? 'OK' : 'CHECK'} (${f.split('/').pop()})`);
    await ctx.close();
  }
  await b.close(); console.log(bad ? `${bad} to check` : 'ALL OK');
})();
