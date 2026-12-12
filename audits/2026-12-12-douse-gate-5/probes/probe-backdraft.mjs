// Auditor probe: is the backdraft avoidable? At the moment the player gets control (2.4 s, truck parked),
// open each window that leads into a burning compartment and see whether it flashes over.
// A level is a "trap" if every window into every burning compartment backdrafts at arrival.
// Also: how long after arrival does the smoke stay above the 0.7 threshold if the player does nothing.
const dir = process.argv[2];
const { createSim, gearFrom, STEP, T } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
let traps = 0, firstHitBD = 0;
for (let li = 0; li < LEVELS.length; li++) {
  const lv = prepLevel(LEVELS[li]);
  const base = createSim(lv, gearFrom({}));
  const res = [];
  for (let wi = 0; wi < base.windows.length; wi++) {
    const S = createSim(prepLevel(LEVELS[li]), gearFrom({}));
    for (let i = 0; i < 144; i++) S.step(); S.events.length = 0;
    const w = S.windows[wi]; if (w.open) continue;
    const k = S.idx(w.side === 'L' ? w.c + 1 : w.c - 1, w.r0), cp = S.comp[k];
    let hot = 0; for (let j = 0; j < S.NX * S.NY; j++) if (S.comp[j] === cp && S.burn[j] > 0) hot++;
    if (!hot) continue;
    S.breakWindow(w.c, w.r0, 'water');
    const bd = S.events.some(e => e.type === 'backdraft');
    res.push(`${w.side}b${w.b}f${w.f}:${bd ? 'BD' : 'ok'}`);
  }
  const fireWins = res.length, bds = res.filter(r => r.endsWith('BD')).length;
  if (fireWins && bds === fireWins) traps++;
  // facade (L) windows only: what the player meets first
  const L = res.filter(r => r.startsWith('L')), Lbd = L.filter(r => r.endsWith('BD')).length;
  if (L.length && Lbd === L.length) firstHitBD++;
  console.log(`L${String(li + 1).padEnd(3)}${LEVELS[li].name.padEnd(16)} windows into burning rooms at arrival: ${res.join(' ') || '-'}`);
}
console.log(`\nlevels where every window into a burning room backdrafts at arrival: ${traps}/40`);
console.log(`levels where every facade window into a burning room backdrafts at arrival: ${firstHitBD}/40`);
