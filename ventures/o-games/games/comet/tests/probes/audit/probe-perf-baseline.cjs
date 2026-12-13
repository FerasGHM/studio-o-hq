// Auditor probe: baseline rAF frame intervals on an empty page and on a 2D canvas doing a trivial fill, 4x CPU, to calibrate probe-perf.
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ args: ['--disable-gpu-vsync'] });
  for (const kind of ['empty', 'canvas']) for (const [w, h, dpr] of [[1280, 720, 1], [390, 844, 3]]) {
    const ctx = await b.newContext({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
    const p = await ctx.newPage(); const cdp = await ctx.newCDPSession(p);
    await p.setContent(kind === 'empty' ? '<body></body>' : `<canvas id=c style="width:100vw;height:100vh"></canvas><script>const c=document.getElementById('c');c.width=innerWidth*devicePixelRatio;c.height=innerHeight*devicePixelRatio;const g=c.getContext('2d');(function f(t){g.fillStyle='hsl('+(t/10%360)+',50%,50%)';g.fillRect(0,0,c.width,c.height);requestAnimationFrame(f)})(0)</script>`);
    await cdp.send('Emulation.setCPUThrottlingRate', { rate: 4 });
    const r = await p.evaluate(() => new Promise(res => { const d = []; let last = performance.now(); const t0 = last; const f = now => { d.push(now - last); last = now; if (now - t0 < 8000) requestAnimationFrame(f); else res(d); }; requestAnimationFrame(f); }));
    r.sort((a, b) => a - b);
    console.log(JSON.stringify({ kind, viewport: `${w}x${h}@${dpr}`, frames: r.length, median: +r[r.length >> 1].toFixed(1), p95: +r[Math.floor(r.length * 0.95)].toFixed(1), over20ms: r.filter(x => x > 20).length }));
    await ctx.close();
  }
  await b.close();
})();
