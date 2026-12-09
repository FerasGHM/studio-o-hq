// Per-call-out difficulty calibration (the designer's playtest pass, automated).
// For each call-out, tries fire "heat" values and keeps the hottest one where
//   - the skill-0.6 brain with district gear still wins at the target rate (100% at 1-1 falling to ~70% at 4-10), and
//   - the skill-1 brain saves every cat and wins at least once in 4 runs (so 3 stars are reachable).
// The 3-star line (s3) is set just under the expert's median saved % at that heat.
// Prints "index heat s3" lines for the CALIB table in levels.js.   node tools/calibrate.mjs [from-to] [N]
import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
import { createRequire } from 'module';
const think = createRequire(import.meta.url)('./brain.cjs');
const [a, b] = (process.argv[2] || '0-39').split('-').map(Number);
const N = +(process.argv[3] || 6);
function run(L, skill, seed, li) {
  let s = seed; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const lv = prepLevel(L, li), w = L.w, S = createSim(lv, gearFrom({ pressure: w, tank: w, pump: w, ladder: Math.min(3, w) }));
  const mem = {}; let t = 0;
  while (!S.done && t < 240) { if (t >= 2.4) think(S, lv, mem, skill, rnd); S.step(); t += STEP; S.events.length = 0; }
  return { saved: Math.round(S.saved() * 100), all: S.cats.every(c => c.st === 'saved'), win: S.done && !S.lost, t };
}
const HEATS = [0.12, 0.2, 0.3, 0.42, 0.55, 0.7, 0.85, 1, 1.2, 1.45, 1.75, 2.1, 2.5, 3, 3.6, 4.3, 5.2, 6.3, 7.5];
const CATKS = [1, 0.75, 0.55, 0.4, 0.3, 0.22];
for (let li = a; li <= b; li++) {
  const target = 1 - 0.3 * li / 39, base = LEVELS[li];
  // 1) the hottest fire the decent player still beats at the target rate
  let heat = HEATS[0], info = '', fail = null;
  const tryH = h => {
    const L = Object.assign({}, base, { heat: h, catK: 0.2, s3: 1 });
    let wins = 0; const tt = [];
    for (let i = 0; i < N; i++) { const r = run(L, 0.6, 11 + i * 7919, li); if (r.win) wins++; tt.push(r.t); }
    const wr = wins / N; return { ok: wr >= target - 0.01, info: `win ${(wr * 100).toFixed(0)}% medT ${tt.sort((p, q) => p - q)[N >> 1].toFixed(0)}` };
  };
  for (const h of HEATS) { const r = tryH(h); if (!r.ok) { fail = h; break; } heat = h; info = r.info; }
  // the win rate falls off a cliff between two heats: bisect to sit just under the edge
  for (let it = 0; fail != null && it < 3; it++) { const m = +((heat + fail) / 2).toFixed(3), r = tryH(m); if (r.ok) { heat = m; info = r.info; } else fail = m; }
  // 2) the least-tough cats an expert can still save every time at least once in 4
  let catK = CATKS[CATKS.length - 1], s3 = 0, ok = 0;
  for (const k of CATKS) {
    const L = Object.assign({}, base, { heat, catK: k, s3: 1 });
    const good = []; for (let i = 0; i < 4; i++) { const r = run(L, 1, 5 + i * 104729, li); if (r.win && r.all) good.push(r.saved); }
    if (good.length) { good.sort((p, q) => p - q); catK = k; s3 = good[(good.length - 1) >> 1] - 2; ok = good.length; break; }
  }
  // if no cat toughness lets the expert save everyone, cool the fire until it can
  for (let it = 0; !ok && it < 5; it++) {
    heat = +(heat * 0.75).toFixed(3); info += ` (cooled to ${heat} for the cats)`;
    const L = Object.assign({}, base, { heat, catK: CATKS[CATKS.length - 1], s3: 1 });
    const good = []; for (let i = 0; i < 4; i++) { const r = run(L, 1, 5 + i * 104729, li); if (r.win && r.all) good.push(r.saved); }
    if (good.length) { good.sort((p, q) => p - q); catK = CATKS[CATKS.length - 1]; s3 = good[(good.length - 1) >> 1] - 2; ok = good.length; }
  }
  console.log(`${li} ${heat} ${s3} ${catK} // ${base.name} target ${(target * 100).toFixed(0)}% ${info} expert-all ${ok}/4`);
}
