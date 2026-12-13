// Auditor probe (gate 2): is the backdraft counter real for every window a player could open?
// For each call-out, after the 2.4 s drive-in plus a reaction delay D, take every closed window (L and R) that leads into a
// compartment holding fire or smoke above 0.55, park at the nearest spot that faces it, and spray a no-gear jet at the
// glass until it breaks (40 s cap). Reports: glow level at start (winRisk; render shows glow >0, "!" >0.6), result.
// Also flags any window that backdrafts while it was NOT showing the "!" at the start.
// A window opened by the basket reaching a waiting cat is reported as rescue/rescueBD, not as a spray result.
// Control: NOSPRAY=1 runs the same set-up without water, to show what the glass does on its own.
// Usage: node probe-counter.mjs <gameDir> <delaySeconds>
const dir = process.argv[2], D = +(process.argv[3] || 1);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const BO = 5.3, NOSPRAY = !!process.env.NOSPRAY; // NOSPRAY=1: control run, basket parked and raised but no water
let rescBD = 0, totBD = 0, totSafe = 0, totHeld = 0, bdNoBang = 0, lvlTrap = 0;
for (let li = 0; li < LEVELS.length; li++) {
  const n0 = Math.round((2.4 + D) / STEP);
  const probe = createSim(prepLevel(LEVELS[li]), gearFrom({})); for (let i = 0; i < n0; i++) probe.step(); probe.events.length = 0;
  const cand = [];
  probe.windows.forEach((w, wi) => { if (w.open) return; const rk = probe.winRisk(w); if (rk > 0) cand.push([wi, rk]); });
  const out = []; let anySafe = false, anyBD = false;
  for (const [wi, rk0] of cand) {
    const lv = prepLevel(LEVELS[li]), S = createSim(lv, gearFrom({}));
    for (let i = 0; i < n0; i++) S.step(); S.events.length = 0;
    const w = S.windows[wi]; if (w.open) continue;
    const want = w.side === 'L' ? 1 : -1;
    let best = -1, bd2 = 1e9; lv.spots.forEach((p, i) => { const bx = p.x + BO * p.dir; const d = Math.abs(bx - w.x) + (p.dir === want ? 0 : 50); if (d < bd2) { bd2 = d; best = i; } });
    const p = lv.spots[best]; S.truck.spot = best; S.truck.x = p.x; S.truck.dir = p.dir; S.basket.x = p.x + BO * p.dir; S.truck.to = null;
    S.ctl.goto = Math.max(S.basket.minY, w.y - 1.2);
    let t = 0, bd = false, broke = false, by = '';
    while (t < 40 && !broke) {
      S.ctl.ax = w.x; S.ctl.ay = w.y; S.ctl.nozzle = 'jet'; S.ctl.spray = !NOSPRAY && t > 1.2;
      S.step(); t += STEP;
      for (const e of S.events) { const me = Math.abs(e.x - w.x) < 0.3 && Math.abs(e.y - w.y) < 0.6; if (e.type === 'backdraft' && me) bd = true; if (e.type === 'glass' && me) { broke = true; by = e.by; } }
      S.events.length = 0;
    }
    const res = broke ? (by === 'open' ? (bd ? 'rescueBD' : 'rescue') : bd ? 'BD' : 'safe') : 'held';
    if (res === 'rescueBD') rescBD++;
    if (res === 'BD') { totBD++; anyBD = true; if (rk0 <= 0.6) bdNoBang++; } else if (res === 'safe') { totSafe++; anySafe = true; } else totHeld++;
    out.push(`${w.side}b${w.b}f${w.f} rk${rk0.toFixed(2)}${rk0 > 0.6 ? '!' : ''} ${res}${broke ? '(' + by + ')' : ''}@${t.toFixed(1)}s`);
  }
  if (anyBD && !anySafe) lvlTrap++;
  console.log(`${Math.floor(li / 10) + 1}-${li % 10 + 1}`.padEnd(6) + LEVELS[li].name.padEnd(16) + (out.join('  ') || '-'));
}
console.log(`\ndelay ${D}s after arrival: windows sprayed BD ${totBD}, vented safely ${totSafe}, held 40s ${totHeld}; BD without "!" at start ${bdNoBang}; levels with only BD outcomes ${lvlTrap}; cat-rescue openings that backdrafted ${rescBD}`);
