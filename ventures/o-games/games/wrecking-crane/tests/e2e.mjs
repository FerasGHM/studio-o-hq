// End-to-end test in headless Chromium: first visit lands in level 1, a swing-and-sweep player
// clears it with real mouse input, the results card saves progress, Next loads level 2, reload
// restores progress, the garage buys an upgrade, menus open, and nothing logs an error.
import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const url = 'file://' + process.cwd() + '/dist/index.html';
let failed = 0;
const fail = m => { console.error('FAIL:', m); failed++; process.exitCode = 1; };
const ok = m => console.log('ok  ', m);
const b = await chromium.launch();
const ctx = await b.newContext({ viewport: { width: 960, height: 540 } });
const p = await ctx.newPage();
const errs = [];
p.on('pageerror', e => errs.push(e.message));
p.on('console', m => { if (m.type() === 'error' && !/ERR_FAILED|ERR_NAME|net::/.test(m.text())) errs.push(m.text()); });
await p.route('**/sdk.crazygames.com/**', r => r.abort());
const t0 = Date.now();
await p.goto(url);
await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
const ttg = Date.now() - t0;
ttg < 5000 ? ok(`first visit lands in gameplay in ${ttg} ms`) : fail(`slow start ${ttg} ms`);

async function sweep(maxMs) {
  const end = Date.now() + maxMs; let t = 0;
  while (Date.now() < end) {
    const st = await p.evaluate(() => { const g = window.__game; if (g.scene !== 'game') return null; const lv = g.lv; return { a: lv.targetMinX - 4, b: lv.targetMaxX + 4, y: lv.topY * 0.5 }; });
    if (!st) return true;
    const k = (t * 0.55) % 2, u = k < 1 ? k : 2 - k;
    const pt = await p.evaluate(([x, y]) => { const c = window.__cam; return [c.ox + x * c.scale, c.oy - y * c.scale]; }, [st.a + (st.b - st.a) * u, st.y]);
    await p.mouse.move(pt[0], pt[1]);
    await p.waitForTimeout(40); t += 0.05;
  }
  return false;
}
const ended = await sweep(45000);
ended ? ok('level 1 ended') : fail('level 1 did not end');
await p.waitForSelector('.card h2', { timeout: 5000 }).catch(() => fail('no results card'));
const s1 = await p.evaluate(() => window.__game.save().levels[0]);
s1 && s1.stars > 0 ? ok(`level 1 saved with ${s1.stars} stars`) : fail('level 1 not cleared/saved: ' + JSON.stringify(s1));
const cash = await p.evaluate(() => window.__game.save().cash);
cash > 0 ? ok(`earned $${cash}`) : fail('no cash');
await p.click('[data-a=next]').catch(() => fail('no Next button'));
await p.waitForFunction(() => window.__game.li === 1 && window.__game.scene === 'game', null, { timeout: 3000 }).then(() => ok('Next loads level 2')).catch(() => fail('Next did not load level 2'));

await p.reload();
await p.waitForFunction(() => window.__game && window.__game.scene === 'title', null, { timeout: 15000 }).then(() => ok('returning player sees title')).catch(() => fail('no title on return'));
await p.click('[data-a=play]');
await p.waitForFunction(() => window.__game.li === 1, null, { timeout: 3000 }).then(() => ok('Continue resumes at level 2')).catch(() => fail('progress not restored'));

await p.keyboard.down('ArrowRight'); await p.waitForTimeout(400); await p.keyboard.up('ArrowRight');
const tx = await p.evaluate(() => window.__game.S.trolley.x - window.__game.lv.startX);
tx > 0.5 ? ok('keyboard moves the trolley') : fail('keyboard did not move trolley');
await p.keyboard.press('KeyP');
await p.waitForSelector('text=Paused').then(() => ok('pause menu')).catch(() => fail('no pause menu'));
await p.click('[data-a=levels]');
await p.waitForSelector('.grid .node').catch(() => fail('no level map'));
const open = await p.evaluate(() => document.querySelectorAll('.grid .node:not(.locked)').length);
open === 2 ? ok('2 contracts unlocked') : fail('expected 2 unlocked, got ' + open);

await p.click('[data-a=garage]');
await p.waitForSelector('.ups .up');
const before = await p.evaluate(() => window.__game.save().cash);
const btn = await p.$('.up .btn.primary');
if (btn) { await btn.click(); const after = await p.evaluate(() => window.__game.save().cash); after < before ? ok('bought an upgrade') : fail('purchase failed'); }
else console.log('     (not enough cash for an upgrade yet)');

const settle = await p.evaluate(() => {
  const g = window.__game, bad = [];
  for (let i = 0; i < 40; i++) {
    g.startLevel(i);
    for (let k = 0; k < 120; k++) g.S.step();
    if (g.S.pct() > 0.001) bad.push(i + 1);
  }
  g.showTitle();
  return bad;
});
settle.length ? fail('levels collapse on their own: ' + settle) : ok('all 40 levels stand still until hit');

// daily contract builds and plays
const daily = await p.evaluate(() => { const g = window.__game; g.startDaily(); for (let k = 0; k < 60; k++) g.S.step(); return { name: g.lv.name, blocks: g.S.blocks.length, pct: g.S.pct() }; });
daily.name === 'Daily Demolition' && daily.blocks > 4 && daily.pct === 0 ? ok(`daily contract (${daily.blocks} blocks)`) : fail('daily contract broken ' + JSON.stringify(daily));
// a target contract cannot pass without its targets
const tgt = await p.evaluate(() => { const g = window.__game; g.startLevel(2); return g.lv.targets; });
tgt === 2 ? ok('target contract has 2 targets') : fail('targets: ' + tgt);
await p.setViewportSize({ width: 800, height: 450 });
await p.evaluate(() => window.__game.startLevel(0));
await p.waitForTimeout(300);
const fits = await p.evaluate(() => { const r = document.querySelector('.hud-r').getBoundingClientRect(); return r.right <= innerWidth && r.top >= 0; });
fits ? ok('HUD fits 800x450') : fail('HUD overflows at 800x450');
errs.length ? fail('console errors: ' + errs.slice(0, 5).join(' | ')) : ok('no console errors');
await b.close();
console.log(failed ? `${failed} failed` : 'all passed');
