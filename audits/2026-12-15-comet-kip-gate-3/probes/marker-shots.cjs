// Auditor gate-3: start + own mid-level (mystates.json) screenshots at 390x844 and 844x390 (touch, DPR2) for given levels; records game goalMark for cross-check. Usage: node marker-shots.cjs dist states out L1 L2 ...
const { chromium } = require('playwright'); const fs = require('fs');
const [file, sf, out, ...lv] = process.argv.slice(2); const S = JSON.parse(fs.readFileSync(sf));
(async () => { const b = await chromium.launch(); const errs = [];
  for (const [W, H] of [[390, 844], [844, 390]]) {
    const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 });
    const p = await ctx.newPage(); p.on('pageerror', e => errs.push(String(e))); p.on('console', m => m.type() === 'error' && !/ERR_FAILED/.test(m.text()) && errs.push(m.text()));
    await p.route('**/sdk.crazygames.com/**', r => r.abort()); await p.goto('file://' + file); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    for (const L of lv) for (const ph of ['start', 'mid']) {
      const s = S[L - 1]; if (ph === 'mid' && !s) continue;
      await p.evaluate(i => window.__game.startLevel(i), L - 1); await p.waitForTimeout(3000); // let toasts fade
      if (ph === 'mid') { await p.evaluate(s => Object.assign(window.__game.st, s), s); }
      await p.waitForTimeout(1200);
      const gm = await p.evaluate(() => { const m = window.__game.goalMark; return m && { on: m.on, mx: m.mx && Math.round(m.mx), my: m.my && Math.round(m.my) }; });
      await p.screenshot({ path: `${out}/${W}x${H}-L${String(L).padStart(2, '0')}-${ph}.png` }); console.log(W + 'x' + H, L, ph, JSON.stringify(gm));
    }
    await ctx.close(); }
  console.log('errors', JSON.stringify(errs)); await b.close(); })();
