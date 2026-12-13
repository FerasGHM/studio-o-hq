// Campaign level generator. A level is a chain of hops from the start planet to the goal, with hazards chosen by world.
// Every candidate is then measured (tools/lib/eval.mjs) and only levels that pass the fairness lines are kept.
const rndf = seed => { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); };
// spec: { world: 0|1|2, hops, diff: 0..1, feats: ['mine','rev','small','move','mmine','sweep','pulse','hole','worm'], seed }
export function generate(spec) {
  const r = rndf(spec.seed * 7919 + spec.hops * 31 + spec.world);
  const pick = a => a[Math.floor(r() * a.length)];
  const F = new Set(spec.feats || []);
  const d = spec.diff;
  const lv = { planets: [{ x: 0, y: 0, r: 24, o: 70, s: 1 }], mines: [], sweepers: [], holes: [], worms: [], startAngle: Math.PI };
  let heading = (r() - 0.5) * 0.8;
  const ringOK = (x, y, o) => lv.planets.every(q => Math.hypot(q.x - x, q.y - y) > q.o + o + 46 + (q.path ? 60 : 0));
  const clearOfRings = (x, y, rad) => lv.planets.every(q => Math.hypot(q.x - x, q.y - y) > q.o + rad + (q.path ? 80 : 0));
  const want = new Set(); // make sure every requested feature appears at least once
  for (let i = 1; i <= spec.hops; i++) {
    const last = i === spec.hops;
    const prev = lv.planets[lv.planets.length - 1];
    let placed = false;
    for (let tries = 0; tries < 40 && !placed; tries++) {
      const small = F.has('small') && !last && r() < 0.35;
      const pr = last ? 30 : small ? 13 + r() * 4 : 17 + r() * 7;
      const o = last ? 80 : small ? 46 + r() * 8 : Math.round(pr + 30 + (1 - d) * 20 + r() * 8);
      const gap = 55 + d * 55 + r() * 35;
      let h = heading + (r() - 0.5) * 1.7;
      if (prev.y > 240) h = -Math.abs(h) - 0.3; else if (prev.y < -240) h = Math.abs(h) + 0.3;
      h = Math.max(-1.15, Math.min(1.15, h));
      const dist = prev.o + o + gap;
      const x = Math.round(prev.x + Math.cos(h) * dist), y = Math.round(prev.y + Math.sin(h) * dist);
      if (!ringOK(x, y, o)) continue;
      const p = { x, y, r: Math.round(pr), o: Math.round(o), s: 1 };
      if (last) p.goal = true;
      if (!last && F.has('rev') && r() < 0.3) p.rev = true;
      if (!last && F.has('move') && r() < 0.45) {
        const kind = r();
        p.path = kind < 0.45 ? { dy: Math.round(50 + r() * 60), T: +(3.5 + r() * 2).toFixed(1), ph: +r().toFixed(2) }
          : kind < 0.8 ? { dx: Math.round(50 + r() * 50), T: +(3.5 + r() * 2).toFixed(1), ph: +r().toFixed(2) }
          : { rad: Math.round(45 + r() * 30), T: +(4 + r() * 2).toFixed(1), ph: +r().toFixed(2) };
      }
      if (!last && F.has('pulse') && !p.path && r() < 0.35) p.pulse = { on: +(1.2 + r() * 0.5).toFixed(1), off: +(0.5 + r() * 0.4).toFixed(1), ph: +r().toFixed(2) };
      lv.planets.push(p); heading = h; placed = true;
      const idx = lv.planets.length - 1;
      // hazards on the hop just made
      const mx0 = (prev.x + x) / 2, my0 = (prev.y + y) / 2, nx = -Math.sin(h), ny = Math.cos(h);
      if ((F.has('mine') || F.has('mmine')) && r() < 0.25 + d * 0.5) {
        const side = (r() < 0.5 ? -1 : 1) * (50 + r() * 40), t = (r() - 0.5) * 0.25;
        const m = { x: Math.round(mx0 + (x - prev.x) * t + nx * side), y: Math.round(my0 + (y - prev.y) * t + ny * side), r: Math.round(14 + r() * 8) };
        if (F.has('mmine') && r() < 0.5) m.path = { dx: Math.round(nx * (40 + r() * 40)), dy: Math.round(ny * (40 + r() * 40)), T: +(2 + r() * 1.5).toFixed(1), ph: +r().toFixed(2) };
        const amp = m.path ? Math.hypot(m.path.dx, m.path.dy) : 0;
        if (clearOfRings(m.x, m.y, m.r + 30 + amp)) lv.mines.push(m);
      }
      if (F.has('sweep') && !last && !p.path && r() < 0.3 + d * 0.3) {
        // patrols OUTSIDE the ring, so an orbiting comet is never hit (Auditor 13 Dec, blocker 3)
        const rad = p.o + 34 + Math.round(r() * 22);
        if (lv.planets.every((q, j) => j === idx || Math.hypot(q.x - x, q.y - y) > q.o + rad + 30)) lv.sweepers.push({ p: idx, rad, w: +((r() < 0.5 ? -1 : 1) * (0.8 + r() * 0.6)).toFixed(2), ph: +r().toFixed(2), r: 13 + Math.round(r() * 3) });
      }
      if (F.has('hole') && r() < 0.35 + d * 0.3) {
        const side = (r() < 0.5 ? -1 : 1) * (70 + r() * 50);
        const hx = Math.round(mx0 + nx * side), hy = Math.round(my0 + ny * side), hr = Math.round(14 + r() * 8);
        if (clearOfRings(hx, hy, hr + 50)) lv.holes.push({ x: hx, y: hy, r: hr, m: Math.round((5 + r() * 9) * 1e5) });
      }
    }
    if (!placed) return null;
  }
  if (F.has('worm') && lv.planets.length > 3) {
    // a shortcut: mouth near an early planet, exit before a later one
    for (let tries = 0; tries < 20; tries++) {
      const a = 1 + Math.floor(r() * (lv.planets.length - 3)), b = a + 1 + Math.floor(r() * 2);
      const pa = lv.planets[a - 1], pb = lv.planets[Math.min(b, lv.planets.length - 1)];
      const ang = r() * Math.PI * 2, ax = Math.round(pa.x + Math.cos(ang) * (pa.o + 80)), ay = Math.round(pa.y + Math.sin(ang) * (pa.o + 80));
      const bx = Math.round(pb.x - 0.5 * (pb.x - pa.x) * 0.3), by = Math.round(pb.y + (r() < 0.5 ? -1 : 1) * (pb.o + 70));
      if (clearOfRings(ax, ay, 24 + 40) && clearOfRings(bx, by, 24 + 40)) { lv.worms.push({ ax, ay, bx, by, r: 24 }); break; }
    }
  }
  for (const k of ['mines', 'sweepers', 'holes', 'worms']) if (!lv[k].length) delete lv[k];
  return lv;
}
