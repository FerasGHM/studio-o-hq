// Endless mode: an ever-growing chain of planets. Each new hop is checked to be reachable before it is added.
import { createState, step, tap, setLimits, orbitPeriod, DT } from './sim.js';

function rnd(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }

export function createEndless(seed = (Math.random() * 1e9) | 0) {
  const r = rnd(seed);
  const lv = { name: 'Endless', endless: true, planets: [{ x: 0, y: 0, r: 24, o: 70, s: 1 }], mines: [], sweepers: [], stars: [], startAngle: Math.PI };
  const gen = { r, heading: 0, n: 1 };
  for (let i = 0; i < 4; i++) addPlanet(lv, gen);
  const st = createState(lv);
  return { lv, st, gen };
}

function reachable(lv, from) {
  // one-hop check from planet `from` to planet from+1, static hazards only (moving ones always leave a window)
  const sub = { planets: [lv.planets[from], lv.planets[from + 1]].map((p, i) => ({ ...p, path: undefined, pulse: undefined, goal: i === 1 })), mines: lv.mines.filter(m => !m.path), sweepers: [], stars: [] };
  const st0 = createState(sub);
  const per = Math.ceil(orbitPeriod(sub, st0) / DT);
  let ok = 0;
  for (let w = 0; w < per; w += 3) {
    const s = structuredClone(st0); s.ev = [];
    for (let i = 0; i < w; i++) step(sub, s);
    tap(sub, s); let n = 0; while (s.mode === 'fly' && !s.dead && n++ < 900) step(sub, s);
    if (s.done) ok++;
  }
  return ok >= 5;
}

export function addPlanet(lv, gen) {
  const { r } = gen;
  const prev = lv.planets[lv.planets.length - 1];
  const lvl = gen.n; // difficulty grows with count
  for (let attempt = 0; attempt < 30; attempt++) {
    const small = r() < Math.min(0.35, lvl * 0.01);
    const pr = small ? 12 + r() * 6 : 18 + r() * 14;
    const o = small ? 36 + r() * 12 : pr + 36 + r() * 22;
    const gap = 50 + r() * 70 + Math.min(110, lvl * 3.2);
    // wander up and down but stay within a band
    let h = gen.heading + (r() - 0.5) * 1.6;
    if (prev.y > 260) h = -Math.abs(h) - 0.3; else if (prev.y < -260) h = Math.abs(h) + 0.3;
    h = Math.max(-1.1, Math.min(1.1, h));
    const d = prev.o + o + gap;
    const p = { x: prev.x + Math.cos(h) * d, y: prev.y + Math.sin(h) * d, r: pr, o, s: 1 };
    if (lvl > 18 && r() < 0.25) p.pulse = { on: 1 + r() * 0.6, off: 0.6 + r() * 0.4, ph: r() };
    else if (lvl > 10 && r() < 0.3) p.path = { dy: 40 + r() * 50, T: 3 + r() * 2, ph: r() };
    const added = [];
    if (lvl > 4 && r() < Math.min(0.75, 0.25 + lvl * 0.02)) {
      // a mine near the straight line between the two, pushed to one side so a route stays open
      const t = 0.45 + r() * 0.1, side = (r() < 0.5 ? -1 : 1) * (55 + r() * 35);
      const mx = prev.x + (p.x - prev.x) * t - Math.sin(h) * side, my = prev.y + (p.y - prev.y) * t + Math.cos(h) * side;
      const m = { x: mx, y: my, r: 14 + r() * 6 };
      if (lvl > 14 && r() < 0.4) m.path = { dy: 50 + r() * 50, T: 2 + r() * 1.5, ph: r() };
      const amp = m.path ? m.path.dy : 0;
      const clear = q => Math.hypot(mx - q.x, my - q.y) > q.o + m.r + 30 + amp;
      if (clear(prev) && clear(p)) added.push(m);
    }
    lv.planets.push(p); lv.mines.push(...added);
    if (reachable(lv, lv.planets.length - 2)) {
      if (lvl > 24 && r() < 0.25) lv.sweepers.push({ p: lv.planets.length - 1, rad: p.o + 30 + r() * 20, w: (r() < 0.5 ? -1 : 1) * (0.8 + r() * 0.6), r: 13 });
      gen.heading = h; gen.n++;
      return;
    }
    lv.planets.pop(); lv.mines.splice(lv.mines.length - added.length, added.length);
  }
  // fallback: a plain, safe planet straight ahead
  lv.planets.push({ x: prev.x + prev.o + 160, y: prev.y, r: 22, o: 62, s: 1 }); gen.n++;
}

// Keep 4 planets ahead of the comet; drop nothing (levels stay small enough).
export function extendEndless(e) {
  while (e.lv.planets.length - 1 - e.st.k < 4) addPlanet(e.lv, e.gen);
  setLimits(e.lv, e.st);
}
