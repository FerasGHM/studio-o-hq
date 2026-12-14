// Re-tune pass (14 Dec): regenerates one level slot with wider timing windows and screens candidates with the
// exact bot rule (memo mode) at sigma 45 AND sigma 70, so the curve holds for sloppier players too.
// Usage: node tools/campaign2.mjs <id: 20 | e28 | 41 ...> <outDir>   env: SEEDS (default 40), K (default 3)
import { writeFileSync } from 'fs';
import { generate } from './gen.mjs';
import { SLOTS } from './campaign.mjs';
import { routeMinWindow, forced, botStats, maximin } from './lib/eval.mjs';
const id = process.argv[2], outDir = process.argv[3] || '/tmp/campG';
const extra = id.startsWith('e'), slot = +id.replace('e', ''), base = SLOTS[slot - 1];
const w = base.world, j = (slot - 1) % 20, f = j / 19, lerp = (a, b, t) => a + (b - a) * t;
// targets: sigma-70 mean attempts rises gently inside each world; sigma-45 mean rises across worlds
const spec = { ...base };
let A70, M70, A45;
if (w === 0) { spec.diff = 0.5; spec.hops = 6; A70 = 3.5; M70 = 4; A45 = 1.5; }
else if (w === 1) { spec.diff = +lerp(0.45, 0.58, f).toFixed(2); spec.hops = Math.min(7, base.hops); A70 = lerp(3.5, 5, f); M70 = 5; A45 = lerp(1.6, 2.0, f); }
else { spec.diff = +lerp(0.5, 0.62, f).toFixed(2); spec.hops = j < 6 ? 7 : 8; A70 = lerp(4.5, 6.5, f); M70 = 6.5; A45 = lerp(2.0, 2.7, f); }
const E = process.env; // optional overrides for targeted re-tunes
if (E.DIFF) spec.diff = +E.DIFF; if (E.HOPS) spec.hops = +E.HOPS; if (E.A70) A70 = +E.A70; if (E.M70) M70 = +E.M70; if (E.A45) A45 = +E.A45;
const MINSIM = +(E.MINSIM || 0), MAXA45 = +(E.MAXA45 || 99);
const K = +(process.env.K || 3), SEEDS = +(process.env.SEEDS || 40), out = [];
const jit = [0, -0.04, 0.04];
for (let s = +(process.env.SEED0 || 1); s < +(process.env.SEED0 || 1) + SEEDS && out.length < K; s++) {
  const diff = +(spec.diff + jit[s % 3]).toFixed(2);
  const seed = 50000 + slot * 1000 + (extra ? 500 : 0) + s;
  const lv = generate({ ...spec, diff, seed });
  if (!lv) continue;
  const rw = routeMinWindow(lv); if (rw < 92) continue;
  const mm = maximin(lv); if (mm < 75) continue;
  const fo = forced(lv); if (fo.minIdle < 0.8 || fo.noEscape) continue;
  const b70 = botStats(lv, 70, 10, seed, 40, 'memo'); if (b70.capped || b70.median > M70) continue;
  const b45 = botStats(lv, 45, 10, seed + 7, 40, 'memo'); if (b45.capped || b45.median > 3 || b45.mean > MAXA45 || b45.simSec < MINSIM) continue;
  const score = Math.abs(Math.log(b70.mean / A70)) + Math.abs(Math.log(b45.mean / A45)) + 0.3 * Math.abs(Math.log(b45.simSec / base.T));
  out.push({ seed, diff, score: +score.toFixed(3), rw, mm, b45, b70, lv });
  console.error(id, 'cand', seed, diff, 'b70', b70.median, b70.mean.toFixed(2), 'b45', b45.mean.toFixed(2), 'score', score.toFixed(2));
}
out.sort((a, b) => a.score - b.score);
writeFileSync(`${outDir}/${E.OUT || (extra ? id : 's' + slot)}.json`, JSON.stringify({ slot, spec, targets: { A70, M70, A45 }, cands: out }));
console.log(id, 'done', out.length);
