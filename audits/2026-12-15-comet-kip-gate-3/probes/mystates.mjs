// Auditor gate-3: own mid-level states. Random alive hops (seed 314159), k = 1..ceil(hops/2)+1 hops in, for every level. Usage: GAME=... node mystates.mjs > states.json
const G = process.env.GAME; const { createState, step, tap, orbitPeriod, DT } = await import(G + '/src/sim.js');
const { LEVELS } = await import(G + '/src/levels.js');
let seed = 314159; const rnd = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);
const clone = s => { const c = structuredClone(s); c.ev = []; return c; };
const fly = (lv, s) => { let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 1200) step(lv, s); return s; };
const out = LEVELS.map(lv => {
  let st = createState(lv); const want = Math.ceil((lv.planets.length - 1) / 2) + (rnd() < 0.5 ? 1 : 0); let hops = 0;
  while (hops < want) {
    const per = Math.ceil(orbitPeriod(lv, st) / DT) * 2; const opts = []; const s = clone(st);
    for (let w = 0; w < per; w += 2) { for (let k = 0; k < 2 && w; k++) step(lv, s); if (s.dead || s.mode !== 'orbit') break; const c = clone(s); tap(lv, c); fly(lv, c); if (!c.dead && !c.done && c.k !== st.k) opts.push(c); }
    if (!opts.length) break; st = opts[Math.floor(rnd() * opts.length)]; hops++;
  }
  if (!hops) return null; const { ev, ...rest } = st; return rest;
});
console.log(JSON.stringify(out));
