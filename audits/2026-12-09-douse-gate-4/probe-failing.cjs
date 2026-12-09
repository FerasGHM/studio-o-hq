// Auditor probe (gate 4): the "about to fail" warning on glowing glass. Idle on a call-out at 1280x720 (?e2e); when a
// pane first shows w.failing, take two screenshots 45 ms apart (the frame flashes red/white) and log sim t until it breaks.
// node probe-failing.cjs <gameDir> <shotDir> <callout0>
const { chromium } = require('playwright');
const [dir, out, L0] = process.argv.slice(2);
(async () => {
  const b = await chromium.launch(); const ctx = await b.newContext({ viewport: { width: 1280, height: 720 } });
  const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + dir + '/dist/index.html?e2e'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  await p.evaluate(L => window.__game.startLevel(L), +L0); await p.waitForTimeout(300);
  const log = []; let shot = false, seen = new Map();
  for (let i = 0; i < 900; i++) {
    const r = await p.evaluate(() => { const g = window.__game; if (!g.S || g.scene !== 'game') return null; return { t: g.S.t, ws: g.S.windows.map((w, k) => ({ k, b: w.b, f: w.f, s: w.side, failing: !!w.failing, open: w.open, by: w.brokeBy, rk: g.S.winRisk(w) })) }; });
    if (!r) break;
    for (const w of r.ws) { const id = `b${w.b}f${w.f}${w.s}`;
      if (w.failing && !seen.has(id)) { seen.set(id, r.t); log.push(`t${r.t.toFixed(2)} ${id} failing (risk ${w.rk.toFixed(2)})`);
        if (!shot) { shot = true; await p.screenshot({ path: `${out}/failing-a.png` }); await p.waitForTimeout(45); await p.screenshot({ path: `${out}/failing-b.png` }); } }
      if (w.open && seen.has(id) && !seen.get(id + 'x')) { seen.set(id + 'x', 1); log.push(`t${r.t.toFixed(2)} ${id} broke by ${w.by} after ${(r.t - seen.get(id)).toFixed(2)} s of warning`); } }
    await p.waitForTimeout(100);
  }
  console.log(`call-out ${+L0 + 1}\n` + log.join('\n')); console.log('errors', JSON.stringify(errs)); await b.close();
})();
