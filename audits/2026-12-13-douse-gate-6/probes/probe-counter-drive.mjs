// Auditor probe (gate 3): the backdraft counter for glowing windows that need a drive first.
// Unlike probe-counter.mjs (which teleports the truck), this one DRIVES: at arrival + D s it orders the truck to the
// spot that faces the window (S.ctl.drive), waits until parked, raises the basket and holds a no-gear jet on the glass.
// Only windows whose facing spot differs from the arrival spot are tested. Reports parked time (sim t) and result.
// Usage: node probe-counter-drive.mjs <gameDir> <delaySeconds>
const dir = process.argv[2], D = +(process.argv[3] || 1);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const BO = 5.3;
let n = 0, safe = 0, bd = 0, held = 0, resc = 0, rescBD = 0, preBroke = 0;
for (let li = 0; li < LEVELS.length; li++) {
  const n0 = Math.round((2.4 + D) / STEP);
  const probe = createSim(prepLevel(LEVELS[li], li), gearFrom({})); for (let i = 0; i < n0; i++) probe.step(); probe.events.length = 0;
  const cand = []; probe.windows.forEach((w, wi) => { if (!w.open && probe.winRisk(w) > 0) cand.push([wi, probe.winRisk(w)]); });
  const out = [];
  for (const [wi, rk0] of cand) {
    const lv = prepLevel(LEVELS[li], li), S = createSim(lv, gearFrom({}));
    for (let i = 0; i < n0; i++) S.step(); S.events.length = 0;
    const w = S.windows[wi]; if (w.open) continue;
    const want = w.side === 'L' ? 1 : -1;
    let best = -1, bd2 = 1e9; lv.spots.forEach((p, i) => { const d = Math.abs(p.x + BO * p.dir - w.x) + (p.dir === want ? 0 : 50); if (d < bd2) { bd2 = d; best = i; } });
    if (best === S.truck.spot) continue;
    n++; S.ctl.drive = best;
    let t = 0, got = false, broke = false, by = '', parkT = null, wasBD = false, ev = [];
    while (t < 60 && !broke) {
      if (!S.driving && S.truck.spot === best && parkT == null) { parkT = S.t; S.ctl.goto = Math.max(S.basket.minY, w.y - 1.2); }
      S.ctl.ax = w.x; S.ctl.ay = w.y; S.ctl.nozzle = 'jet'; S.ctl.spray = parkT != null && S.t > parkT + 1.2;
      S.step(); t += STEP;
      for (const e of S.events) { const me = Math.abs(e.x - w.x) < 0.3 && Math.abs(e.y - w.y) < 0.6; if (e.type === 'backdraft' && me) wasBD = true; if (e.type === 'glass' && me) { broke = true; by = e.by; } }
      S.events.length = 0;
    }
    const res = broke ? (by === 'open' ? (wasBD ? 'rescueBD' : 'rescue') : wasBD ? 'BD' : 'safe') : 'held';
    if (res === 'safe') safe++; else if (res === 'BD') bd++; else if (res === 'held') held++; else if (res === 'rescue') resc++; else rescBD++;
    if (broke && parkT == null) preBroke++;
    out.push(`${w.side}b${w.b}f${w.f} rk${rk0.toFixed(2)} spot${S.truck.spot} parked@${parkT == null ? '-' : parkT.toFixed(1)}s ${res}${broke ? '(' + by + ')' : ''}@t${S.t.toFixed(1)}`);
  }
  if (out.length) console.log(`${Math.floor(li / 10) + 1}-${li % 10 + 1}`.padEnd(6) + LEVELS[li].name.padEnd(16) + out.join('  '));
}
console.log(`\ndrive-first windows, order at arrival + ${D}s: tested ${n}, vented safely ${safe}, backdraft ${bd}, held 60s ${held}, rescue ${resc}, rescue backdraft ${rescBD}; broke before the truck parked ${preBroke}`);
