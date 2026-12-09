// Checks each cave against a human-like bot (skill 0.45: reaction delay, aim noise, short planning, fading memory)
// and nudges it toward the target win rate in small steps, so the hand-set ramp stays smooth.
// Target: world w, cave i -> 0.92 - 0.035 i - 0.08 w. Also sets par = median pings of a skilled bot (skill 0.85).
// Usage: node tools/calibrate.mjs <worldPrefix> [N] > out.json
import { BASE, withEase } from '../src/levels.js';
import { playLevel } from './brain.mjs';
const pre = process.argv[2] || '', N = +(process.argv[3] || 20), out = {};
const rate = (L) => { let w = 0; for (let s = 1; s <= N; s++) if (playLevel(L, { skill: 0.45, human: true, seed: s * 31 + 7 }).result === 'won') w++; return w / N; };
for (const B of BASE) {
  if (!B.id.startsWith(pre)) continue;
  const target = 0.92 - 0.035 * B.i - 0.08 * B.w;
  let C = { ease: 0, gapMul: 1 }, r = rate(withEase(B, C)); const r0 = r;
  for (let step = 0; step < 3; step++) {
    if (r < target - 0.15) { if (C.ease < 1.5) C.ease += 0.5; else C.gapMul = +(C.gapMul + 0.1).toFixed(2); }
    else if (r > target + 0.2) C.ease -= 0.5;
    else break;
    r = rate(withEase(B, C));
  }
  const L = withEase(B, C);
  const feas = playLevel(L, { skill: 1, omni: true }).result === 'won', idle = playLevel(L, { idle: true }).result;
  const pings = []; for (let s = 1; s <= 8; s++) { const q = playLevel(L, { skill: 0.85, seed: s * 17 + 3 }); if (q.result === 'won') pings.push(q.pings); }
  pings.sort((a, b) => a - b);
  out[B.id] = { ease: C.ease, gapMul: C.gapMul, par: pings.length ? pings[pings.length >> 1] : undefined, rate: r };
  console.error(B.id, 'target', target.toFixed(2), 'start', r0.toFixed(2), 'final', r.toFixed(2), JSON.stringify(C), 'feasible', feas, 'idle', idle, 'par', out[B.id].par, 'speed', L.speed, 'fade', L.fade);
}
console.log(JSON.stringify(out));
