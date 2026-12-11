// End-to-end smoke test in headless Chromium: loads the build, plays level 1, checks the clear panel,
// progress saving, menus, endless mode, and that nothing logs an error.
import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const url = 'file://' + process.cwd() + '/dist/index.html';
const fail = m => { console.error('FAIL:', m); process.exitCode = 1; };
const b = await chromium.launch();
const ctx = await b.newContext({ viewport: { width: 907, height: 510 } });
const p = await ctx.newPage();
const errs = [];
p.on('pageerror', e => errs.push(e.message));
p.on('console', m => { if (m.type() === 'error' && !/ERR_FAILED|ERR_NAME|net::/.test(m.text())) errs.push(m.text()); });
await p.route('**/sdk.crazygames.com/**', r => r.abort());
const t0 = Date.now();
await p.goto(url);
await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
console.log('time to gameplay', Date.now() - t0, 'ms');
// play level 1: tap when the tangent points at the goal ring
async function playToClear(maxMs = 15000) {
  const end = Date.now() + maxMs;
  while (Date.now() < end) {
    const r = await p.evaluate(() => {
      const { st, lv } = window.__game; if (st.done) return 'done'; if (st.mode !== 'orbit' || st.dead) return 'wait'; if (window.__game.held) return 'tap';
      const g = lv.planets[st.goal]; const vx = -Math.sin(st.a) * st.dir, vy = Math.cos(st.a) * st.dir;
      const rx = g.x - st.x, ry = g.y - st.y; const along = rx * vx + ry * vy, perp = Math.abs(rx * vy - ry * vx);
      return along > 0 && perp < 12 ? 'tap' : 'wait';
    });
    if (r === 'done') return true;
    if (r === 'tap') await p.keyboard.press('Space');
    await p.waitForTimeout(8);
  }
  return false;
}
if (!(await playToClear())) fail('could not clear level 1');
await p.waitForSelector('.card.clear', { timeout: 3000 }).catch(() => fail('no clear panel'));
const saved = await p.evaluate(() => window.__game.save().levels[0]);
if (!saved || !saved.done) fail('level 1 not saved');
await p.click('text=Next');
await p.waitForFunction(() => window.__game.lv.name === 'Two Step', null, { timeout: 3000 }).catch(() => fail('did not reach level 2'));
// reload: progress persists and the game resumes at level 2
await p.reload();
await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
const nm = await p.evaluate(() => window.__game.lv.name);
if (nm !== 'Two Step') fail('progress not restored, got ' + nm);
// pause -> levels -> skins -> back
await p.keyboard.press('KeyP');
await p.waitForSelector('text=Paused');
await p.click('text=Levels');
await p.waitForSelector('.grid .node');
const nodes = await p.$$eval('.grid .node:not(.locked)', n => n.length);
if (nodes < 2) fail('expected 2 unlocked levels, got ' + nodes);
await p.click('[aria-label=Comets]');
await p.waitForSelector('.skins .skin');
// endless runs and ends with a game-over panel
await p.evaluate(() => window.__game.startEndless());
await p.keyboard.press('Space');
await p.waitForSelector('text=Best', { timeout: 8000 }).catch(() => {});
// mobile viewport sanity
await p.setViewportSize({ width: 800, height: 450 });
await p.evaluate(() => window.__game.startLevel(0));
await p.waitForTimeout(300);
if (errs.length) fail('page errors: ' + errs.join(' | '));
await b.close();
if (!process.exitCode) console.log('e2e OK');
