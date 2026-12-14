// Builder helper: the game state after the exact-aim route's first ceil(hops/2) hops (widest forward windows),
// so a browser probe can drop the real game into a genuine mid-level position. Usage: node midstate.mjs <gameDir> > states.json
import { createState } from '../../src/sim.js';
const G = process.argv[2];
const { LEVELS } = await import(G + '/src/levels.js');
const { windows, outcome } = await import('../../tools/lib/eval.mjs');
const out = LEVELS.map(lv => {
  let st = createState(lv); const g = lv.planets[st.goal], dist = k => Math.hypot(lv.planets[k].x - g.x, lv.planets[k].y - g.y);
  const route = [];
  while (!st.done && route.length < 12) {
    const here = dist(st.k); let good = windows(lv, st);
    const fwd = good.filter(w => w.key === 'D' || dist(+w.key) < here); good = fwd.length ? fwd : good;
    if (!good.length) break;
    good.sort((a, b) => (b.w1 - b.w0) - (a.w1 - a.w0));
    const s = outcome(lv, st, (good[0].w0 + good[0].w1) >> 1); if (s.dead || s.done) break;
    st = s; route.push(st.k);
    if (route.length >= Math.ceil((lv.planets.length - 1) / 2)) break;
  }
  const { ev, ...rest } = st; return route.length ? rest : null;
});
console.log(JSON.stringify(out));
