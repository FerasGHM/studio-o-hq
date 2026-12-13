// Auditor probe (gate 2): a first-time player on the opening call-outs. From control (2.4 s), every 0.3 s point the
// finger straight at a burning cell (no arc correction) and hold spray; never drive, never call a cat.
// Two pointing rules: "nearest" (the burning cell nearest the nozzle) and "biggest" (the cell burning hardest).
// node probe-novice.mjs <gameDir> [N]
const dir = process.argv[2], N = +(process.argv[3] || 10);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
for (const rule of ['nearest', 'biggest']) for (let li = 0; li < 5; li++) {
  const R = [];
  for (let i = 0; i < N; i++) {
    const lv = prepLevel(LEVELS[li]), S = createSim(lv, gearFrom({})); let t = 0, next = 2.4;
    while (!S.done && t < 300) {
      if (t >= next) { next += 0.3; const N0 = S.nozzle(); let best = null, bs = -1e9;
        for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) { const x = S.x0 + (k % S.NX + 0.5) * 0.5, y = ((k / S.NX | 0) + 0.5) * 0.5;
          const sc = rule === 'nearest' ? -Math.hypot(x - N0.x, y - N0.y) : S.burn[k]; if (sc > bs) { bs = sc; best = [x, y]; } }
        if (best) { S.ctl.ax = best[0]; S.ctl.ay = best[1]; S.ctl.spray = true; S.ctl.goto = null; } else S.ctl.spray = false; }
      S.step(); t += STEP; S.events.length = 0;
    }
    R.push(`${S.done ? (S.lost ? 'L' : 'W') : 'T'}${Math.round(S.saved() * 100)}@${t.toFixed(0)}`);
  }
  console.log(`${rule.padEnd(8)} 1-${li + 1} ${LEVELS[li].name.padEnd(14)} wins ${R.filter(r => r[0] === 'W').length}/${N}  ${R.join(' ')}`);
}
