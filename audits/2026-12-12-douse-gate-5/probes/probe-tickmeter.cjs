// Auditor probe (gate 4): are the HUD star ticks drawn where the stars are actually won or lost? Idle on 4-10 at 1280x720;
// poll the meter fill (% saved) and each tick's drawn position and state; screenshot the first moment the fill is left
// of a still-lit tick, and the moment a tick goes out. node probe-tickmeter.cjs <gameDir> <shotDir> [callout0]
const { chromium } = require('playwright');
const [dir, out, L0 = '39'] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch(); const ctx = await b.newContext({ viewport: { width: 1280, height: 720 } });
  const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + dir + '/dist/index.html?e2e'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  await p.evaluate(L => window.__game.startLevel(L), +L0); await p.waitForTimeout(300);
  let shotLit = false; const log = []; let prevGone = '';
  for (let i = 0; i < 600; i++) {
    const r = await p.evaluate(() => { const m = document.querySelector('.hud .meter'); if (!m) return null; const f = m.querySelector('.fill');
      const ts = [...m.querySelectorAll('.tick')].map(e => ({ at: parseFloat(e.style.left), gone: e.classList.contains('gone') }));
      return { fill: parseFloat(f.style.width), ts, stars: window.__game.lv.stars, scene: window.__game.scene }; });
    if (!r || r.scene !== 'game') break;
    const lit = r.ts.filter(t => !t.gone && r.fill < t.at - 0.5);
    if (lit.length && !shotLit) { shotLit = true; await p.screenshot({ path: `${out}/tickmeter-lit-left-of-fill.png`, clip: { x: 0, y: 0, width: 640, height: 120 } });
      log.push(`fill ${r.fill.toFixed(1)}% but tick(s) drawn at ${lit.map(t => t.at + '%').join(', ')} still lit (thresholds ${r.stars.join('/')})`); }
    const g = r.ts.map(t => t.gone ? 1 : 0).join('');
    if (g !== prevGone) { log.push(`tick state ${g} at fill ${r.fill.toFixed(1)}% (ticks drawn at ${r.ts.map(t => t.at).join('/')}, thresholds ${r.stars.join('/')})`); prevGone = g;
      await p.screenshot({ path: `${out}/tickmeter-change-${g}.png`, clip: { x: 0, y: 0, width: 640, height: 120 } }); }
    await p.waitForTimeout(100);
  }
  console.log(log.join('\n')); console.log('errors', JSON.stringify(errs)); await b.close();
})();
