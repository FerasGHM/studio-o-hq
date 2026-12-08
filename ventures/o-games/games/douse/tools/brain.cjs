// A careful-human player, shared by the headless bot, the e2e test and the screenshot tools.
// think(S, lv, st, skill, rnd) sets S.ctl for one step; st keeps its memory between calls.
(function (root) {
  const BASKET_OFF = 5.3;
  // Skill models a human: how often they re-read the fire (reaction), how far their aim drifts, and how often
  // they pick a poor target (triage). skill 1 = an expert; 0.6 = a decent first-timer; 0.4 = a sloppy player.
  function think(S, lv, st, skill = 1, rnd = Math.random) {
    st.retarget = (st.retarget || 0) - 1 / 60;
    const nozzles = lv.nozzles || ['jet'];
    const waiting = S.cats.find(c => c.st === 'wait');
    if (waiting) { if (S.ctl.goto == null && !S.driving) S.callTo(waiting); S.ctl.spray = false; return; }
    if (st.retarget <= 0) {
      st.retarget = 0.35 + (1 - skill) * 1.5;
      const N0 = S.nozzle(), cand = [];
      for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) {
        const x = S.x0 + (k % S.NX + 0.5) * 0.5, y = ((k / S.NX | 0) + 0.5) * 0.5;
        let near = 0; for (const ct of S.cats) if (ct.st === 'hide' || ct.st === 'walk') { const dd = Math.hypot(ct.x - x, ct.y + 0.5 - y); if (dd < 5) near = Math.max(near, (5 - dd) * 0.6); }
        cand.push({ k, x, y, sc: S.burn[k] * 2 - Math.abs(x - N0.x) * 0.05 + (S.oil[k] ? 0.6 : 0) + near + rnd() * 0.3 });
      }
      cand.sort((p, q) => q.sc - p.sc);
      st.aim = null;
      const pool = cand.slice(0, 40);
      if (rnd() < (1 - skill) * 0.45 && pool.length > 3) { const j = 1 + Math.floor(rnd() * (pool.length - 1)); [pool[0], pool[j]] = [pool[j], pool[0]]; }
      for (const c of pool) {
        const mode = S.oil[c.k] && nozzles.includes('foam') ? 'foam' : 'jet';
        let best = null;
        for (let sp = 0; sp < lv.spots.length; sp++) {
          if (S.driving && sp !== S.truck.to) continue;
          const nx = lv.spots[sp].x + (BASKET_OFF + 0.55) * lv.spots[sp].dir, dcost = sp === (S.driving ? S.truck.to : S.truck.spot) ? 0 : 1.2;
          for (let by = S.basket.minY; by <= S.basket.maxY + 0.01; by += 0.5) {
            const ny = by + 1.15, move = Math.abs(by - S.basket.y);
            for (let ay = ny - S.DOWN + 0.05; ay <= ny + S.UP - 0.05; ay += 0.25) {
              const p = S.preview(c.x, ay, mode, ny, nx);
              if (p.hit == null) continue;
              const d = Math.hypot(p.x - c.x, p.y - c.y), sc = (p.fire ? d * 0.4 + move * 0.12 : p.glass ? 2.2 + d * 0.05 + move * 0.12 : 4 + d) + dcost;
              if (!best || sc < best.sc) best = { ax: c.x, ay, by, sc, mode, sp };
            }
          }
        }
        if (best && best.sc < 4.2) { st.aim = best; break; }
      }
      if (st.aim) { const err = (1 - skill) * 2; st.aim.ay += (rnd() - 0.5) * err; st.aim.ax += (rnd() - 0.5) * err; }
    }
    const aim = st.aim;
    if (aim && aim.sp !== S.truck.spot && !S.driving) S.ctl.drive = aim.sp;
    if (aim) { if (Math.abs(S.basket.y - aim.by) > 0.3 && S.ctl.goto == null && !aim.went) { S.ctl.goto = aim.by; aim.went = true; } S.ctl.ax = aim.ax; S.ctl.ay = aim.ay; S.ctl.nozzle = aim.mode; S.ctl.spray = S.tank > 15 || (S.spraying && S.tank > 1); }
    else S.ctl.spray = false;
  }
  if (typeof module !== 'undefined') module.exports = think; else root.__think = think;
})(typeof window !== 'undefined' ? window : globalThis);
