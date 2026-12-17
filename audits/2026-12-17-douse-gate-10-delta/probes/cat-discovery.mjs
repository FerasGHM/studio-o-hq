// Discovery: which call-outs have a cat that reaches its window (state "wait") within 20 s with an idle player. Used to pick the HUD test call-out.
// node cat-discovery.mjs <douse game dir>
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const br = await chromium.launch(); const p = await br.newPage();
await p.addInitScript(() => { localStorage.setItem('ogames.douse.v1', JSON.stringify({ v: 1, levels: Array.from({ length: 39 }, () => ({ stars: 3, best: 90 })), cash: 0, up: {}, played: 9, seen: {} })); });
await p.clock.install(); await p.route('**/sdk.crazygames.com/**', r => r.abort());
await p.goto('file://' + process.argv[2] + '/dist/index.html');
for (let i = 0; i < 200; i++) { if (await p.evaluate(() => window.__game && window.__game.scene)) break; await p.clock.runFor(50); }
await p.clock.pauseAt(await p.evaluate(() => Date.now() + 500));
for (let i = 0; i < 40; i++) {
  await p.evaluate(i => window.__game.startLevel(i), i);
  let hit = null;
  for (let k = 0; k < 40; k++) { await p.clock.runFor(500); const s = await p.evaluate(() => [window.__game.S.cats.map(c => c.st).join(','), window.__game.scene]); if (/wait/.test(s[0])) { hit = (k + 1) * 0.5; break; } if (s[1] !== 'game') break; }
  const n = await p.evaluate(() => [window.__game.S.cats.length, window.__game.lv.spots.length, window.__game.lv.nozzles.length]);
  if (n[0]) console.log(i, 'cats', n[0], 'spots', n[1], 'noz', n[2], 'wait at', hit);
}
await br.close();
