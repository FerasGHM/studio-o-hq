// Builder probe (gate 2, blocker 3): on every level, at 390x844 and 844x390, is the goal on screen or does an
// on-screen edge marker point at it? Checked at level start and at a genuine mid-level state (midstate.mjs).
// Usage: node goal-marker.cjs <dist/index.html> <states.json> <outDir> [shotsAtStart=nonfit|all|none]
const { chromium } = require('playwright'); const fs = require('fs');
const [file, statesF, out, shots = 'nonfit'] = process.argv.slice(2); fs.mkdirSync(out, { recursive: true });
const states = JSON.parse(fs.readFileSync(statesF, 'utf8'));
(async () => {
  const b = await chromium.launch(); const res = [];
  for (const [W, H] of [[390, 844], [844, 390]]) {
    const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: true, isMobile: true, deviceScaleFactor: 1 });
    await ctx.addInitScript(() => { const lv = {}; for (let i = 0; i < 120; i++) lv[i] = { done: true, stars: [false, false, false], best: 100, tries: 1 }; localStorage.setItem('ogames.comet.v1', JSON.stringify({ v: 1, levels: lv, skin: 'spark', endlessBest: 0, sfx: false, music: false, lastLevel: 0 })); });
    const p = await ctx.newPage(); await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + file); await p.waitForFunction(() => window.__game && window.__game.startLevel);
    const n = states.length; const worldShot = {};
    for (let i = 0; i < n; i++) {
      for (const phase of ['start', 'mid']) {
        if (phase === 'mid' && !states[i]) continue;
        await p.evaluate(i => window.__game.startLevel(i), i);
        await p.waitForTimeout(150);
        if (phase === 'mid') await p.evaluate(s => { Object.assign(window.__game.st, s, { t: s.t }); }, states[i]);
        await p.waitForTimeout(1300);
        const r = await p.evaluate(() => { const g = window.__game, m = g.goalMark; return m && { on: m.on, x: m.x, y: m.y, mx: m.mx, my: m.my, done: g.st.done, dead: g.st.dead }; });
        const vp = `${W}x${H}`; let ok = false, why = '';
        if (!r) why = 'no goalMark';
        else if (r.on) ok = true;
        else if (r.mx == null) why = 'off-screen, no marker';
        else {
          const inside = r.mx >= 0 && r.mx <= W && r.my >= 0 && r.my <= H;
          const a1 = Math.atan2(r.y - H / 2, r.x - W / 2), a2 = Math.atan2(r.my - H / 2, r.mx - W / 2);
          const da = Math.abs(Math.atan2(Math.sin(a1 - a2), Math.cos(a1 - a2))) * 57.3;
          ok = inside && da < 3; if (!ok) why = `marker inside=${inside} angleErr=${da.toFixed(1)}`;
        }
        res.push({ vp, level: i + 1, phase, goalOnScreen: !!(r && r.on), marker: !!(r && !r.on && r.mx != null), ok, why });
        const w = (i < 30 ? 1 : i < 66 ? 2 : 3);
        const take = (phase === 'start' && (shots === 'all' || (shots === 'nonfit' && r && !r.on))) || (phase === 'mid' && r && !worldShot[vp + w] && (!r.on || (i + 1) % 10 === 0));
        if (take) { if (phase === 'mid') worldShot[vp + w] = 1; await p.screenshot({ path: `${out}/${vp}-L${i + 1}-${phase}.jpg`, type: 'jpeg', quality: 70 }); }
      }
    }
    await ctx.close();
  }
  await b.close();
  fs.writeFileSync(out + '/goal-marker.jsonl', res.map(r => JSON.stringify(r)).join('\n') + '\n');
  for (const vp of ['390x844', '844x390']) for (const ph of ['start', 'mid']) {
    const r = res.filter(x => x.vp === vp && x.phase === ph);
    console.log(vp, ph, 'checked', r.length, 'goal on screen', r.filter(x => x.goalOnScreen).length, 'marker', r.filter(x => x.marker).length, 'FAIL', r.filter(x => !x.ok).length, JSON.stringify(r.filter(x => !x.ok).slice(0, 5)));
  }
})();
