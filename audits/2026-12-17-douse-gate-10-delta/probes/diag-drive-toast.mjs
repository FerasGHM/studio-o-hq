// Diagnose the builder's buttons.mjs "hud [Drive right] toast clears" FAIL: same setup (today's daily, real time),
// click Drive right, then log every toast text/on change for 6 s. node diag-drive-toast.mjs <gameDir> [desktop|mobile] [runs] [YYYY-MM-DD: run on that day's daily (fake clock, flowing)]
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const dir = process.argv[2], dev = process.argv[3] || 'desktop', runs = +(process.argv[4] || 3), day = process.argv[5];
const b = await chromium.launch();
for (let r = 0; r < runs; r++) {
  const ctx = await b.newContext(dev === 'mobile' ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
  const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', x => x.abort());
  if (day) await p.clock.install({ time: new Date(day + 'T18:00:00Z') });
  await p.goto('file://' + dir + '/dist/index.html');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
  await p.evaluate(() => window.__game.startDaily()); await p.waitForTimeout(400);
  const info = await p.evaluate(() => ({ name: window.__game.lv.name, spots: window.__game.lv.spots.length }));
  await p.evaluate(() => { window.__tl = []; const t0 = performance.now(); setInterval(() => { const t = document.querySelector('.toast'); const s = t ? (t.classList.contains('on') ? 'ON ' : 'off ') + t.textContent : 'none'; if (s !== window.__last) { window.__last = s; window.__tl.push(Math.round(performance.now() - t0) + 'ms ' + s); } }, 50); });
  await p.locator('#ui .drv[data-d="1"]').click({ force: true });
  await p.waitForTimeout(8000);
  console.log(`run ${r + 1} ${dev} ${day || 'today'} daily "${info.name}" spots ${info.spots}: ` + (await p.evaluate(() => window.__tl)).join(' | ') + (errs.length ? ' ERR ' + errs.join('|') : ' (0 page errors)'));
  await ctx.close();
}
await b.close();
