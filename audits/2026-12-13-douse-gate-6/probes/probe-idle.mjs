// Auditor probe: outcome of a call-out if the player never reaches the burning building (no input at all).
const dir = process.argv[2], levels = process.argv[3].split(',').map(Number);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
for (const n of levels) { const lv = prepLevel(LEVELS[n - 1]), S = createSim(lv, gearFrom({})); let t = 0; while (!S.done && t < 600) { S.step(); t += STEP; S.events.length = 0; }
  console.log(`L${n} ${LEVELS[n - 1].name}: ${S.done ? (S.lost ? 'LOST' : 'OUT') : 'running'} at ${t.toFixed(0)}s, saved ${(S.saved() * 100).toFixed(0)}%, limit keep>${100 - lv.limit}%`); }
