// After a 3-star run (best strategy from tb-g<gear>.txt), count blocks scored as demolished that still stand upright near their start spot.
const G = '/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane';
const R = (await import(G + '/node_modules/@dimforge/rapier2d-compat/dist/rapier.mjs')).default;
const { createSim, gearFrom, STEP } = await import(G + '/src/sim.js');
const { LEVELS, prepLevel } = await import(G + '/src/levels.js');
import fs from 'fs';
await R.init();
const g = +process.argv[2];
const lines = fs.readFileSync(`/tmp/g3/tb-g${g}.txt`, 'utf8').split('\n').filter(l => l.startsWith('L'));
let tot = 0, totDown = 0;
for (let li = 1; li <= 40; li++) {
  const lv = prepLevel(LEVELS[li - 1]); const [hf, per, amp] = lines[li - 1].match(/\[(.*)\]/)[1].split(',').map(Number);
  const S = createSim(R, lv, gearFrom({ ball: g, motor: g, payout: 0 })); const T = lv.time + g * 5; let t = 0;
  const cx = (lv.targetMinX + lv.targetMaxX) / 2, half = (lv.targetMaxX - lv.targetMinX) / 2 + amp;
  while (t < T) { S.ctl.tx = cx + half * Math.sign(Math.sin(2 * Math.PI * t / per)); S.ctl.tl = lv.jibY - lv.topY * hf; S.step(); S.events.length = 0; t += STEP; if (S.stats.protHits >= 3) break; if (S.stats.targetsDone >= S.stats.targets && S.pct() * 100 >= lv.stars[2]) break; }
  for (let k = 0; k < 120; k++) { S.ctl.tx = S.trolley.x; S.step(); S.events.length = 0; }
  let up = 0, down = 0;
  for (const b of S.blocks) {
    if (b.removed || b.kind === 'chunk' || b.kind === 'prop' || b.protect || !b.down) continue; down++;
    const p = b.body.translation(); const r = Math.abs(Math.atan2(Math.sin(b.body.rotation()), Math.cos(b.body.rotation())));
    if (r < 0.35 && (b.y0 - p.y) < 1.0) up++;
  }
  tot += up; totDown += down;
  if (up) console.log(`L${li} ${lv.name}: ${Math.floor(S.pct() * 100)}% scored, ${up} blocks counted as demolished but upright within 1 m of start height`);
  S.free();
}
console.log(`gear ${g}: ${tot} upright-but-counted blocks of ${totDown} intact blocks counted down, over 40 contracts`);
