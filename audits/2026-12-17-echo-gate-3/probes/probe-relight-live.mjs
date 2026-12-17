// Auditor probe (gate 3): blinks in lit rock, using the renderer's CURRENT alpha formula, read from the build's own
// src/render.js at run time (the `const alphaOf = ...;` line is extracted and evaluated), so the probe cannot drift
// from the renderer the way gate 2's hard-coded 0.06 s ramp did. Walls use the renderer's 1/28 quantisation.
// Counts, at 60 Hz, items ahead of the bat (u+20..u+900, entrance/exit light excluded) whose drawn alpha falls from
// > 0.5 by more than 0.35 (gate-2 criterion) and, stricter, by more than 0.10 in one drawn frame.
// Covers wall columns, static solids (not rubble), hanging/shaking rocks and spiders.
// Usage: node probe-relight-live.mjs <gameDir> <N>
import { readFileSync } from 'fs';
const [dir, NS] = process.argv.slice(2); const N = +NS;
const { newRun, start, step, ping } = await import(dir + '/src/sim.js');
const { LEVELS } = await import(dir + '/src/levels.js');
const { makeBrain } = await import(dir + '/tools/brain.mjs');
const src = readFileSync(dir + '/src/render.js', 'utf8');
const m = src.match(/const alphaOf = (\([^)]*\) => \{[^\n]*\});/); if (!m) throw new Error('alphaOf not found');
console.log('alphaOf from render.js:', m[1]);
const mk = new Function('now', 'fade', 'exitLight', 'fx', 'return ' + m[1]);
const fx = { deathReveal: 0 }, exitLight = () => 0;
const T = { frames: 0, fr35: 0, fr10: 0, ev35: { col: 0, sol: 0, rock: 0, spider: 0 }, ev10: { col: 0, sol: 0, rock: 0, spider: 0 } };
for (const L of LEVELS) {
  let fr = 0, f35 = 0, f10 = 0; const e35 = { col: 0, sol: 0, rock: 0, spider: 0 }, e10 = { col: 0, sol: 0, rock: 0, spider: 0 };
  for (let s = 1; s <= N; s++) {
    const S = newRun(L); start(S); const br = makeBrain(S, 0.6, s * 7 + 1, false, true);
    const n = S.cave.n; const prev = [new Float32Array(n), new Float32Array(n)]; const prevO = new Map(); let i = 0;
    while (!S.done && S.t < 150) {
      const a = br.act(); if (a.ping) ping(S); step(S, a.input); S.events.length = 0;
      if (++i % 2) continue; fr++;
      const alphaOf = mk(S.t, S.fade, exitLight, fx);
      let d35 = 0, d10 = 0; const lo = S.bat.u + 20, hi = S.bat.u + 900, inWin = u => u >= lo && u <= hi && u > 760 && u < S.cave.len - 700;
      const chk = (kind, p, v, u) => { if (!inWin(u) || p <= 0.5) return; if (v < p - 0.35) { e35[kind]++; d35++; } if (v < p - 0.10) { e10[kind]++; d10++; } };
      [[S.litTop, S.strTop], [S.litBot, S.strBot]].forEach(([lit, str], j) => { for (let k = 0; k < n; k++) { const u = k * 12, v = Math.round(alphaOf(lit[k], u, str[k]) * 28) / 28; chk('col', prev[j][k], v, u); prev[j][k] = v; } });
      for (const so of S.cave.solids) { if (so.kind === 'rubble') continue; const v = alphaOf(so.lit ?? -99, so.cx); const p = prevO.get(so) ?? 0; if (so.x1 > lo && so.x0 < hi) chk('sol', p, v, so.cx); prevO.set(so, v); }
      for (const r of S.cave.rocks) { if (r.state === 'gone') continue; const v = r.state === 'fall' ? 1 : alphaOf(r.lit, r.u); chk('rock', prevO.get(r) ?? 0, v, r.u); prevO.set(r, v); }
      for (const sp of S.cave.spiders) { const v = alphaOf(sp.lit, sp.u); chk('spider', prevO.get(sp) ?? 0, v, sp.u); prevO.set(sp, v); }
      if (d35) f35++; if (d10) f10++;
    }
  }
  T.frames += fr; T.fr35 += f35; T.fr10 += f10; for (const k in e35) { T.ev35[k] += e35[k]; T.ev10[k] += e10[k]; }
  console.log(L.id.padEnd(5), 'frames', String(fr).padEnd(6), 'blink>0.35 frames', String(f35).padEnd(5), JSON.stringify(e35), ' dip>0.10 frames', String(f10).padEnd(5), JSON.stringify(e10));
}
console.log('TOTAL frames', T.frames, 'frames with a >0.35 blink', T.fr35, `(${(100 * T.fr35 / T.frames).toFixed(2)}%)`, JSON.stringify(T.ev35), '| frames with a >0.10 dip', T.fr10, `(${(100 * T.fr10 / T.frames).toFixed(2)}%)`, JSON.stringify(T.ev10));
