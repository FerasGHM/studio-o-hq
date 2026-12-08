// Physics simulation (Rapier 2D). No DOM here, so the bots in tools/ can run it headless in Node.
// World units are metres, y up, ground at y = 0. Fixed step of 1/60 s.
import { MAT, TILE_W, TILE_H } from './materials.js';

export const STEP = 1 / 60;
const MAX_CHUNKS = 150;     // live rubble bodies; past this, breaks turn into particles only
const MAX_DECALS = 260;     // settled rubble kept as static pieces
const ROOF_H = 1.7;
const TAU = Math.PI * 2;

export function createSim(R, level, gear) {
  const world = new R.World({ x: 0, y: -14 }); // slightly heavy gravity reads better at game scale
  world.integrationParameters.numSolverIterations = 8;
  try { world.integrationParameters.contact_natural_frequency = 45; } catch (e) { }
  const evq = new R.EventQueue(true);
  const S = {
    R, world, level, gear, t: 0, blocks: [], decals: [], byCollider: new Map(), chunks: 0,
    events: [], hits: 0, lastHitT: -9, settling: false,
    stats: { total: 0, done: 0, protHits: 0, cash: 0, broken: 0, targets: 0, targetsDone: 0 },
    ctl: { tx: null, tl: null, kx: 0, kl: 0 },
  };
  const ev = e => { if (!S.settling) S.events.push(e); };
  let seedN = ((level.seed || level.name.length * 131 + level.buildings.length) * 7919) >>> 0;
  const rnd = () => ((seedN = (seedN * 1103515245 + 12345) >>> 0) / 4294967296);

  // ---- ground
  const gBody = world.createRigidBody(R.RigidBodyDesc.fixed());
  world.createCollider(R.ColliderDesc.cuboid(400, 5).setTranslation(0, -5).setFriction(1), gBody);
  for (const x of [level.minX - 14, level.maxX + 14]) world.createCollider(R.ColliderDesc.cuboid(1, 60).setTranslation(x, 60), gBody);

  // ---- blocks
  function addBlock(o) {
    const m = MAT[o.mat];
    const bd = R.RigidBodyDesc.dynamic().setTranslation(o.x, o.y).setRotation(o.a || 0).setCanSleep(true);
    if (o.vx) bd.setLinvel(o.vx, o.vy);
    if (o.av) bd.setAngvel(o.av);
    const body = world.createRigidBody(bd);
    let cd;
    if (o.kind === 'roof') { const hw = o.w / 2, hh = o.h / 2; cd = R.ColliderDesc.convexHull(new Float32Array([-hw, -hh, hw, -hh, 0, hh])); }
    else cd = R.ColliderDesc.cuboid(o.w / 2 - 0.01, o.h / 2 - 0.01);
    cd.setDensity(o.dens || m.dens).setFriction(m.fric).setRestitution(0.02)
      .setActiveEvents(R.ActiveEvents.CONTACT_FORCE_EVENTS).setContactForceEventThreshold(0.5);
    const collider = world.createCollider(cd, body);
    const hp = (o.hp || m.hp) * (o.hpMul || 1);
    const b = Object.assign({ body, collider, hp, maxHp: hp, down: false, broken: false, seed: (rnd() * 1e6) | 0, born: S.t }, o);
    b.mass = body.mass();
    b.px = o.x; b.py = o.y; b.pa = o.a || 0;
    S.blocks.push(b);
    S.byCollider.set(collider.handle, b);
    return b;
  }
  level.buildings.forEach((bl, bi) => {
    const rows = bl.rows, n = rows.length;
    const hpMul = bl.hpMul || 1;
    rows.forEach((row, ri) => {
      const floor = n - 1 - ri;
      [...row].forEach((ch, ci) => {
        const lc = ch.toLowerCase();
        if (!MAT[lc]) return;
        const above = (rows[ri - 1] || '')[ci];
        const b = addBlock({ kind: 'tile', mat: lc, w: TILE_W, h: TILE_H, x: bl.x + ci * TILE_W + TILE_W / 2, y: floor * TILE_H + TILE_H / 2, b: bi, col: ci, row: floor,
          cols: row.length, protect: !!bl.protect, style: bl.style || 0, skin: bl.skin, hpMul, top: ri === 0 || !MAT[(above || '').toLowerCase()], target: ch !== lc });
        if (b.target) S.stats.targets++;
      });
    });
    if (bl.roof === 'gable') {
      const w = rows[0].length * TILE_W;
      addBlock({ kind: 'roof', mat: bl.roofMat || 'w', w: w + 0.6, h: ROOF_H, x: bl.x + w / 2, y: n * TILE_H + ROOF_H / 2, b: bi, row: n, protect: !!bl.protect, style: bl.style || 0, hpMul });
    } else if (!bl.noProps && !bl.protect) {
      // rooftop props, picked per district, for life and extra debris
      const kinds = level.props || ['ac'];
      const top = n * TILE_H;
      for (let ci = 0; ci < rows[0].length; ci++) {
        if (!MAT[(rows[0][ci] || '').toLowerCase()] || rnd() < 0.5) continue;
        const k = kinds[(rnd() * kinds.length) | 0], P = PROPS[k];
        const x = bl.x + ci * TILE_W + TILE_W / 2 + (rnd() - 0.5) * (TILE_W - P.w) * 0.8;
        addBlock({ kind: 'prop', ptype: k, mat: 'p', w: P.w, h: P.h, x, y: top + P.h / 2, dens: P.dens, hp: P.hp, b: bi, protect: !!bl.protect, style: bl.style || 0 });
      }
    }
  });
  for (const b of S.blocks) {
    b.value = b.kind === 'prop' ? 0 : Math.round(MAT[b.mat].value * b.w * b.h * (b.kind === 'roof' ? 0.5 : 1));
    if (!b.protect) S.stats.total += b.value;
  }

  // ---- crane: kinematic trolley on the jib, ball on a rope joint
  const jibY = level.jibY;
  S.jibY = jibY;
  S.minLen = 2.2; S.maxLen = jibY - 0.8;
  const trolley = world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased().setTranslation(level.startX, jibY));
  S.trolley = { body: trolley, x: level.startX, px: level.startX, v: 0, len: Math.min(S.maxLen, level.startLen || 7), lv: 0 };
  const br = gear.ballR;
  const ballBody = world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(level.startX, jibY - S.trolley.len).setCcdEnabled(true).setLinearDamping(0.05).setAngularDamping(0.4));
  const ballCol = world.createCollider(R.ColliderDesc.ball(br).setDensity(gear.ballDens).setFriction(0.4).setRestitution(0.15)
    .setActiveEvents(R.ActiveEvents.CONTACT_FORCE_EVENTS).setContactForceEventThreshold(0.5), ballBody);
  S.ball = { body: ballBody, collider: ballCol, r: br, mass: ballBody.mass(), px: level.startX, py: jibY - S.trolley.len, pa: 0 };
  let joint = null, jointLen = -1;
  function setRope(len) {
    if (Math.abs(len - jointLen) < 0.04 && joint) return;
    if (joint) world.removeImpulseJoint(joint, true);
    joint = world.createImpulseJoint(R.JointData.rope(len, { x: 0, y: 0 }, { x: 0, y: 0 }), trolley, ballBody, true);
    jointLen = len;
  }
  setRope(S.trolley.len);

  const prevVel = new Map();
  const velOf = body => prevVel.get(body.handle) || { x: 0, y: 0 };
  const protCool = {};

  function damage(b, dmg, px, py, source) {
    if (b.broken || dmg <= 0 || S.settling) return;
    const before = b.hp;
    b.hp -= dmg;
    b.flash = S.t;
    if (dmg > 3) ev({ type: 'hit', mat: b.mat, x: px, y: py, power: Math.min(1, dmg / 80), protect: b.protect, source });
    if (b.protect && before === b.maxHp && dmg > 6) ev({ type: 'protectHit', x: px, y: py });
    if (b.hp <= 0) breakBlock(b, source);
  }

  function markDown(b) {
    if (b.down || S.settling) return;
    b.down = true;
    if (b.kind === 'chunk') return;
    const p = b.body.translation();
    if (b.protect) {
      // one strike per neighbour building per 1.5 s, so a single collapse costs one strike
      if (b.kind === 'prop' || (protCool[b.b] && S.t - protCool[b.b] < 1.5)) return;
      protCool[b.b] = S.t;
      S.stats.protHits++; ev({ type: 'protectDown', x: p.x, y: p.y, n: S.stats.protHits }); return;
    }
    if (b.target) { S.stats.targetsDone++; ev({ type: 'target', x: p.x, y: p.y, left: S.stats.targets - S.stats.targetsDone }); }
    if (b.kind === 'prop') { const cash = Math.round(4 * gear.payout); S.stats.cash += cash; ev({ type: 'cash', x: p.x, y: p.y, cash }); return; }
    S.stats.done += b.value;
    const cash = Math.round(b.value * gear.payout);
    S.stats.cash += cash;
    ev({ type: 'cash', x: p.x, y: p.y, cash });
  }

  function removeBlock(b) {
    S.byCollider.delete(b.collider.handle);
    world.removeRigidBody(b.body);
    b.removed = true;
    if (b.kind === 'chunk') S.chunks--;
  }
  function toDecal(b) {
    const p = b.body.translation();
    S.decals.push({ x: p.x, y: p.y, a: b.body.rotation(), w: b.w, h: b.h, seed: b.seed, mat: b.mat, srcMat: b.srcMat, style: b.style, skin: b.skin, protect: b.protect, kind: 'chunk' });
    if (S.decals.length > MAX_DECALS) S.decals.shift();
    removeBlock(b);
  }

  function breakBlock(b, source) {
    if (b.broken) return;
    b.broken = true;
    markDown(b);
    const p = b.body.translation(), a = b.body.rotation(), v = b.body.linvel(), av = b.body.angvel();
    const m = MAT[b.mat];
    S.stats.broken++;
    ev({ type: 'break', mat: b.mat, kind: b.kind, ptype: b.ptype, x: p.x, y: p.y, w: b.w, h: b.h, a, vx: v.x, vy: v.y, protect: b.protect, style: b.style, seed: b.seed, source });
    removeBlock(b);
    if (m.explode) return explode(p.x, p.y, 5.5, 140);
    if (!m.chunks || b.kind === 'chunk') return;
    const nx = b.kind === 'roof' ? 3 : 2, ny = 2;
    const cw = b.w / nx, ch = (b.kind === 'roof' ? b.h * 0.6 : b.h) / ny;
    const ca = Math.cos(a), sa = Math.sin(a);
    for (let i = 0; i < nx; i++) for (let j = 0; j < ny; j++) {
      if (S.chunks >= MAX_CHUNKS) { ev({ type: 'dust', x: p.x, y: p.y, mat: b.mat, n: 2 }); continue; }
      if (rnd() < 0.2) { ev({ type: 'dust', x: p.x, y: p.y, mat: b.mat, n: 1 }); continue; }
      const lx = (i + 0.5) * cw - b.w / 2, ly = (j + 0.5) * ch - (b.kind === 'roof' ? b.h * 0.3 : b.h / 2);
      const wx = p.x + lx * ca - ly * sa, wy = p.y + lx * sa + ly * ca;
      const s = 0.72 + rnd() * 0.22, kick = 1.2 + rnd() * 1.6;
      const c = addBlock({
        kind: 'chunk', mat: 'wbcs'.includes(b.mat) ? b.mat : 'r', srcMat: b.mat,
        w: cw * s, h: ch * s, x: wx, y: wy, a: a + (rnd() - 0.5) * 0.5,
        vx: v.x * 0.8 + lx * kick, vy: v.y * 0.8 + ly * kick + 1, av: av + (rnd() - 0.5) * 4,
        hpMul: b.mat === 's' ? 0.2 : 0.18, protect: b.protect, style: b.style, skin: b.skin,
      });
      c.down = true; c.value = 0;
      S.chunks++;
    }
  }

  function explode(x, y, rad, power) {
    ev({ type: 'explode', x, y, r: rad });
    for (const b of S.blocks) {
      if (b.removed || b.broken) continue;
      const p = b.body.translation();
      const dx = p.x - x, dy = p.y - y, d = Math.hypot(dx, dy);
      if (d > rad) continue;
      const f = 1 - d / rad;
      b.body.wakeUp();
      const nx = dx / (d || 1), ny = dy / (d || 1);
      b.body.applyImpulse({ x: nx * f * 14 * b.mass, y: (ny * 0.6 + 0.5) * f * 14 * b.mass }, true);
      b.body.applyTorqueImpulse((rnd() - 0.5) * f * 6 * b.mass, true);
      S.pending.push({ at: S.t + 0.06 + rnd() * 0.08, b, d: power * f * f + 4 });
    }
    const bp = S.ball.body.translation(), bd = Math.hypot(bp.x - x, bp.y - y);
    if (bd < rad) S.ball.body.applyImpulse({ x: (bp.x - x) / bd * 6 * S.ball.mass * (1 - bd / rad), y: 3 * S.ball.mass * (1 - bd / rad) }, true);
  }
  S.pending = [];
  S.explode = explode;

  function control(dt) {
    const T = S.trolley, c = S.ctl;
    const maxV = gear.speed, acc = gear.accel;
    let want = 0;
    if (c.tx != null) {
      const dx = c.tx - T.x;
      want = Math.max(-maxV, Math.min(maxV, dx * 4.5));
      if (Math.abs(dx) < 0.03) want = 0;
    } else want = c.kx * maxV;
    // reversing direction is slower than speeding up: a heavy trolley can't be pumped like a yo-yo
    const reversing = T.v * (want - T.v) < 0 && Math.abs(T.v) > 0.5;
    const a = reversing ? acc * 0.55 : acc;
    T.v += Math.max(-a * dt, Math.min(a * dt, want - T.v));
    T.px = T.x;
    T.x += T.v * dt;
    const lo = level.minX + 0.5, hi = level.maxX - 0.5;
    if (T.x < lo) { T.x = lo; T.v = Math.max(0, T.v); }
    if (T.x > hi) { T.x = hi; T.v = Math.min(0, T.v); }
    let lwant = 0;
    if (c.tl != null) { const dl = c.tl - T.len; lwant = Math.max(-gear.winch, Math.min(gear.winch, dl * 5)); if (Math.abs(dl) < 0.03) lwant = 0; }
    else lwant = c.kl * gear.winch;
    T.lv += Math.max(-gear.winch * 6 * dt, Math.min(gear.winch * 6 * dt, lwant - T.lv));
    T.len = Math.max(S.minLen, Math.min(S.maxLen, T.len + T.lv * dt));
    trolley.setNextKinematicTranslation({ x: T.x, y: jibY });
    setRope(T.len);
  }

  S.step = function () {
    control(STEP);
    prevVel.clear();
    // previous poses for render interpolation, previous velocities for impact speed
    world.forEachActiveRigidBody(b => { const v = b.linvel(); prevVel.set(b.handle, { x: v.x, y: v.y }); });
    for (const b of S.blocks) { if (b.removed) continue; const p = b.body.translation(); b.px = p.x; b.py = p.y; b.pa = b.body.rotation(); }
    { const p = S.ball.body.translation(); S.ball.px = p.x; S.ball.py = p.y; S.ball.pa = S.ball.body.rotation(); }
    world.step(evq);
    S.t += STEP;
    const ballH = S.ball.collider.handle;
    evq.drainContactForceEvents(e => {
      const h1 = e.collider1(), h2 = e.collider2();
      const A = S.byCollider.get(h1), B = S.byCollider.get(h2);
      const isBallA = h1 === ballH, isBallB = h2 === ballH;
      if (!A && !B && !isBallA && !isBallB) return;
      const d = e.maxForceDirection();
      const body1 = isBallA ? S.ball.body : A ? A.body : null;
      const body2 = isBallB ? S.ball.body : B ? B.body : null;
      const v1 = body1 ? velOf(body1) : { x: 0, y: 0 }, v2 = body2 ? velOf(body2) : { x: 0, y: 0 };
      const vn = Math.abs((v1.x - v2.x) * d.x + (v1.y - v2.y) * d.y);
      if (vn < 1.6) return;
      const p = (body1 || body2).translation();
      const q = body2 && body1 ? body2.translation() : p;
      const px = (p.x + q.x) / 2, py = (p.y + q.y) / 2;
      const m1 = isBallA ? S.ball.mass : A ? A.mass : 1e9, m2 = isBallB ? S.ball.mass : B ? B.mass : 1e9;
      if (isBallA || isBallB) {
        const blk = isBallA ? B : A;
        if (blk) {
          const dmg = (vn * vn - 2) * 3.6 * gear.power;
          if (vn > 3.2 && S.t - S.lastHitT > 0.4 && blk.kind !== 'chunk') { S.hits++; ev({ type: 'swing', n: S.hits }); }
          if (vn > 3.2) S.lastHitT = S.t;
          damage(blk, dmg, px, py, 'ball');
          ev({ type: 'ballHit', x: px, y: py, v: vn, mat: blk.mat, kind: blk.kind });
        } else if (vn > 4) ev({ type: 'ballGround', x: S.ball.body.translation().x, y: 0, v: vn });
        return;
      }
      const e2 = Math.max(0, vn * vn - 18) * 1.6;
      if (A) damage(A, e2 * Math.min(1.5, m2 / (m1 + m2) * 2), px, py, 'fall');
      if (B) damage(B, e2 * Math.min(1.5, m1 / (m1 + m2) * 2), px, py, 'fall');
      if (!A || !B) { const blk = A || B; if (vn > 5 && !blk.removed) ev({ type: 'land', x: px, y: py, mat: blk.mat, v: vn, kind: blk.kind }); }
    });
    if (S.pending.length) {
      const now = S.t, keep = [];
      for (const p of S.pending) { if (p.at <= now) { if (!p.b.removed) { const q = p.b.body.translation(); damage(p.b, p.d, q.x, q.y, 'boom'); } } else keep.push(p); }
      S.pending = keep;
    }
    // what counts as demolished: broken, or knocked well below its floor, or toppled over
    if (Math.round(S.t / STEP) % 6 === 0) {
      for (const b of S.blocks) {
        if (b.removed) continue;
        const p = b.body.translation();
        if (!b.down && b.kind !== 'chunk') {
          const rot = Math.abs(normAng(b.body.rotation()));
          const tilted = rot > 1.0 && rot < TAU - 1.0;
          const dropped = b.y0 - p.y;
          if (b.kind === 'prop') { if (dropped > 1.5 || tilted) markDown(b); }
          else if (b.row === 0) { if (tilted || Math.abs(p.x - b.x0) > 2.6) markDown(b); }
          else if (dropped > TILE_H * 1.4 || (tilted && dropped > TILE_H * 0.9)) markDown(b);
        }
        if (p.y < -3 || Math.abs(p.x) > 500) { markDown(b); removeBlock(b); continue; }
        if (b.kind === 'chunk' && S.t - b.born > 1.5) {
          const v = b.body.linvel();
          if (b.body.isSleeping() || (S.t - b.born > 6 && Math.hypot(v.x, v.y) < 0.3)) toDecal(b);
        }
      }
      if (S.blocks.length > 500) S.blocks = S.blocks.filter(b => !b.removed);
    }
  };

  // settle the stacks under their own weight before play, then freeze them until touched
  S.settling = true;
  const T = S.trolley;
  for (let i = 0; i < 90; i++) { S.ctl.tx = T.x; S.ctl.tl = T.len; S.step(); }
  S.settling = false; S.t = 0; S.events.length = 0; S.pending.length = 0; S.hits = 0; S.lastHitT = -9;
  for (const b of S.blocks) { if (b.removed) continue; const p = b.body.translation(); b.x0 = p.x; b.y0 = p.y; b.down = false; b.body.setLinvel({ x: 0, y: 0 }, false); b.body.setAngvel(0, false); b.body.sleep(); }
  S.stats.done = 0; S.stats.cash = 0; S.stats.protHits = 0; S.stats.broken = 0; S.stats.targetsDone = 0;
  S.ball.body.setLinvel({ x: 0, y: 0 }, true);
  S.ctl = { tx: null, tl: null, kx: 0, kl: 0 };

  S.pct = () => S.stats.total ? Math.min(1, S.stats.done / S.stats.total) : 0;
  S.free = () => { try { world.free(); evq.free(); } catch (e) { } };
  return S;
}
function normAng(a) { a %= TAU; return a < 0 ? a + TAU : a; }

export const PROPS = {
  ac: { w: 1.0, h: 0.7, dens: 0.9, hp: 14 },
  tank: { w: 1.3, h: 1.6, dens: 0.6, hp: 16 },
  antenna: { w: 0.25, h: 1.8, dens: 0.8, hp: 10 },
  crate: { w: 0.9, h: 0.9, dens: 0.6, hp: 12 },
  sign: { w: 1.8, h: 1.1, dens: 0.5, hp: 10 },
  pot: { w: 0.8, h: 0.9, dens: 0.6, hp: 8 },
};

// Gear stats from upgrade tiers. Power grows gently so upgrades help without trivialising contracts.
export function gearFrom(up) {
  const w = up.ball | 0, m = up.motor | 0, p = up.payout | 0;
  return {
    ballR: 0.85 + w * 0.05,
    ballDens: 7 + w * 1.6,
    power: [1, 1.2, 1.42, 1.68, 1.95, 2.25][w] || 2.25,
    speed: 6 + m * 1.1,
    accel: 11 + m * 2.2,
    winch: 6 + m * 1.0,
    payout: 1 + p * 0.15,
  };
}
