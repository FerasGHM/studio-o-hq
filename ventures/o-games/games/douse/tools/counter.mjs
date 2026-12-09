// Backdraft counter check: for every smoke-logged ("glowing") window at arrival, park the basket in reach and keep
// the jet on that window until the glass gives. Reports whether the room flashed (backdraft) or vented safely.
// node tools/counter.mjs 9,13,27,...   (1-based call-out numbers)
import { createSim, gearFrom, STEP } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
const list = process.argv[2].split(',').map(Number), delay = +(process.argv[3] || 0); // seconds after control before spraying
for (const n of list) {
  const li = n - 1, lv0 = prepLevel(LEVELS[li], li), S0 = createSim(lv0, gearFrom({}));
  const risky = S0.windows.map((w, i) => [w, i]).filter(([w]) => S0.winRisk(w) > 0.6 && w.side === 'L').map(([, i]) => i);
  const out = [];
  for (const wi of risky) {
    const lv = prepLevel(LEVELS[li], li), S = createSim(lv, gearFrom({})), w = S.windows[wi];
    const sp = lv.spots.findIndex(p => p.dir === 1 && Math.abs(p.x + 5.3 - w.x) < 4);
    S.truck.spot = sp; S.truck.x = lv.spots[sp].x; S.basket.x = S.truck.x + 5.3; S.truck.to = null;
    let t = 0, bd = false, broke = false;
    S.ctl.goto = Math.max(S.basket.minY, w.y - 1.2);
    while (t < 60 && !broke) {
      S.ctl.ax = w.x; S.ctl.ay = w.y; S.ctl.nozzle = 'jet'; S.ctl.spray = t > 2.4 + delay;
      S.step(); t += STEP;
      for (const e of S.events) { if (e.type === 'backdraft') bd = true; if (e.type === 'glass' && Math.abs(e.x - w.x) < 0.3) broke = true; }
      S.events.length = 0;
    }
    out.push(`win#${wi} ${broke ? (bd ? 'BACKDRAFT' : 'vented safely') : 'held'} @${t.toFixed(1)}s`);
  }
  console.log(`${Math.floor(li / 10) + 1}-${li % 10 + 1} ${LEVELS[li].name}: ${risky.length} glowing window(s) at arrival; ${out.join('; ') || '-'}`);
}
