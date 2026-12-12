// Auditor probe: replicate main.js loadLevel (truck starts 11 m back and drives in; no spraying until parked)
// and list cats that are already lost (or doomed: hp < 0.3) when the player first gets control.
// Also: level pre-burn seconds, burning cells and damage at arrival. Usage: node probe-arrival.mjs <gameDir>
const dir = process.argv[2];
const { createSim, gearFrom, STEP } = await import(dir + '/src/sim.js');
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
let impossible3 = 0;
for (let li = 0; li < LEVELS.length; li++) {
  const lostAt = [], hp = [];
  let arrive = 0, dmg = 0, burning = 0, n = 0;
  for (let run = 0; run < 5; run++) {
    const lv = prepLevel(LEVELS[li]), S = createSim(lv, gearFrom({}));
    S.truck.x = lv.spots[0].x - 11; S.truck.to = 0; S.basket.x = S.truck.x + 5.3;
    let t = 0; while (S.truck.to != null) { S.step(); t += STEP; }
    arrive = t; dmg = S.damage(); burning = S.burning; n = S.cats.length;
    // + 1.0 s reaction time for a human to start aiming
    for (let i = 0; i < 60; i++) S.step();
    lostAt.push(S.cats.filter(c => c.st === 'lost').length);
    hp.push(S.cats.filter(c => c.st !== 'lost' && c.hp < 0.4).length);
  }
  const lost = Math.min(...lostAt);
  if (lost > 0) impossible3++;
  console.log(`L${String(li + 1).padEnd(3)}${LEVELS[li].name.padEnd(16)} pre ${prepLevel(LEVELS[li]).pre.toFixed(1)}s  arrive ${arrive.toFixed(1)}s  dmg@arrive ${(dmg * 100).toFixed(0)}%  burning ${burning}  cats ${n}  lost by arrival+1s: min ${lost} max ${Math.max(...lostAt)}  hp<0.4: ${Math.max(...hp)}${lost ? '  <- 3 stars impossible' : ''}`);
}
console.log(`\nlevels where a cat is lost before the player can act (every run): ${impossible3}/40`);
