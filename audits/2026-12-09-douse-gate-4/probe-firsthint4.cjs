// Auditor probe (gate 4; gate-3 probe-firsthint.cjs polling for 11 s, shots at 3, 5, 7.5, 9 s): first visit to 1-1 — poll every 100 ms for the "Hold ... to spray" hand hint, the toast and
// the HUD element identity; screenshots at 1, 2, 3, 5 s. node probe-firsthint.cjs <gameDir> <shotDir> <w> <h> <touch> [query]
const { chromium } = require('playwright');
const [dir, out, W, H, T, Q = '?e2e'] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: +W, height: +H }, deviceScaleFactor: +T ? 2 : 1, hasTouch: !!+T, isMobile: !!+T });
  const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + dir + '/dist/index.html' + Q);
  const t0 = Date.now(); const log = []; let last = '';
  await p.waitForFunction(() => document.querySelector('.hud'), null, { timeout: 15000 });
  const shots = [3000, 5000, 7500, 9000];
  while (Date.now() - t0 < 11000) {
    const s = await p.evaluate(() => { const h = document.querySelectorAll('.hint'); const g = window.__game; return `scene=${g ? g.scene : '?'} simT=${g && g.S ? g.S.t.toFixed(1) : '-'} truckTo=${g && g.S ? g.S.truck.to : '-'} hints=${h.length} hands=${document.querySelectorAll('.hint .hand').length} text="${[...h].map(e => e.textContent).join('|')}" toast="${document.querySelector('.toast.on')?.textContent || ''}"`; });
    if (s.replace(/simT=\S+ /, '') !== last) { log.push(`${((Date.now() - t0) / 1000).toFixed(1)}s ${s}`); last = s.replace(/simT=\S+ /, ''); }
    if (shots.length && Date.now() - t0 >= shots[0]) { await p.screenshot({ path: `${out}/firstvisit-${W}x${H}-${shots.shift()}ms.png` }); }
    await p.waitForTimeout(100);
  }
  console.log(`${W}x${H} touch=${T} ${Q}\n` + log.join('\n') + '\nerrors ' + JSON.stringify(errs));
  await b.close();
})();
