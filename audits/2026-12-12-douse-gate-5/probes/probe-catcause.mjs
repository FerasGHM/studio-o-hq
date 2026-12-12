// Auditor probe: for levels where the bot loses a cat early, log the sim events around the loss
// (glass, backdraft, explode) and the cat's hp curve, with and without bot input.
import { createRequire } from 'module';
const dir = process.argv[2], levels = process.argv[3].split(',').map(Number);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
for (const L1 of levels) {
  const li = L1 - 1;
  for (const mode of ['idle', 'bot']) {
    let s = 1; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const lv = prepLevel(LEVELS[li]), S = createSim(lv, gearFrom({})); const mem = {};
    let t = 0; const log = [];
    while (t < 20 && !S.done) {
      if (mode === 'bot' && t >= 1.5) think(S, lv, mem, 1, rnd);
      S.step(); t += STEP;
      for (const e of S.events) if (['glass', 'backdraft', 'explode', 'catLost', 'catMove', 'catWindow', 'catSaved'].includes(e.type)) log.push(`${t.toFixed(1)}s ${e.type}${e.by ? '(' + e.by + ')' : ''}@${e.x.toFixed(1)},${e.y.toFixed(1)}`);
      S.events.length = 0;
    }
    console.log(`L${L1} ${mode}: ${log.join('  ') || '(no events)'}  | cats: ${S.cats.map(c => c.st + ' hp' + c.hp.toFixed(2)).join(', ')}`);
  }
}
