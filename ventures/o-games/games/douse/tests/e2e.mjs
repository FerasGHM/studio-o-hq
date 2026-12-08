// End-to-end test of the built game in Chromium: boot, play level 1 to a win with the shared bot brain,
// results and cash, next level with a cat rescue, pause/resume, garage purchase, map unlock, daily and nozzles,
// losing, portrait layout, and no console errors.   node tests/e2e.mjs
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
import { readFileSync } from 'fs';
const brain = readFileSync(new URL('../tools/brain.cjs', import.meta.url), 'utf8');
const fails = [];
const ok = (c, m) => { console.log((c ? 'PASS ' : 'FAIL ') + m); if (!c) fails.push(m); };
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 960, height: 540 } });
const errs = [];
p.on('pageerror', e => errs.push(e.message));
p.on('console', m => { if (m.type() === 'error' && !/ERR_FAILED|sdk\.crazygames/.test(m.text())) errs.push(m.text()); });
await p.route('**/sdk.crazygames.com/**', r => r.abort());
await p.goto('file://' + process.cwd() + '/dist/index.html?e2e');
await p.addScriptTag({ content: brain });
await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
ok(true, 'first visit boots straight into level 1');
ok(await p.evaluate(() => !!document.querySelector('.hud .meter') && !!document.querySelector('.hud .tank')), 'HUD shows saved meter and water tank');

// drive the controls every frame with the brain (in place of pointer input)
async function playToEnd(maxMs) {
  return p.evaluate(ms => new Promise(res => {
    const t0 = performance.now(), mem = {};
    const tick = () => {
      const g = window.__game;
      if (g.scene !== 'game') return res(g.scene);
      if (performance.now() - t0 > ms) return res('timeout');
      const S = g.S;
      if (S.truck.to == null) { window.__think(S, g.lv, mem, 1); g.setAim(S.ctl.ax, S.ctl.ay, S.ctl.spray); }
      requestAnimationFrame(tick);
    };
    tick();
  }), maxMs);
}
const end1 = await playToEnd(60000);
ok(end1 === 'end', 'level 1 ends (' + end1 + ')');
await p.waitForTimeout(1200);
const res1 = await p.evaluate(() => ({ stars: document.querySelectorAll('.bigstars .bstar.got').length, title: document.querySelector('.card h2')?.textContent, cash: window.__game.save().cash, lv0: window.__game.save().levels[0] }));
ok(res1.stars >= 2, 'level 1 earns 2+ stars (' + res1.stars + ', ' + res1.title + ')');
ok(res1.cash > 0 && res1.lv0 && res1.lv0.stars > 0, 'cash and progress saved (' + res1.cash + ')');

await p.click('[data-a=next]');
await p.waitForFunction(() => window.__game.scene === 'game' && window.__game.li === 1, null, { timeout: 5000 });
ok(true, 'Next starts level 2');
await p.waitForTimeout(800);
await p.keyboard.press('KeyP');
ok(await p.evaluate(() => document.querySelector('.overlay .card h2')?.textContent === 'Paused'), 'P pauses');
const t1 = await p.evaluate(() => window.__game.S.t);
await p.waitForTimeout(400);
const t2 = await p.evaluate(() => window.__game.S.t);
ok(t1 === t2, 'simulation stops while paused');
await p.click('[data-a=resume]');
await p.waitForTimeout(300);
ok(await p.evaluate(() => window.__game.S.t) > t2, 'resume continues');

const end2 = await playToEnd(90000);
await p.waitForTimeout(1200);
const r2 = await p.evaluate(() => ({ saved: window.__game.S.stats.saved, cats: window.__game.S.cats.length, stars: document.querySelectorAll('.bigstars .bstar.got').length }));
ok(end2 === 'end' && r2.saved === r2.cats, 'level 2: cat rescued (' + r2.saved + '/' + r2.cats + '), ' + r2.stars + ' stars');

await p.evaluate(() => { window.__game.save().cash = 5000; window.__game.showGarage(() => { }); });
await p.waitForTimeout(300);
await p.click('[data-u=pressure]');
ok(await p.evaluate(() => window.__game.save().up.pressure === 1 && window.__game.save().cash === 4750), 'garage purchase applies and charges');

await p.evaluate(() => window.__game.showMap(0));
await p.waitForTimeout(300);
ok(await p.evaluate(() => !document.querySelector('.node[data-i="2"]').disabled && document.querySelector('.node[data-i="3"]').disabled), 'map unlocks the next call-out only');

await p.evaluate(() => window.__game.startDaily());
await p.waitForTimeout(500);
ok(await p.evaluate(() => window.__game.scene === 'game' && window.__game.li === -1 && window.__game.lv.nozzles.length === 3), 'daily call-out starts with all nozzles');
ok(await p.evaluate(() => document.querySelectorAll('.noz').length === 3), 'nozzle buttons shown');
await p.keyboard.press('Digit2');
ok(await p.evaluate(() => window.__game.S.ctl.nozzle === 'foam'), 'key 2 selects foam');

await p.evaluate(() => window.__game.startLevel(9));
await p.waitForTimeout(400);
await p.evaluate(() => { const S = window.__game.S; for (let k = 0; k < S.NX * S.NY; k++) if (S.maxFuel[k]) S.fuel[k] *= 0.15; });
await p.waitForFunction(() => window.__game.scene === 'end', null, { timeout: 8000 });
ok(await p.evaluate(() => document.querySelector('.card h2').textContent === 'Building lost' && document.querySelectorAll('.bigstars .bstar.got').length === 0), 'losing shows Building lost with 0 stars');

// restart of the same call-out starts parked: spraying is possible within 0.5 s
await p.evaluate(() => window.__game.startLevel(0));
await p.waitForFunction(() => window.__game.S.truck.to == null, null, { timeout: 8000 });
await p.keyboard.press('KeyR');
const t0 = Date.now();
await p.waitForFunction(() => window.__game.S.truck.to == null && !window.__game.S.driving && window.__game.S.t < 1, null, { timeout: 3000 });
ok(Date.now() - t0 < 500, `restart starts parked (${Date.now() - t0} ms)`);

// the HUD's lit stars agree with the result when a cat is lost
await p.evaluate(() => window.__game.startLevel(1));
await p.waitForFunction(() => window.__game.S.truck.to == null, null, { timeout: 8000 });
await p.evaluate(() => { const S = window.__game.S; S.cats.forEach(c => c.hp = 0); });
await p.waitForTimeout(400);
const lit = await p.evaluate(() => document.querySelectorAll('.tick:not(.gone)').length);
await p.evaluate(() => { const S = window.__game.S; for (let k = 0; k < S.NX * S.NY; k++) { S.burn[k] = 0; S.heat[k] = 0; } });
await p.waitForFunction(() => window.__game.scene === 'end', null, { timeout: 10000 });
const got = await p.evaluate(() => document.querySelectorAll('.bigstars .bstar.got').length);
ok(lit === got, `HUD stars match the result with a cat lost (HUD ${lit}, result ${got})`);

await p.setViewportSize({ width: 390, height: 760 });
await p.evaluate(() => window.__game.startLevel(2));
await p.waitForFunction(() => window.__game.S.truck.to == null, null, { timeout: 8000 });
await p.waitForTimeout(1200);
const lay = await p.evaluate(() => { const r = s => document.querySelector(s)?.getBoundingClientRect(); return { a: r('.hud-l'), t: r('.tank'), pz: r('[data-a=pause]'), H: innerHeight }; });
ok(lay.a.right <= lay.pz.left && lay.t.bottom <= lay.H && lay.t.top > lay.a.bottom, 'portrait HUD fits without overlap');
const bx = await p.evaluate(() => { const g = window.__game, c = g.cam, S = g.S, B = g.lv.buildings[0]; return [c.ox + S.basket.x * c.scale, c.ox + (B.x + B.w) * c.scale]; });
ok(bx[0] > 0 && bx[0] < 390 && bx[1] <= 400, 'portrait frames the basket and the building (' + bx.map(v => v.toFixed(0)) + ')');
ok(errs.length === 0, 'no page errors ' + errs.slice(0, 3).join(' | '));
await b.close();
console.log(fails.length ? '\n' + fails.length + ' FAILED' : '\nALL PASS');
process.exit(fails.length ? 1 : 0);
