// Gate-5 builder probe: measures the HUD star ticks in the DOM on all 40 call-outs at 390x844 and 1280x720.
// For each tick: drawn centre (px) vs its threshold's x on the meter, and whether any two tick boxes overlap.
// (The gate-4 probe-tickpos re-implements the old showHud spacing, so it no longer reads the shipped code.)
// node tools/probe-tickdom.cjs [gameDir]
const { chromium } = require('playwright'); const path = require('path');
const dir = process.argv[2] || path.resolve(__dirname, '..');
(async () => {
  const b = await chromium.launch(); let bad = 0, over = 0, maxd = 0;
  for (const [w, h] of [[390, 844], [1280, 720]]) {
    const p = await b.newPage({ viewport: { width: w, height: h } }); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + dir + '/dist/index.html?e2e'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    for (let li = 0; li < 40; li++) {
      await p.evaluate(L => window.__game.startLevel(L), li); await p.waitForTimeout(120);
      const r = await p.evaluate(() => { const m = document.querySelector('.hud .meter'), mr = m.getBoundingClientRect();
        const ts = [...m.querySelectorAll('.tick')].map(e => e.getBoundingClientRect());
        return { stars: window.__game.lv.stars, mx: mr.left, mw: mr.width, ts: ts.map(t => ({ c: t.left + t.width / 2, l: t.left, r: t.right, t: t.top, b: t.bottom })) }; });
      const d = r.ts.map((t, k) => (t.c - (r.mx + r.mw * r.stars[k] / 100)) / r.mw * 100);
      const m = Math.max(...d.map(Math.abs)); maxd = Math.max(maxd, m); if (m > 1) bad++;
      let ov = 0; for (let i = 0; i < r.ts.length; i++) for (let j = i + 1; j < r.ts.length; j++) { const A = r.ts[i], B = r.ts[j]; if (A.l < B.r && B.l < A.r && A.t < B.b && B.t < A.b) ov++; }
      if (ov) over++;
      console.log(`${w}x${h} ${Math.floor(li / 10) + 1}-${li % 10 + 1} stars ${r.stars.join('/')}  offset ${d.map(x => x.toFixed(1)).join('/')} pts  overlaps ${ov}`);
    }
    if (errs.length) console.log('errors', JSON.stringify(errs)); await p.close();
  }
  console.log(`\ncall-out views with a tick >1 point off its threshold: ${bad}/80; largest ${maxd.toFixed(2)} points; views with overlapping ticks: ${over}/80`);
  await b.close();
})();
