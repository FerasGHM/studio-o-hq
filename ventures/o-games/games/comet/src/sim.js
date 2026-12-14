// Pure, deterministic simulation. No DOM. Used by the game and by the level solver.
export const DT = 1 / 120;
export const SPEED = 250;      // comet speed, world units per second
export const COMET_R = 7;      // comet hit radius (inside the drawn body)
export const STAR_R = 20;      // pickup radius
export const RANGE = 1.42;       // seconds of flight before the comet fizzles out

const TAU = Math.PI * 2;
const dist = (x, y) => Math.sqrt(x * x + y * y);

// Position of anything that may move on a path {dx,dy,T,ph} (sine) or circle {cx,cy,rad,T,ph}.
export function posAt(o, t) {
  const p = o.path;
  if (!p) return [o.x, o.y];
  const k = TAU * (t / p.T + (p.ph || 0));
  if (p.rad) return [o.x + Math.cos(k) * p.rad, o.y + Math.sin(k) * p.rad];
  const s = Math.sin(k);
  return [o.x + (p.dx || 0) * s, o.y + (p.dy || 0) * s];
}

export function ringActive(pl, t) {
  if (!pl.pulse) return true;
  const { on, off, ph = 0 } = pl.pulse;
  const c = (t + ph * (on + off)) % (on + off);
  return c < on;
}

// Sweeper: a mine circling a planet.
export function sweeperPos(lv, sw, t) {
  const [px, py] = posAt(lv.planets[sw.p], t);
  const a = (sw.ph || 0) * TAU + sw.w * t;
  return [px + Math.cos(a) * sw.rad, py + Math.sin(a) * sw.rad];
}

export function setLimits(lv, st) { const b = bounds(lv); st.lim = { x0: b.x0 - 240, y0: b.y0 - 240, x1: b.x1 + 240, y1: b.y1 + 240 }; }

export function bounds(lv) {
  let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
  const add = (x, y, r) => { x0 = Math.min(x0, x - r); y0 = Math.min(y0, y - r); x1 = Math.max(x1, x + r); y1 = Math.max(y1, y + r); };
  for (const p of lv.planets) {
    const ex = p.path ? (p.path.rad || Math.abs(p.path.dx || 0)) : 0, ey = p.path ? (p.path.rad || Math.abs(p.path.dy || 0)) : 0;
    add(p.x - ex, p.y - ey, p.o); add(p.x + ex, p.y + ey, p.o);
  }
  for (const s of lv.stars || []) add(s[0], s[1], 20);
  for (const w of lv.worms || []) { add(w.ax, w.ay, 30); add(w.bx, w.by, 30); }
  for (const h of lv.holes || []) add(h.x, h.y, h.r);
  return { x0, y0, x1, y1 };
}

export function createState(lv) {
  const p0 = lv.planets[lv.start || 0];
  const b = bounds(lv);
  const goal = lv.planets.findIndex(p => p.goal);
  const st = {
    t: 0,
    mode: 'orbit', k: lv.start || 0, a: lv.startAngle ?? Math.PI, dir: p0.s,
    x: 0, y: 0, vx: 0, vy: 0, ft: 0, last: -1, warpCd: 0,
    stars: (lv.stars || []).map(() => false),
    dead: null, done: false, hops: 0, combo: 0,
    goal, far: 0, startD: 0,
    lim: { x0: b.x0 - 240, y0: b.y0 - 240, x1: b.x1 + 240, y1: b.y1 + 240 },
    ev: [],
  };
  placeOnOrbit(lv, st);
  if (goal >= 0) { const [gx, gy] = posAt(lv.planets[goal], 0); st.startD = Math.hypot(gx - st.x, gy - st.y) || 1; }
  return st;
}

function placeOnOrbit(lv, st) {
  const p = lv.planets[st.k];
  const [px, py] = posAt(p, st.t);
  st.x = px + Math.cos(st.a) * p.o;
  st.y = py + Math.sin(st.a) * p.o;
}

export function canTap(st) { return st.mode === 'orbit' && !st.dead && !st.done; }

export function tap(lv, st) {
  if (!canTap(st)) return false;
  // tangent of the orbit in the direction of travel
  st.vx = -Math.sin(st.a) * SPEED * st.dir;
  st.vy = Math.cos(st.a) * SPEED * st.dir;
  st.mode = 'fly'; st.last = st.k; st.ft = 0;
  st.ev.push({ e: 'launch', x: st.x, y: st.y });
  return true;
}

function kill(st, why) {
  if (st.dead) return;
  st.dead = why; st.combo = 0;
  st.ev.push({ e: 'die', why, x: st.x, y: st.y });
}

export function step(lv, st) {
  if (st.dead || st.done) return;
  const t = (st.t += DT);
  if (st.mode === 'orbit') {
    const p = lv.planets[st.k];
    st.a += st.dir * SPEED / p.o * DT;
    placeOnOrbit(lv, st);
  } else {
    // black holes bend the path
    if (lv.holes) for (const h of lv.holes) {
      const dx = h.x - st.x, dy = h.y - st.y, d2 = dx * dx + dy * dy, d = Math.sqrt(d2);
      if (d < h.r + COMET_R * 0.5) { kill(st, 'hole'); return; }
      const acc = h.m / Math.max(d2, 900);
      st.vx += dx / d * acc * DT; st.vy += dy / d * acc * DT;
    }
    // keep speed constant so timing stays readable
    const sp = dist(st.vx, st.vy);
    st.vx *= SPEED / sp; st.vy *= SPEED / sp;
    const px = st.x, py = st.y;
    st.x += st.vx * DT; st.y += st.vy * DT; st.ft += DT;
    st.warpCd -= DT;
    if (lv.worms) for (const w of lv.worms) {
      if (st.warpCd <= 0 && dist(st.x - w.ax, st.y - w.ay) < w.r) {
        st.x = w.bx + (st.x - w.ax); st.y = w.by + (st.y - w.ay); st.warpCd = 0.35;
        st.ev.push({ e: 'warp', x: st.x, y: st.y, fx: w.ax, fy: w.ay });
        break;
      }
    }
    for (let i = 0; i < lv.planets.length; i++) {
      const p = lv.planets[i];
      let cx = p.x, cy = p.y; if (p.path) [cx, cy] = posAt(p, t);
      const d = dist(st.x - cx, st.y - cy);
      if (d < p.r + COMET_R) { kill(st, 'planet'); return; }
      if (d >= p.o) continue; // a catch needs the comet inside the ring now
      if (i === st.last && st.ft < 0.2) continue;
      let ox = p.x, oy = p.y; if (p.path) [ox, oy] = posAt(p, t - DT);
      const dPrev = dist(px - ox, py - oy);
      if (dPrev >= p.o && ringActive(p, t)) {
        // caught: keep travelling the same way round
        const rx = st.x - cx, ry = st.y - cy;
        st.dir = (rx * st.vy - ry * st.vx) > 0 ? 1 : -1;
        if (p.rev) st.dir = -st.dir;
        st.a = Math.atan2(ry, rx);
        st.mode = 'orbit'; st.k = i; st.hops++; st.combo++;
        placeOnOrbit(lv, st);
        st.ev.push({ e: 'catch', i, x: st.x, y: st.y, combo: st.combo, goal: !!p.goal });
        if (p.goal) { st.done = true; st.ev.push({ e: 'clear' }); }
        break;
      }
    }
    if (st.mode === 'fly') {
      if (st.ft > (lv.range || RANGE) || st.x < st.lim.x0 || st.x > st.lim.x1 || st.y < st.lim.y0 || st.y > st.lim.y1) { kill(st, 'lost'); return; }
    }
  }
  // hazards hit in orbit or in flight
  if (lv.mines) for (const m of lv.mines) {
    let mx = m.x, my = m.y; if (m.path) [mx, my] = posAt(m, t);
    if (dist(st.x - mx, st.y - my) < m.r * 0.8 + COMET_R) { kill(st, 'mine'); return; }
  }
  if (lv.sweepers) for (const s of lv.sweepers) {
    const [mx, my] = sweeperPos(lv, s, t);
    if (dist(st.x - mx, st.y - my) < s.r * 0.8 + COMET_R) { kill(st, 'mine'); return; }
  }
  const stars = lv.stars || [];
  for (let i = 0; i < stars.length; i++) {
    if (!st.stars[i] && dist(st.x - stars[i][0], st.y - stars[i][1]) < STAR_R) {
      st.stars[i] = true;
      st.ev.push({ e: 'star', i, x: stars[i][0], y: stars[i][1], n: st.stars.filter(Boolean).length });
    }
  }
  if (st.goal < 0) return;
  const g = lv.planets[st.goal];
  const [gx, gy] = posAt(g, t);
  st.far = Math.max(st.far, Math.min(1, Math.max(0, 1 - (dist(gx - st.x, gy - st.y) - g.o) / Math.max(1, st.startD - g.o))));
  if (st.done) st.far = 1;
}

// Seconds for one revolution of the current orbit.
export function orbitPeriod(lv, st) { return TAU * lv.planets[st.k].o / SPEED; }
