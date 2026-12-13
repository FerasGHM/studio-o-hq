// Auditor probe (gate 5): HUD star ticks on all 40 call-outs, at 390x844 (touch, DPR 2) and 1280x720.
// (a) each tick's drawn centre vs its threshold on the meter (points), overlap of tick boxes, tick fully inside the viewport;
// (b) idle run, sim fast-forwarded 0.25 s per poll via __game.S.step(): the fill % at which each tick goes out, vs its threshold
//     (a tick must go out exactly when fill < threshold, or when a cat is lost), and lit ticks vs scoreOf() at the end.
// node probe-tickall.cjs <gameDir>
const { chromium } = require('playwright');
const dir = process.argv[2];
(async () => {
  const b = await chromium.launch(); let bad = { pos: 0, over: 0, off: 0, late: 0, early: 0, end: 0 }; let maxd = 0;
  for (const [w, h, touch] of [[390, 844, 1], [1280, 720, 0]]) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: touch ? 2 : 1, isMobile: !!touch, hasTouch: !!touch });
    const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/sdk\.crazygames|ERR_FAILED/.test(m.text())) errs.push(m.text()); });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + dir + '/dist/index.html?e2e'); await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    for (let li = 0; li < 40; li++) {
      await p.evaluate(L => window.__game.startLevel(L), li); await p.waitForTimeout(150);
      const g = await p.evaluate(() => { const m = document.querySelector('.hud .meter'), mr = m.getBoundingClientRect();
        const ts = [...m.querySelectorAll('.tick')].map(e => e.getBoundingClientRect());
        return { stars: window.__game.lv.stars, mx: mr.left, mw: mr.width, vw: innerWidth, vh: innerHeight, ts: ts.map(t => ({ c: t.left + t.width / 2, l: t.left, r: t.right, t: t.top, b: t.bottom })) }; });
      const d = g.ts.map((t, k) => (t.c - (g.mx + g.mw * g.stars[k] / 100)) / g.mw * 100); const md = Math.max(...d.map(Math.abs)); maxd = Math.max(maxd, md); if (md > 1) bad.pos++;
      let ov = 0; for (let i = 0; i < 3; i++) for (let j = i + 1; j < 3; j++) { const A = g.ts[i], B = g.ts[j]; if (A.l < B.r && B.l < A.r && A.t < B.b && B.t < A.b) ov++; } if (ov) bad.over++;
      const off = g.ts.filter(t => t.l < 0 || t.r > g.vw || t.t < 0 || t.b > g.vh).length; if (off) bad.off++;
      // idle fast-forward
      const ev = []; let prev = '000', endInfo = null;
      for (let k = 0; k < 800; k++) {
        const r = await p.evaluate(() => { const G = window.__game; if (G.scene !== 'game' || G.S.done) return { done: true };
          for (let i = 0; i < 15 && !G.S.done; i++) G.S.step(); return { done: false }; });
        await p.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))));
        const s = await p.evaluate(() => { const G = window.__game, m = document.querySelector('.hud .meter'); if (!m) return null;
          const S = G.S, sv = Math.round(S.saved() * 100), lost = S.cats.filter(c => c.st === 'lost').length;
          const byPct = G.lv.stars.filter(x => sv >= x).length, score = S.lost ? 0 : (byPct ? Math.max(1, byPct - lost) : 0);
          return { fill: parseFloat(m.querySelector('.fill').style.width), sv, lost, score, g: [...m.querySelectorAll('.tick')].map(e => e.classList.contains('gone') ? 1 : 0).join(''), done: S.done, lostRun: S.lost }; });
        if (!s) break;
        if (s.g !== prev) { for (let i = 0; i < 3; i++) if (s.g[i] === '1' && prev[i] === '0') { ev.push({ i, fill: s.fill, lost: s.lost }); }
          prev = s.g; }
        // check consistency each poll: tick i lit iff fill >= stars[i] and the cat-adjusted count allows it
        const byPct = g.stars.filter(x => s.fill >= x).length, lit = byPct ? Math.max(1, byPct - s.lost) : 0;
        const shownLit = [...s.g].filter(c => c === '0').length;
        if (shownLit > lit) bad.late++, ev.push({ late: true, fill: s.fill, shownLit, lit });
        if (s.done || r.done) { endInfo = s; break; }
      }
      const ends = endInfo ? `end ${endInfo.lostRun ? 'LOST' : 'WON'} fill ${endInfo.fill}% lit ${[...endInfo.g].filter(c => c === '0').length}` : 'no end';
      console.log(`${w}x${h} ${Math.floor(li / 10) + 1}-${li % 10 + 1} stars ${g.stars.join('/')} drawn-offset ${d.map(x => x.toFixed(2)).join('/')} overlaps ${ov} offscreen ${off} | ` +
        ev.map(e => e.late ? `LATE(fill ${e.fill} shown ${e.shownLit} should ${e.lit})` : `t${e.i + 1} out at ${e.fill}%${e.lost ? ' (cats lost ' + e.lost + ')' : ''}`).join(', ') + ' | ' + ends);
      // a tick going out while fill still >= its threshold and no cat lost = early
      ev.filter(e => !e.late && !e.lost && e.fill >= g.stars[e.i]).forEach(() => bad.early++);
    }
    console.log(`${w}x${h} errors ${JSON.stringify(errs)}`); await ctx.close();
  }
  console.log(`\nSUMMARY views with tick >1 pt off: ${bad.pos}/80 (max ${maxd.toFixed(2)}), overlapping: ${bad.over}/80, offscreen: ${bad.off}/80, polls with a tick lit that should be out: ${bad.late}, ticks out early: ${bad.early}`);
  await b.close();
})();
