// Auditor gate-4: in-game screenshots to compare with covers (checklist point 9). Usage: node ingame-shots.cjs dist/index.html outdir
const { chromium } = require('playwright'); const [file, out] = process.argv.slice(2);
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1280, height: 720 } }); const errs = [];
  p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && !/sdk\.crazygames|ERR_FAILED|net::/.test(m.text()) && errs.push(m.text()));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + file + '?dev=1'); await p.waitForFunction(() => window.__game && window.__game.scene);
  for (const [lvl, name] of [[0, '1-1'], [2, '1-3'], [65, '3-1'], [67, '3-3'], [70, '3-6']]) {
    await p.evaluate(l => window.__game.startLevel(l), lvl); await p.waitForTimeout(1600);
    await p.screenshot({ path: `${out}/ingame-${name}.png` });
    // launch once and shoot mid-flight
    await p.evaluate(() => window.__game.press()); await p.waitForTimeout(250); await p.screenshot({ path: `${out}/ingame-${name}-fly.png` });
  }
  console.log('console errors (excluding blocked SDK):', JSON.stringify(errs)); await b.close(); })();
