// CrazyGames preview ("hover") video frames: real gameplay rendered by the shipped build, captured frame by frame on
// Playwright's fake clock (no dropped frames, no fast-forward). The bot plays like shot.cjs: sprays the biggest fire it can
// reach and sends the ladder to a waiting cat. No cursor, no sound, HUD kept (it is the real game).
// node tools/hover-video.cjs <outdir> <land|port> <levelIdx> <seconds> [fps]
// then ffmpeg (see store/video/README.md) prepends the static cover and encodes H.264.
const { chromium } = require('playwright'); const path = require('path'); const fs = require('fs');
const [out = '/tmp/hv', kind = 'land', liS = '14', secsS = '17', fpsS = '30'] = process.argv.slice(2);
const VP = { land: [960, 540], port: [540, 810] }[kind]; // x2 DPR -> 1920x1080 and 1080x1620 (2:3)
const fps = +fpsS, frames = Math.round(+secsS * fps);
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: VP[0], height: VP[1] }, deviceScaleFactor: 2 });
  const p = await ctx.newPage();
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.clock.install();
  await p.addInitScript(() => { let r = 424242; Math.random = () => (r = (r * 16807) % 2147483647) / 2147483647; });
  await p.goto('file://' + path.resolve(__dirname, '../dist/index.html'));
  for (let i = 0; i < 200; i++) { await p.clock.runFor(50); if (await p.evaluate(() => window.__game && window.__game.scene === 'game')) break; }
  // GEAR=n gives the truck district-level upgrades (the video shows a player mid-campaign, as on the portal)
  await p.evaluate(([li, gr]) => { const sv = window.__game.save(); if (gr) sv.up = { pressure: gr, tank: gr, pump: gr, ladder: Math.min(3, gr) }; window.__game.startLevel(li); }, [+liS, +(process.env.GEAR || 0)]);
  // paused fake clock: only runFor moves time (a screenshot on a running fake clock advances it ~150 ms = fast-forward)
  await p.clock.pauseAt(await p.evaluate(() => Date.now() + 100));
  await p.addStyleTag({ content: '*{cursor:none!important}.toast{display:none!important}' });
  await p.addScriptTag({ path: path.resolve(__dirname, 'brain.cjs') }); // window.__think, the shared careful-human bot
  await p.evaluate(() => { let r = 777; window.__rnd = () => (r = (r * 16807) % 2147483647) / 2147483647; window.__mem = {}; });
  const step = 1000 / fps;
  for (let f = 0; f < frames; f++) {
    await p.evaluate(() => {
      const g = window.__game, S = g.S; if (!S || g.scene !== 'game') return;
      window.__think(S, g.lv, window.__mem, 1, window.__rnd);
      g.setAim(S.ctl.ax, S.ctl.ay, S.ctl.spray);
    });
    await p.clock.runFor(step);
    if (f % (+(process.env.EVERY || 1)) === 0) await p.screenshot({ path: `${out}/f${String(f).padStart(4, '0')}.png` });
  }
  console.log(kind, 'frames', frames, 'scene', await p.evaluate(() => window.__game.scene), 'saved', await p.evaluate(() => window.__game.S.saved().toFixed(2)), 'title', await p.evaluate(() => (document.querySelector('.overlay h2') || {}).textContent), 't', await p.evaluate(() => window.__game.S.t.toFixed(1)), 'errors', errs.slice(0, 3));
  await b.close();
})();
