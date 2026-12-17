// Auditor probe (gate 2): does the sim emit the 'spider' event (which main.js maps to A.spider) in spider caves, and when?
// node probe-spider-sound.mjs <gameDir>
const [dir] = process.argv.slice(2);
const { newRun, start, step, ping } = await import(dir + '/src/sim.js');
const { LEVELS } = await import(dir + '/src/levels.js');
const { makeBrain } = await import(dir + '/tools/brain.mjs');
for (const L of LEVELS.filter(l => l.id.startsWith('4-'))) {
  const S = newRun(L); start(S); const br = makeBrain(S, 0.6, 8, false, true); let ev = 0, firstAhead = [];
  while (!S.done && S.t < 150) { const a = br.act(); if (a.ping) ping(S); step(S, a.input); for (const e of S.events) if (e.type === 'spider') { ev++; firstAhead.push(Math.round(e.u - S.bat.u)); } S.events.length = 0; }
  console.log(L.id, 'spiders', S.cave.spiders.length, 'spider sound events', ev, 'distance ahead of bat when heard', JSON.stringify(firstAhead), S.done);
}
