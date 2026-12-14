// Auditor gate 7 (NEW file, derived from builder-campaign.mjs; only adds the world 1-2 time line): a full campaign with the shipped economy (main.js results() and UPGRADES, tierCap by district).
// The bot plays each call-out once in order (retrying on loss), buys the cheapest affordable upgrade
// within the tier cap after each call-out. Reports cash, gear and stars by district, and attempts on L40.
import { createRequire } from 'module';
const dir = process.argv[2], skill = +(process.argv[3] || 0.6);
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
const think = createRequire(import.meta.url)(dir + '/tools/brain.cjs');
const UP = [{ id: 'pressure', max: 5, cost: [250, 700, 1500, 3000, 5600] }, { id: 'tank', max: 4, cost: [300, 850, 1900, 3800] }, { id: 'pump', max: 4, cost: [300, 850, 1900, 3800] }, { id: 'ladder', max: 3, cost: [400, 1200, 2800] }];
let w12 = 0, cash = 0, up = { pressure: 0, tank: 0, pump: 0, ladder: 0 }, seed = +(process.argv[4] || 1), totalT = 0, attempts = 0;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const rows = [];
for (let li = 0; li < 40; li++) {
  const w = LEVELS[li].w, districts = w + 1;
  const cap = u => Math.min(u.max, districts + (u.max === 5 && districts >= 4 ? 1 : 0));
  let tries = 0, r;
  do {
    tries++; attempts++;
    const lv = prepLevel(LEVELS[li]), S = createSim(lv, gearFrom(up)); let t = 0; const mem = {};
    while (!S.done && t < 300) { if (t >= 1.5) think(S, lv, mem, skill, rnd); S.step(); t += STEP; S.events.length = 0; }
    totalT += t + 2.4 + 3; // arrival + results
    const saved = Math.round(S.saved() * 100), catsLost = S.cats.filter(c => c.st === 'lost').length;
    const stars = S.lost || !S.done ? 0 : Math.max(1, lv.stars.filter(s => saved >= s).length - catsLost);
    const base = S.lost ? 0 : Math.round(saved * (0.5 + w * 0.3)), catBonus = S.stats.saved * (30 + w * 15), starBonus = stars * (20 + w * 20);
    const total = stars ? base + catBonus + starBonus : Math.round(catBonus * 0.5);
    cash += total; r = { stars, saved, t, total };
    for (;;) { const c = UP.filter(u => up[u.id] < cap(u)).map(u => ({ u, c: u.cost[up[u.id]] })).sort((a, b) => a.c - b.c)[0]; if (!c || cash < c.c) break; cash -= c.c; up[c.u.id]++; }
  } while (!r.stars && tries < 10);
  if (li === 19) w12 = totalT; rows.push(`L${li + 1} tries ${tries} stars ${r.stars} saved ${r.saved}% earn $${r.total} cash $${cash} gear P${up.pressure} T${up.tank} U${up.pump} L${up.ladder}`);
}
console.log(rows.join('\n'));
console.log(`world1-2 time ~${(w12 / 60).toFixed(1)} min`);
console.log(`\nskill ${skill}: attempts ${attempts}, play time ~${(totalT / 60).toFixed(1)} min`);
