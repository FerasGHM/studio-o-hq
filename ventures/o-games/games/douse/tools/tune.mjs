// Balance summary per call-out: idle outcome, then the shared brain at a few skills with district gear.
// node tools/tune.mjs [from-to] [N]     columns: idle result@time saved% | per skill: median time, win%, median saved, 3-star%, all-cats%
import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
import { createRequire } from 'module';
const think = createRequire(import.meta.url)('./brain.cjs');
const [a, b] = (process.argv[2] || '0-39').split('-').map(Number);
const N = +(process.argv[3] || 4);
const SK = (process.env.SKILLS || '1,0.6,0.4').split(',').map(Number);
const med = x => { const y = [...x].sort((p, q) => p - q); return y[y.length >> 1]; };
function run(li, skill, seed, idle) {
  let s = seed; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const L = LEVELS[li], lv = prepLevel(L), w = L.w;
  const S = createSim(lv, gearFrom(idle ? {} : { pressure: w, tank: w, pump: w, ladder: Math.min(3, w) }));
  const mem = {}; let t = 0;
  while (!S.done && t < 300) { if (!idle && t >= 2.4) think(S, lv, mem, skill, rnd); S.step(); t += STEP; S.events.length = 0; }
  const saved = Math.round(S.saved() * 100), lostCats = S.cats.filter(c => c.st === 'lost').length;
  const st = S.lost || !S.done ? 0 : Math.max(1, lv.stars.filter(x => saved >= x).length - lostCats);
  return { t, saved, win: S.done && !S.lost, st, allCats: lostCats === 0 && S.cats.every(c => c.st === 'saved'), res: S.done ? (S.lost ? 'LOST' : 'OUT') : 'RUN' };
}
const agg = { wins: {}, len: {} };
for (let li = a; li <= b; li++) {
  const id = run(li, 0, 1, true);
  let line = `${String(li + 1).padStart(2)} ${LEVELS[li].name.padEnd(15)} idle ${id.res.padEnd(4)}@${id.t.toFixed(0).padStart(3)} ${String(id.saved).padStart(3)}% |`;
  for (const sk of SK) {
    const R = []; for (let i = 0; i < N; i++) R.push(run(li, sk, 7 + i * 7919));
    const wr = R.filter(r => r.win).length / N;
    (agg.wins[sk] = agg.wins[sk] || []).push(wr); (agg.len[sk] = agg.len[sk] || []).push(med(R.map(r => r.t)));
    line += ` ${String(sk).padEnd(3)} ${med(R.map(r => r.t)).toFixed(0).padStart(3)}s ${(wr * 100).toFixed(0).padStart(3)}% s${String(med(R.map(r => r.saved))).padStart(3)} 3*${(100 * R.filter(r => r.st === 3).length / N).toFixed(0).padStart(3)} c${(100 * R.filter(r => r.allCats).length / N).toFixed(0).padStart(3)} |`;
  }
  console.log(line);
}
for (const sk of SK) console.log(`skill ${sk}: mean win ${(100 * agg.wins[sk].reduce((p, q) => p + q, 0) / agg.wins[sk].length).toFixed(0)}%, median length ${med(agg.len[sk]).toFixed(0)}s`);
