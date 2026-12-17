// Gate-2 variant of probe-fork.mjs: the same measurement over 60 consecutive dailies (9 Dec 2026 on).
// Auditor probe: for every fork with a blocked branch, is there time to see the plug and still pick the open branch?
//  u_dec : latest bat position (scanned back from the plug) (centred in the passage, no vertical speed) from which an all-seeing bot (the builder's brain, omni,
//          skill 1, no pings) still gets past the plug.
//  u_act : earliest position at which a player can be steering on the plug's information: ping fired as soon as the plug is
//          within ring range (720), ring travel time to the plug, plus a 0.25 s reaction.
//  margin = (u_dec - u_act) / speed, in seconds. Below 0: the plug cannot be seen in time with any ping. The ping window
//  (how long the player has to fire that ping) is margin + 0 s, since firing later only delays the reveal.
// Usage: node probe-fork.mjs <gameDir>
const [dir] = process.argv.slice(2);
const { newRun, start, step, RING_SPEED } = await import(dir + '/src/sim.js');
const { LEVELS, dailyLevel } = await import(dir + '/src/levels.js');
const { makeBrain } = await import(dir + '/tools/brain.mjs');
const { distPoly } = await import(dir + '/src/cave.js');
const R = 720, REACT = 0.25;
function survive(L, plugIdx, u0) {
  const S = newRun(L); start(S); S.rings.length = 0; S.events.length = 0; S.t = 2;
  const c = S.cave, plug = c.solids.filter(s => s.kind === 'plug')[plugIdx];
  S.bat.u = u0; S.bat.v = (c.T(u0) + c.B(u0)) / 2; S.bat.vv = 0;
  const br = makeBrain(S, 1, 1, true, false);
  while (!S.done && S.bat.u < plug.x1 + 150) { const a = br.act(); step(S, a.input); S.events.length = 0; }
  return !S.done || S.done === 'won';
}
const rows = [];
for (const L of [...Array(60)].map((_, i) => Object.assign(dailyLevel(new Date(Date.UTC(2026, 11, 9 + i))), { id: "daily+" + i }))) {
  const S0 = newRun(L), c = S0.cave, plugs = c.solids.filter(s => s.kind === 'plug');
  plugs.forEach((plug, pi) => {
    const isl = c.solids.filter(s => s.kind === 'island').find(s => s.x0 < plug.x0 && s.x1 > plug.x1);
    let udec = null;
    for (let u = plug.x0; u > plug.x0 - 1000; u -= 6) if (survive(L, pi, u)) { udec = u; break; }
    // earliest ping that reaches the plug, bat on the centre line
    let up = plug.x0 - 1000; while (distPoly(plug, up, (c.T(up) + c.B(up)) / 2) > R) up += 4;
    const spd = L.speed, tRing = distPoly(plug, up, (c.T(up) + c.B(up)) / 2) / RING_SPEED;
    const uact = up + spd * (tRing + REACT);
    const margin = udec === null ? null : (udec - uact) / spd;
    const r = { id: L.id, fork: pi + 1, speed: spd, islandTip: Math.round(isl ? isl.x0 : -1), plugX0: Math.round(plug.x0), plugAfterTip: isl ? Math.round(plug.x0 - isl.x0) : null, latestDecision: udec === null ? null : Math.round(udec), earliestUsefulInfo: Math.round(uact), margin_s: margin === null ? 'never survivable' : +margin.toFixed(2) };
    rows.push(r); console.log(JSON.stringify(r));
  });
}
const bad = rows.filter(r => typeof r.margin_s !== 'number' || r.margin_s < 0), tight = rows.filter(r => typeof r.margin_s === 'number' && r.margin_s >= 0 && r.margin_s < 0.3);
console.log(`blocked forks: ${rows.length}; plug cannot be seen in time (margin < 0): ${bad.length} [${bad.map(r => r.id + '#' + r.fork).join(', ')}]; tight (0-0.3 s): ${tight.length} [${tight.map(r => r.id + '#' + r.fork).join(', ')}]`);
