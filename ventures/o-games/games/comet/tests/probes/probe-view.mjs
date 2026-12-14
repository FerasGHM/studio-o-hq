// Auditor probe: replicates main.js camTarget() (play mode, view rotated 90 deg when W < 0.8 H) at the level start
// and at each planet, for several viewports. Reports zoom, Kip radius on screen (drawn R = 11 world px), whether the whole
// level fits, and for planets the player stands on, whether every planet within 640 px (the next hops) is fully on screen.
// Usage: GAME=/path node probe-view.mjs
const G = process.env.GAME;
const { bounds, posAt, createState } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js');
const vps = [[390, 844], [844, 390], [800, 450], [1280, 720], [360, 640]];
for (const [W, H] of vps) {
  const ROT = W < H * 0.8, VW = ROT ? H : W, VH = ROT ? W : H;
  const zMin = Math.min(VW / 1150, VH / 680), zMax = Math.min(VW / 620, VH / 400);
  let fit = 0, minKip = 99, maxKip = 0, offscreenTargets = 0, hopsChecked = 0, minPlanetPx = 99;
  const fails = [];
  LEVELS.forEach((lv, i) => {
    const lb = bounds(lv);
    const zFit = Math.min(VW / (lb.x1 - lb.x0 + 120), VH / (lb.y1 - lb.y0 + 150));
    const minR = Math.min(...lv.planets.map(p => p.r), ...(lv.mines || []).map(m => m.r), ...(lv.sweepers || []).map(m => m.r));
    if (zFit >= zMin) { fit++; const z = Math.min(zMax, zFit); minKip = Math.min(minKip, 11 * z); maxKip = Math.max(maxKip, 11 * z); minPlanetPx = Math.min(minPlanetPx, minR * z); return; }
    lv.planets.forEach((p0, k) => {
      if (p0.goal) return;
      const [cx, cy] = posAt(p0, 0);
      const b = { x0: cx - p0.o, y0: cy - p0.o, x1: cx + p0.o, y1: cy + p0.o };
      const inc = (x, y, r) => { b.x0 = Math.min(b.x0, x - r); b.y0 = Math.min(b.y0, y - r); b.x1 = Math.max(b.x1, x + r); b.y1 = Math.max(b.y1, y + r); };
      const near = [];
      lv.planets.forEach((p, j) => { if (j === k) return; const [px, py] = posAt(p, 0); if (Math.hypot(px - cx, py - cy) < 640) { inc(px, py, p.o); near.push(j); } });
      const z = Math.max(zMin, Math.min(zMax, Math.min(VW / (b.x1 - b.x0 + 140), VH / (b.y1 - b.y0 + 160))));
      minKip = Math.min(minKip, 11 * z); maxKip = Math.max(maxKip, 11 * z); minPlanetPx = Math.min(minPlanetPx, minR * z);
      const camx = (b.x0 + b.x1) / 2, camy = (b.y0 + b.y1) / 2;
      for (const j of near) { hopsChecked++; const [px, py] = posAt(lv.planets[j], 0); const o = lv.planets[j].o;
        if (Math.abs(px - camx) * z + o * z > VW / 2 || Math.abs(py - camy) * z + o * z > VH / 2) { offscreenTargets++; fails.push(`${i + 1}:${k}->${j}`); } }
      // the goal must be on screen or within 640 (signposted by the progress bar only)
    });
  });
  console.log(JSON.stringify({ viewport: `${W}x${H}`, rotated: ROT, wholeLevelFits: `${fit}/${LEVELS.length}`, kipRadiusPx: [+minKip.toFixed(1), +maxKip.toFixed(1)], smallestHazardOrPlanetRadiusPx: +minPlanetPx.toFixed(1), nextHopRingsCutOff: `${offscreenTargets}/${hopsChecked}`, cut: fails.slice(0, 12) }));
}
