// Auditor probe: when and why cats are lost. For each level, run the bot (skill 1, district gear) 8 times and
// log each lost cat's time of loss, its state history and whether it ever reached the window.
// Also an "oracle" run: fire suppressed in the cat's room is not modelled; instead we record cat hp at t=0
// (after the pre-burn) and the first time it is in danger. Usage: node probe-cats.mjs <gameDir>
import { createRequire } from 'module';
const dir = process.argv[2];
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
for (let li = 0; li < LEVELS.length; li++) {
  const L = LEVELS[li]; const w = L.w;
  const lv0 = prepLevel(L); if (!createSim(lv0, gearFrom({})).cats.length) continue;
  const out = [];
  for (let run = 0; run < 8; run++) {
    let s = 1 + run * 7919; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const lv = prepLevel(L), S = createSim(lv, gearFrom({ pressure: w, tank: w, pump: w, ladder: Math.min(3, w) }));
    const hp0 = S.cats.map(c => c.hp.toFixed(2));
    let t = 0; const mem = {}, info = S.cats.map(() => ({ lostAt: null, waited: false, savedAt: null, minHp: 1 }));
    while (!S.done && t < 300) {
      if (t >= 1.5) think(S, lv, mem, 1, rnd);
      S.step(); t += STEP;
      for (const e of S.events) { }
      S.events.length = 0;
      S.cats.forEach((c, i) => { if (c.st === 'wait') info[i].waited = true; if (c.st === 'lost' && info[i].lostAt == null) info[i].lostAt = t; if (c.st === 'saved' && info[i].savedAt == null) info[i].savedAt = t; info[i].minHp = Math.min(info[i].minHp, c.hp); });
    }
    out.push(info.map(x => x.lostAt != null ? `L@${x.lostAt.toFixed(0)}${x.waited ? 'w' : ''}` : x.savedAt != null ? `S@${x.savedAt.toFixed(0)}` : '?').join(','));
  }
  // where are the cats relative to the fires
  const S0 = createSim(prepLevel(L), gearFrom({}));
  const desc = S0.cats.map(c => { const b = L.buildings[c.b]; const relx = (c.x - prepLevel(L).buildings[c.b].x).toFixed(1); const fires = L.fires.filter(f => f.b === c.b && f.f === c.f).map(f => f.at); return `b${c.b}f${c.f}@${relx}m${fires.length ? ' fire-same-floor@' + fires.join('/') : ''}`; });
  console.log(`L${li + 1} ${L.name.padEnd(15)} cats[${desc.join('; ')}]\n    runs: ${out.join(' | ')}`);
}
