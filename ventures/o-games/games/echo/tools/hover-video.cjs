// CrazyGames preview ("hover") video frames: real gameplay from the shipped build, captured frame by frame on Playwright's
// fake clock (no dropped frames). The shared bot brain (tools/brain.mjs, skill 0.85) flies and pings. No cursor, no sound.
// node tools/hover-video.cjs <outdir> <land|port> <caveId> <seconds> [fps]   then tools/hover-encode.sh
const { chromium } = require('playwright'); const { build } = require('esbuild'); const path = require('path'); const fs = require('fs');
const [out = '/tmp/hv', kind = 'land', id = '3-2', secsS = '16', fpsS = '30'] = process.argv.slice(2);
const VP = { land: [960, 540], port: [540, 810] }[kind]; // x2 DPR -> 1920x1080 and 1080x1620 (2:3)
const fps = +fpsS, frames = Math.round(+secsS * fps);
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const brain = (await build({ entryPoints: [path.resolve(__dirname, 'brain.mjs')], bundle: true, write: false, format: 'iife', globalName: '__brainLib', loader: { '.mp3': 'empty' } })).outputFiles[0].text;
  const b = await chromium.launch();
  const ctx = await b.newContext(Object.assign({ viewport: { width: VP[0], height: VP[1] }, deviceScaleFactor: 2 }, kind === 'port' ? { hasTouch: true, isMobile: true } : {}));
  const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.clock.install();
  await p.addInitScript(() => { let r = 424242; Math.random = () => (r = (r * 16807) % 2147483647) / 2147483647; });
  await p.goto('file://' + path.resolve(__dirname, '../dist/index.html') + '?e2e');
  for (let i = 0; i < 200 && !(await p.$('#play')); i++) await p.clock.runFor(50);
  await p.addStyleTag({ content: '*{cursor:none!important}' });
  await p.addScriptTag({ content: brain });
  await p.evaluate(id => { const E = window.__echo; E.playLevel(E.LEVELS.find(l => l.id === id)); E.begin(); window.__br = window.__brainLib.makeBrain(E.S, 0.85, 11); }, id);
  await p.clock.pauseAt(await p.evaluate(() => Date.now() + 100));
  const step = 1000 / fps;
  for (let f = 0; f < frames; f++) {
    await p.evaluate(n => { const E = window.__echo; if (E.state !== 'play') return; for (let i = 0; i < n; i++) { const a = window.__br.act(); if (a.ping) E.doPing(); E.setTarget(a.input.target); } }, Math.round(120 / fps));
    await p.clock.runFor(step);
    await p.screenshot({ path: `${out}/f${String(f).padStart(4, '0')}.png` });
  }
  console.log(kind, id, 'frames', frames, 'state', await p.evaluate(() => window.__echo.state), 'pct', await p.evaluate(() => Math.round(window.__echo.S.bat.u / window.__echo.S.cave.len * 100)), 'errors', errs.slice(0, 3));
  await b.close();
})();
