// Auditor probe (gate 3): best % on map tiles, first-visit hint hand count, "Glowing window" hint timing vs parking,
// loss result line, HUD star-tick spacing on all 40 call-outs, and whether the recorded hose loop decodes and plays.
// node probe-ui3.cjs <gameDir> <shotDir>
const { chromium } = require('playwright');
const [dir, out] = process.argv.slice(2);
const URL = 'file://' + dir + '/dist/index.html?e2e';
const audioTap = () => {
  window.__aud = { decoded: [], loops: [] };
  const AC = window.AudioContext || window.webkitAudioContext;
  const dec = AC.prototype.decodeAudioData;
  AC.prototype.decodeAudioData = function (a, ...r) { return dec.call(this, a, ...r).then(b => { window.__aud.decoded.push(+b.duration.toFixed(3)); return b; }); };
  const st = AudioBufferSourceNode.prototype.start;
  AudioBufferSourceNode.prototype.start = function (...r) { if (this.loop) window.__aud.loops.push({ dur: +this.buffer.duration.toFixed(3), t: +this.context.currentTime.toFixed(2) }); return st.apply(this, r); };
  const sp = AudioBufferSourceNode.prototype.stop;
  AudioBufferSourceNode.prototype.stop = function (...r) { if (this.loop) window.__aud.loops.push({ stopped: +this.buffer.duration.toFixed(3) }); return sp.apply(this, r); };
};
(async () => {
  const b = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
  const errs = [];
  async function page(w, h, init, touch) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: touch ? 2 : 1, hasTouch: !!touch, isMobile: !!touch });
    const p = await ctx.newPage(); p.on('pageerror', e => errs.push(e.message));
    p.on('console', m => { if (m.type() === 'error' && !/ERR_FAILED|sdk\.crazygames/.test(m.text())) errs.push(m.text()); });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.addInitScript(audioTap);
    if (init) await p.addInitScript(init);
    await p.goto(URL); await p.waitForFunction(() => window.__game && window.__game.scene);
    return p;
  }
  // A. map best %
  const seed = () => { localStorage.setItem('ogames.douse.v1', JSON.stringify({ v: 1, levels: [{ stars: 3, best: 92 }, { stars: 2, best: 71 }, { stars: 1, best: 60 }] })); };
  for (const [w, h, t] of [[1280, 720, 0], [390, 844, 1]]) {
    const p = await page(w, h, seed, t);
    await p.waitForTimeout(800); await p.evaluate(() => window.__game.showMap(0)); await p.waitForTimeout(600);
    const tiles = await p.evaluate(() => [...document.querySelectorAll('.node')].slice(0, 4).map(n => { const r = n.getBoundingClientRect(), bEl = n.querySelector('.best'); const br = bEl && bEl.getBoundingClientRect();
      const vis = bEl && getComputedStyle(bEl).visibility !== 'hidden' && br.width > 0; const top = br && document.elementFromPoint(br.x + br.width / 2, br.y + br.height / 2);
      return { tile: n.dataset.i, best: bEl ? bEl.textContent : null, visible: !!vis, onTop: !!(top && bEl.contains(top)), pos: br ? `x+${Math.round(br.x - r.x)} of ${Math.round(r.width)}, y+${Math.round(br.y - r.y)}, ${Math.round(br.width)}x${Math.round(br.height)}px` : '' }; }));
    console.log(`A map ${w}x${h}:`, JSON.stringify(tiles));
    await p.screenshot({ path: `${out}/map-best-${w}x${h}.png` }); await p.context().close();
  }
  // B + C. first visit: hand count; then call-out 1-2 hint timing (fresh save so hint not yet seen)
  {
    const p = await page(1280, 720, null, 0);
    await p.waitForFunction(() => window.__game.scene === 'game'); await p.waitForTimeout(3200);
    const hb = await p.evaluate(() => ({ hints: document.querySelectorAll('.hint').length, hands: document.querySelectorAll('.hint .hand').length, text: [...document.querySelectorAll('.hint')].map(e => e.textContent) }));
    console.log('B first-visit 1-1 hint:', JSON.stringify(hb));
    await p.screenshot({ path: `${out}/firstvisit-1-1.png` });
    await p.mouse.click(640, 300); await p.waitForTimeout(1500);
    const aud = await p.evaluate(() => window.__aud); console.log('F audio after a click: decoded durations', JSON.stringify(aud.decoded), 'loops', JSON.stringify(aud.loops));
    for (const L of [1, 2, 8, 12, 21]) { // 1-2 Whiskers, 1-3 Upstairs, 1-9 Next Door, 2-3 Bookshop, 3-2 Fish Market
      await p.evaluate(() => { const s = window.__game.save(); s.seen = {}; });
      await p.evaluate(L => window.__game.startLevel(L), L);
      const r = await p.evaluate(() => new Promise(res => { let parkT = null, hintT = null, glowT = null; const t0 = performance.now();
        const f = () => { const g = window.__game, S = g.S; if (!S) return requestAnimationFrame(f);
          if (parkT == null && S.truck.to == null && S.t > 0.5) parkT = S.t; if (S.t < 0.3) hintT = null;
          if (glowT == null && S.windows.some(w => S.winRisk(w) > 0.6)) glowT = S.t;
          if (hintT == null && /Glowing window/.test(document.querySelector('.toast.on')?.textContent || '')) hintT = S.t;
          if ((hintT != null && parkT != null) || performance.now() - t0 > 12000) return res({ parkT, glowT, hintT }); requestAnimationFrame(f); }; f(); }));
      console.log(`C call-out ${L + 1}: first "!" at sim t ${r.glowT && r.glowT.toFixed(2)}, parked ${r.parkT && r.parkT.toFixed(2)}, hint shown ${r.hintT == null ? 'never (12 s)' : r.hintT.toFixed(2)}`);
      if (L === 1) await p.screenshot({ path: `${out}/hint-glowing-1-2.png` });
    }
    const aud2 = await p.evaluate(() => window.__aud); console.log('F audio after play: loops', JSON.stringify(aud2.loops.slice(0, 12)));
    // D. loss line: idle on 1-1
    await p.evaluate(() => window.__game.startLevel(0));
    await p.waitForFunction(() => window.__game.scene === 'end' || !!document.querySelector('.card'), null, { timeout: 90000 });
    await p.waitForTimeout(1500);
    const card = await p.evaluate(() => { const c = document.querySelector('.card'); return { h2: c.querySelector('h2')?.textContent, ps: [...c.querySelectorAll('p,.sub')].map(e => e.textContent.trim()).filter(Boolean) }; });
    console.log('D idle 1-1 result:', JSON.stringify(card));
    await p.screenshot({ path: `${out}/result-loss-1-1.png` }); await p.context().close();
  }
  // E. HUD star ticks
  for (const [w, h, t] of [[1280, 720, 0], [390, 844, 1]]) {
    const p = await page(w, h, null, t); await p.waitForFunction(() => window.__game.scene === 'game');
    let minGap = 1e9, worst = '', overlaps = 0;
    for (let L = 0; L < 40; L++) { await p.evaluate(L => window.__game.startLevel(L), L); await p.waitForTimeout(150);
      const r = await p.evaluate(() => { const ts = [...document.querySelectorAll('.hud .tick')].map(e => e.getBoundingClientRect()); return { xs: ts.map(r => r.x + r.width / 2), w: ts[0] ? ts[0].width : 0, stars: window.__game.lv.stars }; });
      const gaps = r.xs.slice(1).map((x, i) => x - r.xs[i]); const g = Math.min(...gaps); if (g < r.w) overlaps++; if (g < minGap) { minGap = g; worst = `${Math.floor(L / 10) + 1}-${L % 10 + 1} stars ${r.stars.join('/')} tick ${r.w.toFixed(0)}px gap ${g.toFixed(1)}px`; }
      if (L === 36) await p.screenshot({ path: `${out}/hud-ticks-4-7-${w}x${h}.png` });
    }
    console.log(`E ticks ${w}x${h}: min centre gap ${worst}; call-outs where ticks overlap (gap < tick width): ${overlaps}/40`);
    await p.context().close();
  }
  console.log('errors', JSON.stringify(errs));
  await b.close();
})();
