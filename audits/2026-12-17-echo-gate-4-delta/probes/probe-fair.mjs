// Auditor probe: plays every cave with the builder's brain bot (unmodified, imported) and classifies every death.
// Usage: node probe-fair.mjs <gameDir> <skill> <N> [human 0|1] [idPrefix]  -> JSON lines on stdout
const [dir, skillS, NS, humanS, only] = process.argv.slice(2);
const { newRun, start, step, ping, DT } = await import(dir + '/src/sim.js');
const { LEVELS } = await import(dir + '/src/levels.js');
const { makeBrain } = await import(dir + '/tools/brain.mjs');
const { idxOf, distPoly, BAT_R } = await import(dir + '/src/cave.js');
const skill = +skillS, N = +NS, human = humanS === '1';
for (const L of LEVELS) {
  if (only && !L.id.startsWith(only)) continue;
  for (let s = 1; s <= N; s++) {
    const S = newRun(L); start(S);
    const br = makeBrain(S, skill, s * 7 + 1, false, human);
    const trig = new Map(); const hist = []; let empties = 0;
    while (!S.done && S.t < 150) {
      const prev = S.cave.rocks.map(k => k.state);
      const a = br.act(); if (a.ping) ping(S); step(S, a.input);
      S.cave.rocks.forEach((k, i) => { if (prev[i] === 'hang' && k.state === 'shake') { const R = S.rings.find(R => R.t0 === k.by); trig.set(k, { t: S.t, d: Math.round(k.u - S.bat.u), src: R ? R.src : '?' }); } });
      for (const e of S.events) if (e.type === 'empty') empties++;
      hist.push(S.charges); if (hist.length > 240) hist.shift();
      S.events.length = 0;
    }
    const out = { id: L.id, seed: s, result: S.done || 'timeout', t: +S.t.toFixed(1), pct: Math.floor(Math.min(1, S.bat.u / S.cave.len) * 100), pings: S.pingsUsed, lunas: S.lunasGot, empties };
    if (S.done === 'dead') {
      const b = S.bat, c = S.cave, w = S.lastHit; out.what = w; out.minCharge2s = +Math.min(...hist).toFixed(2);
      let lit = -99;
      if (w === 'wall') { const k = idxOf(b.u, c.n); lit = Math.abs(b.v - c.T(b.u)) < Math.abs(b.v - c.B(b.u)) ? S.litTop[k] : S.litBot[k]; for (let j = -1; j <= 1; j++) { const kk = Math.max(0, Math.min(c.n - 1, k + j)); lit = Math.max(lit, Math.abs(b.v - c.T(b.u)) < Math.abs(b.v - c.B(b.u)) ? S.litTop[kk] : S.litBot[kk]); } }
      else if (w === 'rock') { let best = null, bd = 1e9; for (const k of c.rocks) { const d = Math.abs(k.u - b.u); if (d < bd) { bd = d; best = k; } } lit = best.lit; out.rockState = best.state; const tr = trig.get(best); if (tr) { out.trigDist = tr.d; out.trigSrc = tr.src; out.sinceTrig = +(S.t - tr.t).toFixed(2); } }
      else if (w === 'spider' || w === 'thread') { let best = null, bd = 1e9; for (const sp of c.spiders) { const d = Math.abs(sp.u - b.u); if (d < bd) { bd = d; best = sp; } } lit = best.lit; out.everLit = best.lit > -9; }
      else { let best = null, bd = 1e9; for (const so of c.solids) { if (so.kind !== w) continue; const d = distPoly(so, b.u, b.v); if (d < bd) { bd = d; best = so; } } if (best) lit = best.lit; }
      out.litAge = lit > -50 ? +(S.t - lit).toFixed(2) : null; out.fade = S.fade;
    }
    console.log(JSON.stringify(out));
  }
}
