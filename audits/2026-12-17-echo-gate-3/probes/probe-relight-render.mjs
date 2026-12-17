// Auditor probe (gate 2): probe-relight checks the sim's stored brightness. This one applies the renderer's own alpha
// formula (render.js alphaOf at ac61792, including the new fresh-light ramp min(1, age/0.06)) at 60 Hz and counts
// wall columns and solids ahead of the bat whose drawn alpha falls by more than 0.35 from one drawn frame to the next
// while they were above 0.5: lit rock that blinks dark. Exit and entrance light are excluded (columns there are skipped).
// Usage: node probe-relight-render.mjs <gameDir> <N> [noramp]
const [dir, NS] = process.argv.slice(2);
const { newRun, start, step, ping } = await import(dir + '/src/sim.js');
const { LEVELS } = await import(dir + '/src/levels.js');
const { makeBrain } = await import(dir + '/tools/brain.mjs');
const N = +NS, RAMP = process.argv[4] !== "noramp"; // "noramp": control run without the 0.06 s ramp
const drawn = (S, lit, str = 1) => { const a = S.t - lit; let v = a < 0 ? 0 : Math.max(0, 1 - a / S.fade); return v * v * (3 - 2 * v) * str * (RAMP ? Math.min(1, a / 0.06) : 1); };
let T = { colEv: 0, solEv: 0, runs: 0, frames: 0, framesWithDip: 0 };
for (const L of LEVELS) {
  let colEv = 0, solEv = 0, fr = 0, frd = 0;
  for (let s = 1; s <= N; s++) {
    const S = newRun(L); start(S); const br = makeBrain(S, 0.6, s * 7 + 1, false, true); T.runs++;
    const n = S.cave.n; const prev = [new Float32Array(n), new Float32Array(n)]; const prevS = new Map();
    let i = 0;
    while (!S.done && S.t < 150) {
      const a = br.act(); if (a.ping) ping(S); step(S, a.input); S.events.length = 0;
      if (++i % 2) continue; // renderer runs at 60 Hz
      fr++; let dip = 0;
      const k0 = Math.max(0, Math.floor((S.bat.u + 20) / 12)), k1 = Math.min(n - 1, Math.floor((S.bat.u + 900) / 12));
      [[S.litTop, S.strTop], [S.litBot, S.strBot]].forEach(([lit, str], j) => {
        for (let k = 0; k < n; k++) { const v = drawn(S, lit[k], str[k]); if (k >= k0 && k <= k1 && k * 12 > 760 && k * 12 < S.cave.len - 700 && prev[j][k] > 0.5 && v < prev[j][k] - 0.35) { colEv++; dip++; } prev[j][k] = v; }
      });
      for (const so of S.cave.solids) { if (so.kind === 'rubble') continue; const v = drawn(S, so.lit ?? -99); const p = prevS.get(so) || 0; if (so.x1 > S.bat.u && so.x0 < S.bat.u + 900 && p > 0.5 && v < p - 0.35) { solEv++; dip++; } prevS.set(so, v); }
      if (dip) frd++;
    }
  }
  T.colEv += colEv; T.solEv += solEv; T.frames += fr; T.framesWithDip += frd;
  console.log(L.id.padEnd(5), 'drawn frames', String(fr).padEnd(6), 'frames with a blink', String(frd).padEnd(5), 'wall columns blinking dark', String(colEv).padEnd(6), 'solids blinking dark', solEv);
}
console.log('TOTAL runs', T.runs, 'drawn frames', T.frames, 'frames with a blink', T.framesWithDip, `(${(100 * T.framesWithDip / T.frames).toFixed(1)}%)`, 'wall-column blinks', T.colEv, 'solid blinks', T.solEv);
