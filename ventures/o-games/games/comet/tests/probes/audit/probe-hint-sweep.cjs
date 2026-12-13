// Auditor probe: follow "TAP!" on a fresh 1-1 with a real touch tap at cue + RT, for a sweep of RT, N runs each.
// Also counts how often the orbit is already held (frozen) at the tap. Usage: node probe-hint-sweep.cjs <dist/index.html> N
const { chromium } = require('playwright');
const file = process.argv[2], N = +(process.argv[3] || 10);
(async () => {
  const b = await chromium.launch();
  for (const [w, h] of [[390, 844], [844, 390]]) for (const RT of [0, 50, 100, 150, 200, 250, 400, 1000, 4000]) {
    let wins = 0, held = 0, stars3 = 0; const res = [];
    for (let i = 0; i < N; i++) {
      const ctx = await b.newContext({ viewport: { width: w, height: h }, hasTouch: true, isMobile: true });
      const p = await ctx.newPage();
      await p.route('**/sdk.crazygames.com/**', r => r.abort());
      await p.goto('file://' + file);
      await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
      await p.waitForTimeout(100 + Math.random() * 1700);
      await p.waitForFunction(() => window.__game.cue, null, { timeout: 15000, polling: 'raf' });
      if (RT) await p.waitForTimeout(RT);
      const wasHeld = await p.evaluate(() => window.__game.held);
      await p.touchscreen.tap(w / 2, h * 0.7);
      const r = await p.waitForFunction(() => { const s = window.__game.st; return s.done ? 'win' + s.stars.filter(Boolean).length : s.dead ? 'dead' : null; }, null, { timeout: 8000, polling: 16 }).then(x => x.jsonValue()).catch(() => 'timeout');
      if (r.startsWith('win')) wins++; if (r === 'win3') stars3++; if (wasHeld) held++;
      res.push(r);
      await ctx.close();
    }
    console.log(JSON.stringify({ viewport: `${w}x${h}`, RT, wins: `${wins}/${N}`, threeStars: stars3, heldAtTap: held }));
  }
  await b.close();
})();
