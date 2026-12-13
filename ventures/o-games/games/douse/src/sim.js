// Douse simulation: a 0.5 m fire grid through building cross-sections, a ballistic water stream,
// glass, smoke per compartment, backdraft, gas canisters, burning oil, and cats that head for windows.
// World units are metres, y up. Fixed step STEP; fire updates every FIRE_EVERY steps.
export const STEP = 1 / 60;
export const CELL = 0.5;
const FIRE_EVERY = 3; // 20 Hz fire model
const BD_SMOKE = 0.7; // smoke level above which venting a hot room flashes over
export const BASKET_OFF = 5.3; // basket x relative to the truck's centre
export const TUNE = { EMIT: 0.55, GROW: 0.18, BURN: 0.04, GAS: 0.35 };
let EMIT = 0.55, GROW = 0.18, BURNR = 0.04, GAS = 0.35;

// cell types
export const T = { OUT: 0, AIR: 1, SLAB: 2, WALL: 3, IWALL: 4, WIN: 5, ROOF: 6, DOOR: 7 };
// materials for structure: wood burns, brick/concrete does not
export const MATS = {
  wood: { fuel: 1.6, ign: 0.55, burnRate: 0.05, label: 'wood' },
  brick: { fuel: 0, ign: 9, burnRate: 0, label: 'brick' },
  concrete: { fuel: 0, ign: 9, burnRate: 0, label: 'concrete' },
};
// what fills a room cell: contents fuel and value weight
const ROOMFUEL = 0.3, ROOMIGN = 0.72;

export function gearFrom(up) {
  const p = up.pressure | 0, t = up.tank | 0, m = up.pump | 0, l = up.ladder | 0;
  return {
    speed: 15 + p * 1.6, power: 1 + p * 0.15,
    tank: 100 + t * 28, pump: 6 + m * 1.6, flow: 10,
    ladderV: 4.2 + l * 0.9, reach: 0, // reach added from level height
  };
}

// Fire randomness is seeded. Without opts.seed, each new sim in a process takes the next seed of a fixed sequence, so a
// probe that runs N games sees N different fires (as players do: the game passes a random seed per attempt) and the
// whole probe still reproduces exactly from run to run.
let simCount = 0;
export function createSim(lv, gear, opts = {}) {
  // one seeded generator per sim: the game passes a fresh seed per attempt; tools get the same fixed seed so
  // bot runs (and the Auditor's probes) are reproducible
  let rs = ((opts.seed ?? (20261212 + 7919 * simCount++)) >>> 0) % 2147483646 + 1;
  const R = () => (rs = (rs * 16807) % 2147483647) / 2147483647;
  const FK = lv.fireK || 1; EMIT = TUNE.EMIT * FK; GROW = TUNE.GROW * Math.sqrt(FK); BURNR = TUNE.BURN; GAS = TUNE.GAS * FK;
  const S = { t: 0, steps: 0, events: [], lv, gear };
  const ev = e => S.events.push(e);
  // ---- grid
  const x0 = Math.floor((lv.minX) / CELL) * CELL, x1 = lv.maxX, top = lv.topY + 4;
  const NX = Math.ceil((x1 - x0) / CELL), NY = Math.ceil(top / CELL);
  const N = NX * NY;
  const type = new Uint8Array(N), mat = new Uint8Array(N), bld = new Int16Array(N).fill(-1);
  const fuel = new Float32Array(N), maxFuel = new Float32Array(N), heat = new Float32Array(N), burn = new Float32Array(N), wet = new Float32Array(N);
  const ign = new Float32Array(N).fill(9), val = new Float32Array(N), comp = new Int16Array(N).fill(-1), glass = new Float32Array(N), oil = new Uint8Array(N);
  const MATID = { wood: 1, brick: 2, concrete: 3 };
  const idx = (c, r) => r * NX + c;
  const cx = x => Math.floor((x - x0) / CELL), cy = y => Math.floor(y / CELL);
  const inb = (c, r) => c >= 0 && r >= 0 && c < NX && r < NY;
  Object.assign(S, { NX, NY, x0, type, mat, fuel, maxFuel, heat, burn, wet, comp, glass, oil, bld, idx, cx, cy, inb, CELL });
  S.items = []; S.cats = []; S.windows = [];
  const setCell = (c, r, t, m, f, ig, v) => {
    if (!inb(c, r)) return; const k = idx(c, r);
    type[k] = t; mat[k] = m; fuel[k] = maxFuel[k] = f; ign[k] = ig; val[k] = v;
  };
  // ---- build each building from its spec (see levels.js prep): rows of floors, each 3 m (6 cells)
  lv.buildings.forEach((b, bi) => {
    const c0 = cx(b.x), wC = Math.round(b.w / CELL), M = MATS[b.mat], mid = MATID[b.mat];
    const floorsH = b.floors.length * 6;
    for (let f = 0; f < b.floors.length; f++) {
      const F = b.floors[f], r0 = f * 6;
      // slab row (bottom of the floor). Ground floor sits on the ground slab.
      for (let c = c0; c < c0 + wC; c++) setCell(c, r0, T.SLAB, mid, M.fuel * 0.7, M.ign + 0.1, 1);
      // interior rows
      for (let r = r0 + 1; r < r0 + 6; r++) for (let c = c0; c < c0 + wC; c++) setCell(c, r, T.AIR, 0, ROOMFUEL, ROOMIGN, 1);
      // outer walls
      for (let r = r0 + 1; r < r0 + 6; r++) { setCell(c0, r, T.WALL, mid, M.fuel, M.ign, 1); setCell(c0 + wC - 1, r, T.WALL, mid, M.fuel, M.ign, 1); }
      // windows: rows r0+2..r0+4 in the outer walls
      for (const side of F.win) {
        const c = side === 'L' ? c0 : c0 + wC - 1;
        for (let r = r0 + 2; r <= r0 + 4; r++) { const k = idx(c, r); type[k] = F.open ? T.AIR : T.WIN; glass[k] = F.open ? 0 : 1; fuel[k] = maxFuel[k] = 0; ign[k] = 9; }
        S.windows.push({ b: bi, f, side, c, r0: r0 + 2, r1: r0 + 4, x: x0 + (c + 0.5) * CELL, y: (r0 + 3.5) * CELL, open: !!F.open });
      }
      // interior walls with doorways (door = lower 4 rows open, one cell wide)
      let acc = 0;
      F.rooms.forEach((rw, ri) => {
        acc += rw;
        if (ri === F.rooms.length - 1) return;
        const c = c0 + Math.round(acc / CELL) - 1;
        for (let r = r0 + 1; r < r0 + 6; r++) {
          const door = F.doors !== false && r <= r0 + 4;
          if (door) setCell(c, r, T.DOOR, 1, 0.3, 0.55, 0.5);
          else setCell(c, r, T.IWALL, 1, 0.9, 0.6, 1);
        }
      });
      // furniture, hazards, cats
      for (const it of F.items || []) {
        const ic = c0 + Math.round(it.at / CELL), iw = Math.max(1, Math.round((it.w || 1) / CELL)), ih = Math.max(1, Math.round((it.h || 1) / CELL));
        const item = Object.assign({ b: bi, f, c: ic, r: r0 + 1, cw: iw, ch: ih, x: x0 + ic * CELL, y: (r0 + 1) * CELL, hot: 0, gone: false }, it);
        S.items.push(item);
        for (let c = ic; c < ic + iw; c++) for (let r = r0 + 1; r < r0 + 1 + ih; r++) {
          if (!inb(c, r) || type[idx(c, r)] !== T.AIR) continue;
          const k = idx(c, r);
          if (it.k === 'oil') { fuel[k] = maxFuel[k] = 3; ign[k] = 0.45; val[k] = 1; oil[k] = 1; }
          else if (it.k === 'gas') { fuel[k] = maxFuel[k] = 0.6; ign[k] = 0.6; val[k] = 1; }
          else { fuel[k] = maxFuel[k] = it.fuel || 1.4; ign[k] = it.ign || 0.45; val[k] = it.val || 3; }
        }
      }
      for (const cat of F.cats || []) {
        const c = c0 + Math.round(cat / CELL);
        S.cats.push({ b: bi, f, c, r: r0 + 1, x: x0 + (c + 0.5) * CELL, y: (r0 + 1) * CELL, hp: 1, st: 'hide', coat: S.cats.length % 3, face: 1, t: 0, tx: null });
      }
    }
    // roof
    const rTop = floorsH;
    if (b.roof === 'gable') {
      const hC = Math.round(wC / 2.6);
      // a shell of roof boards over an open attic; the attic floor is the top slab
      for (let c = c0; c < c0 + wC; c++) setCell(c, rTop, T.SLAB, mid, M.fuel * 0.7, M.ign + 0.1, 0.8);
      for (let r = rTop + 1; r < rTop + hC; r++) {
        const inset = Math.round((r - rTop) * (wC / 2) / hC), a = c0 + inset, z = c0 + wC - inset - 1, next = Math.round((r + 1 - rTop) * (wC / 2) / hC);
        for (let c = a; c <= z; c++) {
          const shell = r === rTop + hC - 1 || c < c0 + next + 1 || c > c0 + wC - next - 2;
          if (shell) setCell(c, r, T.ROOF, MATID.wood, 1.0, 0.55, 0.8); else setCell(c, r, T.AIR, 0, 0.15, ROOMIGN, 0.3);
        }
      }
    } else for (let c = c0; c < c0 + wC; c++) setCell(c, rTop, T.ROOF, mid, M.fuel * 0.6, M.ign + 0.1, 0.6);
    for (let c = c0; c < c0 + wC; c++) for (let r = 0; r < rTop + 8; r++) if (inb(c, r) && type[idx(c, r)] !== T.OUT) bld[idx(c, r)] = bi;
  });
  // ---- totals
  let totalVal = 0; for (let k = 0; k < N; k++) totalVal += maxFuel[k] * val[k];
  S.totalVal = totalVal || 1;
  S.damage = () => { let lost = 0; for (let k = 0; k < N; k++) if (maxFuel[k]) lost += (maxFuel[k] - fuel[k]) * val[k]; return lost / S.totalVal; };
  S.saved = () => 1 - S.damage();
  // ---- compartments: connected passable interior cells
  const passable = k => type[k] === T.AIR || type[k] === T.DOOR || (type[k] !== T.OUT && type[k] !== T.WIN && fuel[k] <= 0.02 && maxFuel[k] > 0);
  S.passable = passable;
  function computeComps() {
    comp.fill(-1); let n = 0; const q = [];
    for (let k = 0; k < N; k++) {
      if (comp[k] >= 0 || bld[k] < 0 || !passable(k) || type[k] === T.ROOF) continue;
      comp[k] = n; q.length = 0; q.push(k);
      while (q.length) {
        const j = q.pop(), c = j % NX, r = (j / NX) | 0;
        for (const [dc, dr] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
          const c2 = c + dc, r2 = r + dr; if (!inb(c2, r2)) continue; const k2 = idx(c2, r2);
          if (comp[k2] < 0 && bld[k2] >= 0 && passable(k2) && type[k2] !== T.ROOF) { comp[k2] = n; q.push(k2); }
        }
      }
      n++;
    }
    S.nComp = n;
    S.smoke = S.smoke && S.smoke.length === n ? S.smoke : new Float32Array(n);
    S.gas = S.gas && S.gas.length === n ? S.gas : new Float32Array(n);
    S.csize = new Float32Array(n); for (let k = 0; k < N; k++) if (comp[k] >= 0) S.csize[comp[k]]++;
  }
  computeComps(); S.computeComps = computeComps;
  S.smoke = new Float32Array(S.nComp); S.gas = new Float32Array(S.nComp);
  const winComp = w => { const k = idx(w.side === 'L' ? w.c + 1 : w.c - 1, w.r0); return comp[k]; };
  // ---- starting fires
  for (const st of lv.fires) {
    const b = lv.buildings[st.b], c0 = cx(b.x) + Math.round(st.at / CELL), r0 = st.f * 6 + 1;
    for (let c = c0 - 1; c <= c0 + 1; c++) for (let r = r0; r <= r0 + 2; r++) if (inb(c, r) && fuel[idx(c, r)] > 0) { const k = idx(c, r); burn[k] = 0.5; heat[k] = 1; }
  }
  // ---- truck, ladder and stream
  const front = lv.buildings[0];
  S.truck = { x: lv.truckX, spot: 0, to: null, v: 0, dir: 1 };
  S.basket = { x: lv.truckX + BASKET_OFF, y: 1.5, vy: 0, minY: 0.5, maxY: Math.max(8, lv.topY + 1.5) };
  S.ctl = { ax: front.x + 2, ay: 4, spray: false, ky: 0, nozzle: 'jet' };
  S.tank = gear.tank; S.drops = []; S.stats = { saved: 0, lost: 0, cash: 0, used: 0, steam: 0, glass: 0 };
  S.nozzle = () => ({ x: S.basket.x + 0.55 * S.truck.dir, y: S.basket.y + 1.15 });
  S.callTo = cat => { const w = S.windows.find(w => w.b === cat.b && w.f === cat.f && w.side === 'L'); if (w) { const sp = lv.spots.findIndex(p => p.dir === 1 && Math.abs(p.x + BASKET_OFF - w.x) < 3); if (sp >= 0 && sp !== S.truck.spot) S.ctl.drive = sp; } if (w) S.ctl.goto = Math.max(S.basket.minY, Math.min(S.basket.maxY, w.y - 0.8)); };
  S.UP = 1.6; S.DOWN = 2.4;
  const CATK = lv.catK || 1; // per call-out cat toughness (calibrated so every cat can be saved)
  S.basketFor = (ay, by) => { const ny = by + 1.15; let t = by; if (ay > ny + S.UP) t = ay - S.UP - 1.15; else if (ay < ny - S.DOWN) t = ay + S.DOWN - 1.15; return Math.max(S.basket.minY, Math.min(S.basket.maxY, t)); };
  let calm = 0, fireTick = 0, compTick = 0;
  S.burning = 0; S.heatSum = 0; S.done = false; S.lost = false; S.graceUntil = 10; S.watch = []; S.riskyBreakAt = -9;

  function solidForWater(k) {
    const t = type[k];
    if (t === T.SLAB || t === T.WALL || t === T.IWALL || t === T.ROOF) return fuel[k] > 0.02 || maxFuel[k] === 0;
    if (t === T.WIN) return glass[k] > 0;
    return false;
  }
  S.solidForWater = solidForWater;
  function breakWindow(c, r, by) {
    const w = S.windows.find(w => w.c === c && r >= w.r0 && r <= w.r1);
    if (!w || w.open) return;
    w.open = true; w.brokeBy = by;
    for (let rr = w.r0; rr <= w.r1; rr++) { const k = idx(w.c, rr); glass[k] = 0; type[k] = T.AIR; }
    S.stats.glass++;
    ev({ type: 'glass', x: w.x, y: w.y, side: w.side, by });
    // backdraft: a smoke-logged compartment that still holds heat flashes when it gets air
    const cp = winComp(w);
    // a gas blast is its own flash: it vents the room instead of setting off a second one
    if (by === 'blast' && cp >= 0) S.smoke[cp] = Math.min(S.smoke[cp], BD_SMOKE - 0.05);
    if (cp >= 0 && S.smoke[cp] > BD_SMOKE) {
      let hot = 0; for (let k = 0; k < N; k++) if (comp[k] === cp && (burn[k] > 0 || heat[k] > 0.35)) hot++;
      if (hot > 0) {
        // a flash from glass the player broke fills the room; glass that gave from heat flashes near the window only
        const R2 = by === 'heat' ? 3 * 3 : 1e9;
        for (let k = 0; k < N; k++) if (comp[k] === cp && fuel[k] > 0.05 && wet[k] < 0.3) { const dx = x0 + ((k % NX) + 0.5) * CELL - w.x, dy = ((k / NX | 0) + 0.5) * CELL - w.y; if (dx * dx + dy * dy > R2) continue; heat[k] = Math.max(heat[k], by === 'heat' ? 0.95 : 1.1); burn[k] = Math.max(burn[k], by === 'heat' ? 0.45 : 0.6); }
        S.smoke[cp] *= 0.3;
        ev({ type: 'backdraft', x: w.x, y: w.y, dir: w.side === 'L' ? -1 : 1 });
      }
    }
    computeComps();
  }
  S.breakWindow = breakWindow;
  // a window is 'risky' (backdraft if opened) while the room behind it is smoke-logged; the renderer shows it
  S.winRisk = w => { if (w.open) return 0; const cp = winComp(w); return cp >= 0 ? Math.max(0, Math.min(1, (S.smoke[cp] - (BD_SMOKE - 0.15)) / 0.3)) : 0; };
  function douse(k, amt, foam) {
    const pw = gear.power * amt;
    if (oil[k] && burn[k] > 0 && !foam) {
      // water on burning oil: little effect, and it spatters
      burn[k] = Math.max(0, burn[k] - pw * 0.01); heat[k] = Math.max(0, heat[k] - 0.01);
      if (R() < 0.08) ev({ type: 'spatter', x: x0 + ((k % NX) + 0.5) * CELL, y: ((k / NX | 0) + 0.5) * CELL });
      return;
    }
    const before = burn[k];
    burn[k] = Math.max(0, burn[k] - pw * (foam ? 0.16 : 0.1));
    heat[k] = Math.max(0, heat[k] - pw * (foam ? 0.2 : 0.14));
    wet[k] = Math.min(foam ? 3 : 1.2, wet[k] + amt * (foam ? 0.6 : 0.25));
    if (before > 0) {
      // steam from a doused flame cools and damps the cells around it, so the stream works on a patch, not a pixel
      const c = k % NX, r = (k / NX) | 0;
      for (let dc = -2; dc <= 2; dc++) for (let dr = -1; dr <= 2; dr++) { const c2 = c + dc, r2 = r + dr; if (!inb(c2, r2)) continue; const j = idx(c2, r2); if (!maxFuel[j]) continue; heat[j] = Math.max(0, heat[j] - pw * 0.03); if (burn[j] > 0 && !oil[j]) burn[j] = Math.max(0, burn[j] - pw * 0.012); wet[j] = Math.min(1.2, wet[j] + amt * 0.03); }
    }
    if (before > 0) { S.stats.steam += before - burn[k]; if (R() < 0.35) ev({ type: 'steam', x: x0 + ((k % NX) + 0.5) * CELL, y: ((k / NX | 0) + 0.5) * CELL, out: burn[k] <= 0 }); }
  }
  // spatter of burning oil: ignite a cell near (x,y)
  S.igniteAt = (x, y, h = 1) => { const c = cx(x), r = cy(y); if (!inb(c, r)) return; const k = idx(c, r); if (fuel[k] > 0.05 && wet[k] < 0.5) { heat[k] = Math.max(heat[k], h); burn[k] = Math.max(burn[k], 0.3); } };

  // ---- aim preview: the path a jet drop takes from the nozzle toward (ax, ay), up to the first solid or burning cell
  S.preview = (ax, ay, mode = 'jet', ny, nx) => {
    const N0 = S.nozzle(); if (ny != null) N0.y = ny; if (nx != null) N0.x = nx;
    const a = Math.atan2(ay - N0.y, ax - N0.x), sp = gear.speed * (mode === 'fog' ? 0.55 : mode === 'foam' ? 0.72 : 1);
    let x = N0.x + Math.cos(a) * 0.5, y = N0.y + Math.sin(a) * 0.5, vx = Math.cos(a) * sp, vy = Math.sin(a) * sp;
    const pts = [[x, y]], h = 1 / 60, wind = lv.wind || 0;
    for (let i = 0; i < 240; i++) {
      vy -= 9.8 * h * (mode === 'fog' ? 0.5 : 1); vx += wind * h; x += vx * h; y += vy * h;
      if (i % 3 === 0) pts.push([x, y]);
      if (y < 0.05) return { pts, hit: null, x, y };
      const c = cx(x), r = cy(y); if (!inb(c, r)) continue; const k = idx(c, r);
      if (type[k] === T.OUT) continue;
      if (solidForWater(k) || burn[k] > 0) { pts.push([x, y]); return { pts, hit: k, x, y, fire: burn[k] > 0, glass: type[k] === T.WIN }; }
      if (mode === 'fog' && i > 33) return { pts, hit: null, x, y };
    }
    return { pts, hit: null, x, y };
  };

  // ---- one fixed step
  S.step = () => {
    const dt = STEP; S.t += dt; S.steps++;
    const C = S.ctl, B = S.basket;
    // ladder follows aim height (or keys)
    // driving between parking spots: the ladder can't spray while the truck moves
    const TK = S.truck;
    if (C.drive != null && C.drive !== TK.spot && C.drive >= 0 && C.drive < lv.spots.length) { TK.to = C.drive; ev({ type: 'drive', to: C.drive }); }
    C.drive = null;
    if (TK.to != null) {
      const gx = lv.spots[TK.to].x, d = gx - TK.x;
      TK.v += Math.max(-12 * dt, Math.min(12 * dt, Math.sign(d) * Math.min(9, Math.sqrt(Math.abs(d) * 2 * 5)) - TK.v));
      TK.x += TK.v * dt;
      if (Math.abs(d) < 0.05 && Math.abs(TK.v) < 0.4) { TK.x = gx; TK.v = 0; TK.spot = TK.to; TK.dir = lv.spots[TK.spot].dir; TK.to = null; ev({ type: 'parked' }); }
    }
    // the ladder swings round to face the right way once parked
    B.x = TK.x + BASKET_OFF * TK.dir;
    S.driving = TK.to != null;
    // ladder: keys drive it directly; otherwise it only follows when the aim leaves a band around the nozzle,
    // so small aim changes arc the stream and big ones bring the basket along
    let ty = B.y;
    if (C.ky) { ty = B.y + C.ky * 3; C.goto = null; }
    else if (C.goto != null) { ty = C.goto; if (Math.abs(B.y - ty) < 0.15) C.goto = null; }
    else ty = S.basketFor(C.ay, B.y);
    ty = Math.max(B.minY, Math.min(B.maxY, ty));
    const want = Math.max(-gear.ladderV, Math.min(gear.ladderV, (ty - B.y) * 3.2));
    B.vy += Math.max(-14 * dt, Math.min(14 * dt, want - B.vy));
    B.y += B.vy * dt;
    // spray
    const N0 = S.nozzle();
    S.spraying = false;
    if (C.spray && S.tank > 0.5 && !S.done && !S.driving) {
      S.spraying = true;
      const mode = C.nozzle, fog = mode === 'fog', foam = mode === 'foam';
      const use = gear.flow * dt * (foam ? 1.3 : 1);
      S.tank = Math.max(0, S.tank - use); S.stats.used += use;
      const a = Math.atan2(C.ay - N0.y, C.ax - N0.x);
      const n = fog ? 3 : 2;
      for (let i = 0; i < n; i++) {
        const spread = fog ? 0.38 : foam ? 0.06 : 0.025;
        const aa = a + (R() - 0.5) * 2 * spread;
        const sp = gear.speed * (fog ? 0.55 : foam ? 0.72 : 1) * (0.96 + R() * 0.06);
        S.drops.push({ x: N0.x + Math.cos(a) * 0.5, y: N0.y + Math.sin(a) * 0.5, vx: Math.cos(aa) * sp, vy: Math.sin(aa) * sp, a: fog ? 0.7 : 1, life: fog ? 0.55 : 3, foam, fog, px: N0.x, py: N0.y });
      }
    } else S.tank = Math.min(gear.tank, S.tank + gear.pump * dt);
    // drops
    const wind = lv.wind || 0;
    for (const d of S.drops) {
      d.px = d.x; d.py = d.y;
      d.vy -= 9.8 * dt * (d.fog ? 0.5 : 1); d.vx += wind * dt; d.vx *= d.fog ? 0.985 : 0.999;
      d.x += d.vx * dt; d.y += d.vy * dt; d.life -= dt;
      if (d.y < 0.05) { d.life = 0; if (R() < 0.2) ev({ type: 'splash', x: d.x, y: 0.05, small: true }); continue; }
      const c = cx(d.x), r = cy(d.y);
      if (!inb(c, r)) continue;
      const k = idx(c, r);
      if (type[k] === T.OUT) continue;
      if (solidForWater(k)) {
        if (type[k] === T.WIN) {
          // water on the glass of a smoke-logged room cools the gas behind it first: keep spraying and it breaks safely
          const w = S.windows.find(w => w.c === c && r >= w.r0 && r <= w.r1), cp = w ? winComp(w) : -1;
          const risky = cp >= 0 && S.smoke[cp] > BD_SMOKE - 0.1;
          if (risky) S.smoke[cp] = Math.max(0, S.smoke[cp] - d.a * 0.02 * gear.power * (d.fog ? 2 : 1));
          glass[k] -= d.a * gear.power * (risky ? 0.015 : 0.07);
          if (glass[k] <= 0) breakWindow(c, r, 'water');
          else if (R() < 0.15) ev({ type: 'splash', x: d.x, y: d.y, small: true });
        } else {
          douse(k, d.a * 0.6, d.foam);
          // the surface just inside also gets wet
          const kk = d.vy < 0 && inb(c, r + 1) ? idx(c, r + 1) : k; douse(kk, d.a * 0.4, d.foam);
          if (R() < 0.25) ev({ type: 'splash', x: d.px, y: d.py, small: d.fog });
        }
        d.life = 0; continue;
      }
      // inside a room: hit anything burning or hot nearby
      if (fuel[k] > 0 || burn[k] > 0) {
        if (burn[k] > 0 || heat[k] > 0.3) {
          douse(k, d.a * (d.fog ? 0.5 : 0.8), d.foam);
          for (const j of [k + 1, k - 1, k + NX, k - NX]) if (j >= 0 && j < N && maxFuel[j]) douse(j, d.a * (d.fog ? 0.35 : 0.15), d.foam);
          d.a -= d.fog ? 0.25 : 0.35;
          if (d.a <= 0) { d.life = 0; continue; }
        } else if (R() < 0.02) { wet[k] = Math.min(1, wet[k] + 0.2); }
      }
    }
    if (S.drops.length > 700) S.drops.splice(0, S.drops.length - 700);
    S.drops = S.drops.filter(d => d.life > 0);
    // fire at 20 Hz
    if (++fireTick >= FIRE_EVERY) { fireTick = 0; fireStep(dt * FIRE_EVERY); }
    if (++compTick >= 60) { compTick = 0; computeComps(); }
    catsStep(dt);
    // end conditions
    if (!S.done) {
      const dmg = S.damage();
      if (dmg > lv.limit / 100) { S.done = true; S.lost = true; ev({ type: 'lost' }); }
      else if (S.burning === 0 && S.maxHeat < 0.45) { S.fireOut = true; calm += dt;
        // fire out but a cat still waits at a window: after a moment the crew fetches it without being asked
        if (calm > 2.5 && C.goto == null && !S.driving) { const w = S.cats.find(c => c.st === 'wait'); if (w) S.callTo(w); }
        if (calm > 0.8 && S.cats.every(c => c.st === 'saved' || c.st === 'lost')) { S.done = true; ev({ type: 'out' }); } }
      else calm = 0;
    }
  };

  function fireStep(dt) {
    S.fireN = (S.fireN || 0) + 1;
    const H = heat, wind = lv.wind || 0;
    let burning = 0, hsum = 0, maxHeat = 0;
    // heat exchange from burning cells
    const add = new Float32Array(N);
    for (let k = 0; k < N; k++) {
      if (burn[k] <= 0) continue;
      const c = k % NX, r = (k / NX) | 0, b = burn[k];
      burning++;
      const emit = b * dt * EMIT * (oil[k] ? 1.5 : 1);
      const give = (dc, dr, w) => {
        const c2 = c + dc, r2 = r + dr; if (!inb(c2, r2)) return; const j = idx(c2, r2);
        if (type[j] === T.OUT) return;
        // non-burning solids (brick, concrete, glass) pass very little heat
        const insul = maxFuel[j] === 0 && type[j] !== T.AIR ? 0.06 : 1;
        add[j] += emit * w * insul;
      };
      give(0, 1, 1.0); give(1, 1, 0.45); give(-1, 1, 0.45); give(1, 0, 0.5); give(-1, 0, 0.5); give(0, -1, 0.16);
      if (wind) give(Math.sign(wind), 0, Math.min(0.5, Math.abs(wind) * 0.12));
      // consume fuel
      const comp0 = comp[k] >= 0 ? comp[k] : -1;
      const o2 = comp0 >= 0 && S.ventLimited && S.ventLimited[comp0] ? 0.45 : 1;
      fuel[k] = Math.max(0, fuel[k] - b * dt * BURNR * (oil[k] ? 0.45 : 1));
      const targetB = Math.min(1, 0.35 + fuel[k] * 0.6) * o2;
      burn[k] = Math.min(targetB, b + dt * GROW);
      H[k] = Math.min(1.4, H[k] + b * dt * 0.8);
      if (fuel[k] <= 0.02) { burn[k] = 0; fuel[k] = 0; if (type[k] === T.SLAB || type[k] === T.ROOF || type[k] === T.IWALL || type[k] === T.WALL) ev({ type: 'burnthrough', x: x0 + (c + 0.5) * CELL, y: (r + 0.5) * CELL }); }
    }
    for (let k = 0; k < N; k++) {
      if (add[k]) H[k] = Math.min(1.5, H[k] + add[k]);
      // cooling: ambient and wet
      H[k] = Math.max(0, H[k] - dt * (0.07 + wet[k] * 0.5));
      if (wet[k] > 0) wet[k] = Math.max(0, wet[k] - dt * (0.02 + H[k] * 0.05));
      if (burn[k] <= 0 && fuel[k] > 0.05 && H[k] > ign[k] && wet[k] < 0.08) { burn[k] = 0.15; }
      if (burn[k] > 0 && wet[k] > 0.4) burn[k] = Math.max(0, burn[k] - dt * wet[k] * 0.6);
      // a lone flame on thin fuel (room linings) gutters out unless it has neighbours feeding it
      if (burn[k] > 0 && !oil[k]) { const c = k % NX; const nb = (c > 0 && burn[k - 1] > 0) + (c < NX - 1 && burn[k + 1] > 0) + (k >= NX && burn[k - NX] > 0) + (k + NX < N && burn[k + NX] > 0); if (nb === 0) { burn[k] = Math.max(0, burn[k] - dt * (fuel[k] < 0.5 ? 0.45 : 0.36)); if (!burn[k]) H[k] = Math.min(H[k], ign[k] * 0.8); } else if (type[k] !== T.AIR && type[k] !== T.DOOR) {
          // structure only keeps burning while open flames in a room lick it
          let fed = false; for (const j of [k - 1, k + 1, k - NX, k + NX]) if (j >= 0 && j < N && burn[j] > 0.2 && (type[j] === T.AIR || type[j] === T.DOOR)) { fed = true; break; }
          if (!fed) { burn[k] = Math.max(0, burn[k] - dt * 0.4); if (!burn[k]) H[k] = Math.min(H[k], ign[k] * 0.8); }
        } }
      if (maxFuel[k] && type[k] !== T.WIN) { hsum += H[k]; if (H[k] > maxHeat && fuel[k] > 0.05) maxHeat = H[k]; }
    }
    S.burning = burning; S.heatSum = hsum; S.maxHeat = maxHeat;
    // embers: big flames on a roof or facade throw sparks that can light a neighbour downwind
    if (lv.buildings.length > 1) for (let k = 0; k < N; k++) {
      if (burn[k] < 0.6 || (type[k] !== T.ROOF && type[k] !== T.WALL && !(type[k] === T.AIR && bld[k] >= 0 && S.windows.some(w => w.open && w.c === k % NX && (k / NX | 0) >= w.r0 && (k / NX | 0) <= w.r1)))) continue;
      if (R() > dt * 0.05 * (1 + Math.abs(wind) * 0.4)) continue;
      const dir = wind ? (R() < 0.8 ? Math.sign(wind) : -Math.sign(wind)) : (R() < 0.5 ? 1 : -1);
      const dist = 4 + R() * (10 + Math.abs(wind) * 2), c2 = (k % NX) + Math.round(dir * dist / CELL), r2 = ((k / NX) | 0) + Math.round((R() * 3 - 2) / CELL);
      if (!inb(c2, r2)) continue; const j = idx(c2, r2);
      if (bld[j] < 0 || bld[j] === bld[k]) continue;
      const fx = x0 + ((k % NX) + 0.5) * CELL, fy = (((k / NX) | 0) + 0.5) * CELL, tx = x0 + (c2 + 0.5) * CELL, ty = (r2 + 0.5) * CELL;
      ev({ type: 'ember', x: fx, y: fy, tx, ty });
      if (wet[j] < 0.25 && (type[j] === T.ROOF || type[j] === T.WALL)) for (let dc = -1; dc <= 1; dc++) for (let dr = -1; dr <= 0; dr++) { const c3 = c2 + dc, r3 = r2 + dr; if (!inb(c3, r3)) continue; const q = idx(c3, r3); if (fuel[q] > 0.05 && wet[q] < 0.25 && bld[q] === bld[j]) { H[q] = Math.max(H[q], 1); burn[q] = Math.max(burn[q], 0.3); } }
    }
    // smoke per compartment, vented by open windows and holes to the outside
    const nC = S.nComp, prod = new Float32Array(nC), vents = new Float32Array(nC);
    for (let k = 0; k < N; k++) if (burn[k] > 0 && comp[k] >= 0) prod[comp[k]] += burn[k];
    for (const w of S.windows) if (w.open) { const cp = winComp(w); if (cp >= 0) vents[cp] += 1; }
    S.ventLimited = S.ventLimited && S.ventLimited.length === nC ? S.ventLimited : new Uint8Array(nC);
    for (let i = 0; i < nC; i++) {
      S.smoke[i] = Math.max(0, Math.min(1, S.smoke[i] + prod[i] * dt * 0.012 - (0.04 + vents[i] * 0.22) * S.smoke[i] * dt));
      S.ventLimited[i] = vents[i] === 0 ? 1 : 0;
      // hot gas layer: a growing fire heats the whole floor until the furniture flashes over
      S.gas[i] = Math.max(0, Math.min(1.5, S.gas[i] + prod[i] / Math.max(20, S.csize[i]) * dt * GAS - S.gas[i] * dt * (0.03 + vents[i] * 0.05)));
    }
    for (let k = 0; k < N; k++) { const cp = comp[k]; if (cp < 0 || S.gas[cp] < 0.05 || wet[k] > 0.3) continue; H[k] = Math.min(1.4, H[k] + dt * S.gas[cp] * 0.32); }
    // flames lapping out of an open window heat the window above, then reach into the floor above it
    for (const w of S.windows) {
      if (!w.open) continue;
      const ci = w.side === 'L' ? w.c + 1 : w.c - 1; let b = 0;
      for (let r = w.r0; r <= w.r1 + 1; r++) b += burn[idx(ci, r)];
      w.lap = b / 4;
      if (w.lap < 0.35) continue;
      const up = S.windows.find(u => u.b === w.b && u.side === w.side && u.f === w.f + 1);
      if (!up) continue;
      if (!up.open) { const rk = S.winRisk(up); if (rk > 0 && (S.watch[up.b] == null || S.t < Math.max(S.watch[up.b] + 8, S.graceUntil + 0.4) || S.t - S.riskyBreakAt < 2)) continue; for (let r = up.r0; r <= up.r1; r++) glass[idx(up.c, r)] -= dt * w.lap * 0.12; if (glass[idx(up.c, up.r0)] <= 0) { if (rk > 0) S.riskyBreakAt = S.t; breakWindow(up.c, up.r0, 'heat'); } }
      else { const uci = up.side === 'L' ? up.c + 1 : up.c - 1; for (let r = up.r0; r <= up.r1; r++) { const j = idx(uci, r); if (wet[j] < 0.3) H[j] = Math.min(1.5, H[j] + dt * w.lap * 0.5); } }
    }
    // which building the crew is looking at (parked in front of it)
    if (S.truck.to == null) { const b = Math.min(S.truck.spot, lv.buildings.length - 1); if (S.watch[b] == null) S.watch[b] = S.t; }
    // closed windows crack and fail when the room behind them is very hot
    for (const w of S.windows) {
      w.failing = false;
      if (w.open) continue;
      const ci = w.side === 'L' ? w.c + 1 : w.c - 1; let h = 0;
      for (let r = w.r0; r <= w.r1; r++) h += H[idx(ci, r)];
      h /= (w.r1 - w.r0 + 1);
      w.hot = h;
      // a smoke-logged room is oxygen-starved, so its glass holds longer; a jet on the glass cools it further
      // glowing glass holds until its building has been in front of the crew for 8 s, and only one glowing window
      // per 2 s may give from heat, so a flash is never a surprise pile-up
      if (h > 0.85) { const rk = S.winRisk(w); if (rk > 0 && (S.watch[w.b] == null || S.t < Math.max(S.watch[w.b] + 8, S.graceUntil + 0.4) || S.t - S.riskyBreakAt < 2)) continue;
        w.failing = rk > 0 && glass[idx(w.c, w.r0)] < 0.4;
        const slow = (S.winRisk(w) > 0 ? 0.5 : 1) * (wet[idx(w.c, w.r0)] > 0.2 ? 0.25 : 1); for (let r = w.r0; r <= w.r1; r++) glass[idx(w.c, r)] -= dt * (h - 0.6) * 0.35 * slow; if (glass[idx(w.c, w.r0)] <= 0) { if (rk > 0) S.riskyBreakAt = S.t; breakWindow(w.c, w.r0, 'heat'); } }
    }
    // hazards: gas canisters cook off
    for (const it of S.items) {
      if (it.gone || it.k !== 'gas') continue;
      const k = idx(it.c, it.r);
      if (H[k] > 0.75 && wet[k] < 0.2) it.hot += dt; else it.hot = Math.max(0, it.hot - dt * 0.5);
      if (it.hot > 1.6) {
        it.gone = true; fuel[k] = 0;
        const R = 5;
        for (let dc = -R; dc <= R; dc++) for (let dr = -R; dr <= R; dr++) {
          const c2 = it.c + dc, r2 = it.r + dr; if (!inb(c2, r2) || dc * dc + dr * dr > R * R) continue;
          const j = idx(c2, r2); if (fuel[j] > 0.05) { H[j] = Math.max(H[j], 1.2); if (wet[j] < 0.5) burn[j] = Math.max(burn[j], 0.7); }
        }
        for (const w of S.windows) if (!w.open && Math.hypot(w.x - (x0 + it.c * CELL), w.y - it.r * CELL) < 6) breakWindow(w.c, w.r0, 'blast');
        ev({ type: 'explode', x: x0 + (it.c + 1) * CELL, y: (it.r + 1) * CELL });
      }
    }
    for (const it of S.items) if (!it.gone && it.k !== 'gas') { let f = 0, m = 0; for (let c = it.c; c < it.c + it.cw; c++) for (let r = it.r; r < it.r + it.ch; r++) if (inb(c, r)) { const k = idx(c, r); f += fuel[k]; m += maxFuel[k]; } it.char = m ? 1 - f / m : 0; }
  }

  // ---- cats: hide while it is hot, walk to the facade window when the way is clear, wait for the basket
  function catsStep(dt) {
    for (const cat of S.cats) {
      if (cat.st === 'saved' || cat.st === 'lost') continue;
      cat.t += dt;
      const k = idx(cat.c, cat.r), k2 = idx(cat.c, cat.r + 1);
      const cp = comp[k] >= 0 ? comp[k] : comp[k2];
      const smoke = cp >= 0 ? S.smoke[cp] : 0;
      const h = Math.max(heat[k], heat[k2]) + (burn[k] > 0 || burn[k2] > 0 ? 0.6 : 0);
      // the cat is unharmed until the crew has had a few seconds on scene
      if (S.t > S.graceUntil) cat.hp -= dt * CATK * Math.min(0.045, Math.max(0, h - 0.3) * 0.12 + Math.max(0, smoke - 0.6) * 0.05);
      cat.danger = h > 0.5 || smoke > 0.7;
      // a hiding cat backs away from the flames to the coolest spot it can reach on its floor
      if (cat.st === 'hide') {
        const danger = c => { const j = idx(c, cat.r), j2 = idx(c, cat.r + 1); return heat[j] + heat[j2] + (burn[j] > 0 || burn[j2] > 0 ? 2 : 0); };
        let best = cat.c, bd = danger(cat.c) - 0.15;
        for (const s of [-1, 1]) for (let c = cat.c + s; inb(c, cat.r) && passable(idx(c, cat.r)) && burn[idx(c, cat.r)] <= 0; c += s) { const d = danger(c); if (d < bd) { bd = d; best = c; } }
        if (best !== cat.c && h > 0.3) {
          const s = Math.sign(best - cat.c); cat.face = s; cat.flee = true;
          cat.x += s * dt * 1.4; const nc = cx(cat.x); if (nc !== cat.c && passable(idx(nc, cat.r))) cat.c = nc; else if (nc !== cat.c) cat.x -= s * dt * 1.4;
        } else cat.flee = false;
      }
      cat.heat = h;
      if (cat.hp <= 0) { cat.st = 'lost'; S.stats.lost++; ev({ type: 'catLost', x: cat.x, y: cat.y }); continue; }
      // the window on the facade side of this floor
      const w = S.windows.find(w => w.b === cat.b && w.f === cat.f && w.side === 'L');
      if (!w) continue;
      const wc = w.c + 1;
      if (cat.st === 'hide' || cat.st === 'walk') {
        // is the floor between cat and window passable and not burning?
        let clear = true;
        const s = Math.sign(wc - cat.c);
        for (let c = cat.c; c !== wc; c += s) { const j = idx(c, cat.r), j2 = idx(c, cat.r + 1); if (!passable(j) || burn[j] > 0 || burn[j2] > 0 || heat[j] > 0.5) { clear = false; break; } }
        if (clear && cat.c !== wc) {
          if (cat.st !== 'walk') ev({ type: 'catMove', x: cat.x, y: cat.y });
          cat.st = 'walk'; cat.face = s;
          cat.x += s * dt * 1.6; const nc = cx(cat.x);
          if (nc !== cat.c) cat.c = nc;
          if ((s < 0 && cat.c <= wc) || (s > 0 && cat.c >= wc)) { cat.c = wc; cat.x = x0 + (wc + 0.5) * CELL; cat.st = 'wait'; ev({ type: 'catWindow', x: cat.x, y: cat.y }); }
        } else if (cat.c === wc) { cat.st = 'wait'; }
        else cat.st = 'hide';
      }
      if (cat.st === 'wait') {
        cat.face = -1;
        const B = S.basket;
        if (Math.abs(B.y + 0.8 - w.y) < 1.3 && Math.abs(B.x - w.x) < 3 && !S.driving) {
          if (!w.open) { const cp = winComp(w); if (cp >= 0) S.smoke[cp] = Math.min(S.smoke[cp], BD_SMOKE - 0.05); breakWindow(w.c, w.r0, 'open'); }
          cat.st = 'saved'; S.stats.saved++;
          ev({ type: 'catSaved', x: cat.x, y: cat.y });
        }
      }
    }
  }
  // settle: let the starting fires take hold a little so the opening reads clearly
  // the fire has a head start: it burns until it reaches the call-out's size (or the time cap) before the crew arrives
  const want = lv.preCells || 0;
  for (let i = 0, n = Math.round((lv.pre ?? 1) * 20); want ? (i < 4 || S.burning < want) && i < 400 : i < n; i++) { fireStep(STEP * FIRE_EVERY); if (i % 20 === 19) computeComps(); }
  S.watch = []; S.riskyBreakAt = -9;
  // the crew arrives to intact glass: heat damage from the head start doesn't carry over
  for (const w of S.windows) if (!w.open) for (let r = w.r0; r <= w.r1; r++) glass[idx(w.c, r)] = 1;
  S.events.length = 0;
  S.free = () => { };
  return S;
}
