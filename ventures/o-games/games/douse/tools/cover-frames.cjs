// Store-cover frames: real gameplay rendered by the game itself, with the camera closed in on a cat (window.__coverCam)
// so the character reads at the portal's 240x135 thumbnail. The bot sprays at the fire nearest the cat; HUD hidden.
// node tools/cover-frames.cjs [outdir] [concept]  -> <concept>-<kind>-<t>.png at the exact cover sizes
const { chromium } = require('playwright'); const path = require('path'); const fs = require('fs');
const out = process.argv[2] || '/tmp/cov4', only = process.argv[3];
const CAMX = process.env.CAMX ? JSON.parse(process.env.CAMX) : null; // trial override: {"land": [dx, dy, h], ...}
const SIZES = { land: [1920, 1080], port: [800, 1200], sq: [800, 800], ...(process.env.VIDEO ? { pv: [1080, 1620] } : {}) }; // pv: portrait hover-video opening frame (VIDEO=1)
// character size at the portal thumbnail: cat (1.9 m tall at big 1.9) is >= 50 px at 240x135 / 120x180 / 150x150 when h <= ~5 / 6.6 / 5.5
// concept: level, focus cat index, camera {dx, dy from the cat, h visible metres per kind}, cat size, spray, grab times
const C = {
  a: { li: 2, cat: 0, cam: { land: [-2.4, 1.0, 4.6], port: [-0.5, 0.4, 6.0], sq: [-1.4, 0.8, 4.8] }, big: 1.9, pose: 'stand', face: -1, spray: true, ts: [10] },
  // b (2026-12-16 redraw): firefighter and basket fully in frame on every size; cam entries may carry a 4th value = cat size
  b: { li: 14, cat: 1, cam: { land: [-2.3, -0.4, 6.0], port: [-2.2, -2.0, 11.0, 2.5], sq: [-1.8, -1.0, 7.6, 2.1] }, big: 1.9, pose: 'stand', face: -1, spray: true, ts: [7] },
  c: { li: 30, cat: 2, cam: { land: [-1.3, -0.5, 5.7], port: [-1.2, -0.6, 6.6], sq: [-1.6, -0.1, 5.4] }, big: 1.9, pose: 'stand', face: -1, spray: true, ts: [9] },
};
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  for (const [v, o] of Object.entries(C)) for (const [kind, [w, h]] of Object.entries(SIZES)) {
    if (only && !only.split(',').includes(v)) continue;
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 1 });
    // seeded Math.random so the same frames come out every run
    await p.addInitScript(() => { let r = 987654321; Math.random = () => (r = (r * 16807) % 2147483647) / 2147483647; });
    // sharp covers: skip the per-cell overlay (smoke/heat/char tint, one texel per 0.5 m cell, smoothed). At cover zoom one
    // texel spans ~100 px, which reads as a soft, blocky blur (Auditor gates 5-7, cover checklist item 6). Store-only hook.
    await p.addInitScript(() => { const di = CanvasRenderingContext2D.prototype.drawImage;
      CanvasRenderingContext2D.prototype.drawImage = function (img, ...a) { const S = window.__cover && window.__game && window.__game.S;
        if (S && img && img.width === S.NX && img.height === S.NY) return; return di.call(this, img, ...a); }; });
    await p.goto('file://' + path.resolve(__dirname, '../dist/preview/index.html'));
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game', null, { timeout: 15000 });
    await p.evaluate(li => window.__game.startLevel(li), o.li);
    await p.addStyleTag({ content: '#ui,.toast{display:none!important}canvas{cursor:none}' });
    const t0 = Date.now(); let i = 0;
    while (i < o.ts.length) {
      await p.evaluate(([o, cm]) => {
        const g = window.__game, S = g.S; if (!S) return;
        const cat = S.cats[o.cat] || S.cats[0];
        window.__cover = 1; window.__coverCam = { cx: (o.abs ? 0 : cat.x) + cm[0], cy: (o.abs ? 0 : cat.y) + cm[1], h: cm[2], cat: cm[3] || o.big, pose: o.pose, face: o.face, scared: 1 };
        if (!window.__fitted) { window.__fitted = 1; dispatchEvent(new Event('resize')); }
        if (!o.spray || S.truck.to != null) return;
        let best = null, bs = 1e9; const N0 = S.nozzle();
        for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) { const x = S.x0 + (k % S.NX + 0.5) * 0.5, y = ((k / S.NX | 0) + 0.5) * 0.5; const d = Math.hypot(x - cat.x, y - cat.y) - S.burn[k] * 0.3; if (d < bs) { bs = d; best = [x, y]; } }
        if (best) g.setAim(best[0], best[1] + 0.4, S.tank > 5);
      }, [o, (CAMX && CAMX[kind]) || o.cam[kind === 'pv' ? 'port' : kind]]);
      await p.waitForTimeout(50);
      if (Date.now() - t0 >= o.ts[i] * 1000) await p.screenshot({ path: `${out}/${v}-${kind}-${o.ts[i++]}.png` });
    }
    await p.close();
  }
  await b.close();
})();
