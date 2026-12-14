// Campaign builder: generates candidates for one level slot, screens them on the Auditor's fairness lines,
// and keeps the ones closest to the slot's target difficulty. Usage: node tools/campaign.mjs <slot 1..45> [K]
import { generate } from './gen.mjs';
import { routeMinWindow, forced, botStats, maximin } from './lib/eval.mjs';
export const PER = 20; // levels per world
export const SLOTS = (() => {
  const S = [];
  const lerp = (a, b, f) => a + (b - a) * f;
  for (let i = 0; i < 3 * PER; i++) {
    const w = Math.floor(i / PER), j = i % PER, f = j / (PER - 1);
    let hops, feats, diff, T, A;
    if (w === 0) {
      hops = j < 2 ? 2 : Math.round(lerp(3, 7, f));
      feats = j < 4 ? [] : j < 9 ? ['mine'] : j < 14 ? ['mine', 'rev'] : ['mine', 'rev', 'small'];
      diff = lerp(0.05, 0.6, f); T = lerp(4, 20, f); A = lerp(1.1, 2.0, f);
    } else if (w === 1) {
      hops = Math.round(lerp(6, 8, f));
      feats = j < 4 ? ['move'] : j < 8 ? ['move', 'mmine'] : j < 12 ? ['sweep', 'move', 'mine'] : j < 16 ? ['pulse', 'move', 'mine'] : ['move', 'mmine', 'sweep', 'pulse', 'mine'];
      diff = lerp(0.5, 0.85, f); T = lerp(16, 30, f); A = lerp(2.0, 2.8, f);
    } else {
      hops = j >= 15 ? 7 : Math.round(lerp(7, 8, f));
      feats = j < 4 ? ['hole'] : j < 8 ? ['worm', 'hole', 'mine'] : ['hole', 'worm', 'move', 'mine', 'sweep', 'pulse', 'mmine'];
      diff = lerp(0.65, 1.0, f); T = lerp(24, 38, f); A = lerp(2.8, 3.6, f);
    }
    S.push({ slot: i + 1, world: w, hops, feats, diff: +diff.toFixed(2), T: +T.toFixed(1), A: +A.toFixed(2), minWin: i < 5 ? 110 : 60 });
  }
  return S;
})();
if (process.argv[1]?.endsWith('campaign.mjs') && process.argv[2]) {
  const sp = { ...SLOTS[+process.argv[2] - 1] }, K = +(process.argv[3] || 12), out = [];
  if (process.env.DIFF) sp.diff = +process.env.DIFF;
  for (let seed = +(process.env.SEED0 || 1); seed <= +(process.env.SEED0 || 1) - 1 + K * (+process.env.SPAN || 3) && out.length < K; seed++) {
    const lv = generate({ ...sp, seed: seed + sp.slot * 1000 });
    if (!lv) continue;
    const rw = routeMinWindow(lv); if (rw < sp.minWin) continue;
    if (maximin(lv) < (sp.slot <= 5 ? 100 : 50)) continue; // the Auditor's maximin probe, same budget
    const fo = forced(lv); if (fo.minIdle < 0.8 || fo.noEscape) continue;
    const b45 = botStats(lv, 45, 6, seed, 40, true); if (b45.capped || b45.median > 4) continue;
    const b70 = botStats(lv, 70, 6, seed + 99, 40, true); if (b70.capped || b70.median > 7) continue;
    const score = Math.abs(Math.log(b45.simSec / sp.T)) * (b45.simSec < sp.T ? 1.5 : 1) + Math.abs(Math.log(b45.mean / sp.A));
    out.push({ seed: seed + sp.slot * 1000, score: +score.toFixed(3), rw, b45, b70, lv });
  }
  out.sort((a, b) => a.score - b.score);
  console.log(JSON.stringify({ slot: sp.slot, spec: sp, cands: out.slice(0, 4) }));
}
