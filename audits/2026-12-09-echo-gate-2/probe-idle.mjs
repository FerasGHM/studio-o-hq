// Auditor probe (gate 2): a player who starts and never touches anything. Every cave must be lost.
// node probe-idle.mjs <gameDir>
const [dir] = process.argv.slice(2);
const { newRun, start, step } = await import(dir + '/src/sim.js');
const { LEVELS } = await import(dir + '/src/levels.js');
let won = 0;
for (const L of LEVELS) { const S = newRun(L); start(S); while (!S.done && S.t < 150) { step(S, null); S.events.length = 0; } if (S.done === 'won') won++; console.log(L.id, S.done || 'timeout', S.t.toFixed(1)); }
console.log('idle wins', won, 'of', LEVELS.length);
