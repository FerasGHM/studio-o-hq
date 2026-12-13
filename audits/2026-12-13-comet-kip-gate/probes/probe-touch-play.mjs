// Auditor probe: real touch play in portrait 390x844 and landscape 844x390 (hasTouch, isMobile). Plays sample levels
// with touchscreen taps timed from the sim (exact-aim player: centre of the widest window that still reaches the goal),
// taps the UI (Next, pause, Levels, back) by touch, screenshots, and logs console errors.
// Usage: GAME=/path node probe-touch-play.mjs <shotsDir>
import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const G = process.env.GAME, shots = process.argv[2];
const { step, tap, orbitPeriod, DT } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js');
const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
function fly(lv, s) { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); return s; }
// exhaustive 2-ply: choose launch delay w (sim steps) maximising window width toward a state from which the goal is reachable
function plan(lv, st, depth = 0) {
  const dyn = lv.planets.some(p => p.path || p.pulse) || (lv.sweepers || []).length || (lv.mines || []).some(m => m.path);
  const per = Math.ceil(orbitPeriod(lv, st) / DT) * (dyn ? 2 : 1);
  const s = clone(st); const res = [];
  for (let w = 0; w < per; w++) { if (w) step(lv, s); if (s.dead || s.mode !== 'orbit') break; const o = fly(lv, (() => { const c = clone(s); tap(lv, c); return c; })()); res.push(o.dead ? 'X' : o.done ? 'D' : (o.k === st.k ? 'X' : 'k' + o.k)); }
  // runs
  const runs = []; let cur = null;
  res.forEach((k, w) => { if (cur && cur.k === k) cur.w1 = w; else { if (cur) runs.push(cur); cur = { k, w0: w, w1: w }; } }); if (cur) runs.push(cur);
  const ok = runs.filter(r => r.k !== 'X');
  const gp = lv.planets.find(q => q.goal), dG = k => Math.hypot(lv.planets[k].x - gp.x, lv.planets[k].y - gp.y);
  const score = r => (r.w1 - r.w0 + 1) * (r.k === 'D' ? 3 : dG(+r.k.slice(1)) < dG(st.k) ? 1 : 0.2);
  ok.sort((a, b) => score(b) - score(a));
  for (const r of ok) {
    const w = (r.w0 + r.w1) >> 1;
    if (r.k === 'D' || depth >= 5) return w;
    const s2 = clone(st); for (let i = 0; i < w; i++) step(lv, s2); tap(lv, s2); fly(lv, s2);
    if (!s2.dead && plan(lv, s2, depth + 1) != null) return w;
  }
  return null;
}
const levels = [2, 5, 8, 12, 16, 21, 26, 31, 33, 40, 45, 3];
const b = await chromium.launch();
const summary = [];
for (const [W, H] of [[390, 844], [844, 390]]) {
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 });
  const p = await ctx.newPage();
  const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/ERR_|net::|Failed to load resource/.test(m.text())) errs.push(m.text()); });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + G + '/dist/index.html');
  await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
  await p.screenshot({ path: `${shots}/touch-${W}x${H}-1-1-first.png` });
  for (const L of levels) {
    await p.evaluate(L => window.__game.startLevel(L - 1), L);
    await p.waitForTimeout(700);
    const lv = LEVELS[L - 1];
    let attempts = 0, cleared = false;
    while (attempts < 6 && !cleared) {
      attempts++;
      for (let hop = 0; hop < 10; hop++) {
        await p.waitForFunction(() => { const s = window.__game.st; return s.done || s.dead || s.mode === 'orbit'; }, null, { timeout: 8000 });
        const st = await p.evaluate(() => { const s = structuredClone(window.__game.st); s.ev = []; return s; });
        if (st.done || st.dead) break;
        const w = plan(lv, st);
        if (w == null) break;
        const tgt = st.t + w * DT;
        await p.waitForFunction(t => window.__game.st.t >= t, tgt - 0.010, { polling: 'raf', timeout: 10000 });
        await p.touchscreen.tap(W / 2, H * 0.6);
        await p.waitForFunction(() => { const s = window.__game.st; return s.done || s.dead || (s.mode === 'orbit'); }, null, { timeout: 8000, polling: 16 });
        const s2 = await p.evaluate(() => ({ done: window.__game.st.done, dead: !!window.__game.st.dead }));
        if (s2.done) { cleared = true; break; }
        if (s2.dead) { await p.waitForTimeout(700); break; }
      }
    }
    await p.waitForTimeout(400);
    await p.screenshot({ path: `${shots}/touch-${W}x${H}-L${L}-end.png` });
    summary.push({ viewport: `${W}x${H}`, level: L, name: lv.name, cleared, attempts });
    console.log(JSON.stringify(summary[summary.length - 1]));
  }
  // UI by touch: Next on clear panel, pause, Levels, Comets, back
  const tapSel = async sel => { const el = await p.$(sel); if (!el) return false; const bb = await el.boundingBox(); if (!bb) return false; const on = bb.x >= 0 && bb.y >= 0 && bb.x + bb.width <= W && bb.y + bb.height <= H; await p.touchscreen.tap(bb.x + bb.width / 2, bb.y + bb.height / 2); await p.waitForTimeout(400); return on; };
  const ui = {};
  ui.next = await tapSel('button:has-text("Next")');
  await p.waitForTimeout(500);
  ui.pauseBtn = await tapSel('[aria-label=Pause]');
  await p.screenshot({ path: `${shots}/touch-${W}x${H}-paused.png` });
  ui.levels = await tapSel('button.btn:has-text("Levels")');
  await p.screenshot({ path: `${shots}/touch-${W}x${H}-map.png` });
  const overflow = await p.evaluate(() => { const o = document.querySelector('.overlay'); return o ? { sh: o.scrollHeight, ch: o.clientHeight } : null; });
  ui.mapFits = overflow && overflow.sh <= overflow.ch + 1;
  ui.comets = await tapSel('[aria-label=Comets]');
  await p.screenshot({ path: `${shots}/touch-${W}x${H}-skins.png` });
  console.log(JSON.stringify({ viewport: `${W}x${H}`, uiTouch: ui, errors: errs }));
  await ctx.close();
}
await b.close();
