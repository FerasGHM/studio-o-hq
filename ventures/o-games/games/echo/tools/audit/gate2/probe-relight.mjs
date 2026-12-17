// Auditor probe: a later ring that only grazes a wall column overwrites that column's brightness (strTop/strBot)
// and lit time. If the column was brightly visible, it goes dark at once. Counts such "darkened by re-light" events
// Only columns ahead of the bat are counted. Uses the builder's brain bot (skill 0.6, human model), per cave, and by ring source.
// Usage: node probe-relight.mjs <gameDir> <N>
const [dir, NS] = process.argv.slice(2);
const { newRun, start, step, ping } = await import(dir + '/src/sim.js');
const { LEVELS } = await import(dir + '/src/levels.js');
const { makeBrain } = await import(dir + '/tools/brain.mjs');
const N = +NS;
const shown = (S, lit, str) => { const a = S.t - lit; let v = a < 0 ? 0 : Math.max(0, 1 - a / S.fade); return v * v * (3 - 2 * v) * str; };
let tot = { ev: 0, cols: 0 }; const bySrc = {};
for (const L of LEVELS) {
  let ev = 0, cols = 0, runs = 0, frames = 0;
  for (let s = 1; s <= N; s++) {
    const S = newRun(L); start(S); const br = makeBrain(S, 0.6, s * 7 + 1, false, true); runs++;
    const n = S.cave.n; const pl = [new Float32Array(n), new Float32Array(n)], ps = [new Float32Array(n), new Float32Array(n)];
    while (!S.done && S.t < 150) {
      for (const [i, lit, str] of [[0, S.litTop, S.strTop], [1, S.litBot, S.strBot]]) { pl[i].set(lit); ps[i].set(str); }
      const before = S.t;
      const a = br.act(); if (a.ping) ping(S); step(S, a.input); S.events.length = 0;
      let hit = 0;
      for (const [i, lit, str, by] of [[0, S.litTop, S.strTop, S.byTop], [1, S.litBot, S.strBot, S.byBot]]) {
        const k0 = Math.max(0, Math.floor((S.bat.u + 20) / 12)), k1 = Math.min(n - 1, Math.floor((S.bat.u + 900) / 12));
        for (let k = k0; k <= k1; k++) if (lit[k] !== pl[i][k] && pl[i][k] > -50) {
          const old = shown({ t: S.t, fade: S.fade }, pl[i][k], ps[i][k]), now = shown(S, lit[k], str[k]);
          if (old > 0.5 && now < old - 0.35) { hit++; const R = S.rings.find(R => R.t0 === by[k]); const src = R ? R.src : 'gone'; bySrc[src] = (bySrc[src] || 0) + 1; }
        }
      }
      if (hit) { ev++; cols += hit; }
    }
  }
  tot.ev += ev; tot.cols += cols;
  console.log(L.id.padEnd(5), 'frames with darkening', String(ev).padEnd(5), 'columns darkened', String(cols).padEnd(6), 'per run', (cols / runs).toFixed(1));
}
console.log('TOTAL frames', tot.ev, 'columns', tot.cols, 'by ring source', JSON.stringify(bySrc));
