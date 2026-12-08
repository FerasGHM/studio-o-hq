// Physics simulation (Rapier 2D). No DOM here, so tools/bot.mjs can run it headless in Node.
// World units are metres, y up, ground at y = 0. Fixed step of 1/60 s.
import { MAT, TILE_W, TILE_H } from './materials.js';

export const STEP = 1 / 60;
const MAX_CHUNKS = 160;     // live rubble bodies; past this, breaks turn into particles only
const ROOF_H = 1.7;

export function createSim(R, level, gear) {
  const world = new R.World({ x: 0, y: -14 }); // slightly heavy gravity reads better at game scale
  world.integrationParameters.numSolverIterations = 8;
  try { world.integrationParameters.contact_natural_frequency = 45; } catch (e) { }
  const evq = new R.EventQueue(true);
  const S = {
    R, world, level, gear, t: 0, blocks: [], byCollider: new Map(), chunks: 0,
    events: [], // drained by the game each frame: {type, ...}
    stats: { total: 0, done: 0, protTotal: 0, protHits: 0, cash: 0, broken: 0 },
    ctl: { tx: null, tl: null, kx: 0, kl: 0 },
  };
  const ev = e => S.events.push(e);

  // ---- ground
  const gBody = world.createRigidBody(R.RigidBodyDesc.fixed());
  world.createCollider(R.ColliderDesc.cuboid(400, 5).setTranslation(0, -5).setFriction(1), gBody);
  // invisible walls well outside the play area so rubble does not roll forever
  for (const x of [level.minX - 14, level.maxX + 14]) world.createCollider(R.ColliderDesc.cuboid(1, 60).setTranslation(x, 60), gBody);

  // ---- buildings
  function addBlock(o) {
    const m = MAT[o.mat];
    const bd = R.RigidBodyDesc.dynamic().setTranslation(o.x, o.y).setRotation(o.a || 0).setCanSleep(true);
    if (o.vx) bd.setLinvel(o.vx, o.vy);
    if (o.av) bd.setAngvel(o.av);
    const body = world.createRigidBody(bd);
    let cd;
    if (o.kind === 'roof') {
      const hw = o.w / 2, hh = o.h / 2;
      cd = R.ColliderDesc.convexHull(new Float32Array([-hw, -hh, hw, -hh, 0, hh]));
    } else cd = R.ColliderDesc.cuboid(o.w / 2 - 0.01, o.h / 2 - 0.01);
    cd.setDensity(m.dens).setFriction(m.fric).setRestitution(0.02)
      .setActiveEvents(R.ActiveEvents.CONTACT_FORCE_EVENTS).setContactForceEventThreshold(0.5);
    const collider = world.createCollider(cd, body);
    const b = Object.assign({ body, collider, hp: m.hp * (o.hpMul || 1), maxHp: m.hp * (o.hpMul || 1), down: false, broken: false, seed: (Math.random() * 1e6) | 0, born: S.t }, o);
    b.mass = body.mass();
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
        if (!MAT[ch]) return;
        const w = TILE_W, h = TILE_H;
        const b = addBlock({ kind: 'tile', mat: ch, w, h, x: bl.x + ci * w + w / 2, y: floor * h + h / 2, b: bi, col: ci, row: floor, protect: !!bl.protect, style: bl.style || 0, hpMul, top: ri === 0 || !MAT[(rows[ri - 1] || '')[ci]] });
        b.x0 = b.x; b.y0 = b.y;
      });
    });
    if (bl.roof === 'gable') {
      const w = rows[0].length * TILE_W;
      const b = addBlock({ kind: 'roof', mat: bl.roofMat || 'w', w: w + 0.6, h: ROOF_H, x: bl.x + w / 2, y: n * TILE_H + ROOF_H / 2, b: bi, protect: !!bl.protect, style: bl.style || 0, hpMul });
      // centroid of the triangle sits 1/3 up; collider is built around the body origin so shift is fine for looks
      b.x0 = b.x; b.y0 = b.y;
    }
  });
  for (const b of S.blocks) {
    b.value = Math.round(MAT[b.mat].value * b.w * b.h * (b.kind === 'roof' ? 0.5 : 1));
    if (b.protect) S.stats.protTotal++; else S.stats.total += b.value;
    b.body.sleep();
  }

  // ---- crane: kinematic trolley on the jib, ball on a rope joint
  const jibY = level.jibY;
  S.jibY = jibY;
  S.minLen = 2.2; S.maxLen = jibY - 0.8;
  const trolley = world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased().setTranslation(level.startX, jibY));
  S.trolley = { body: trolley, x: level.startX, v: 0, len: Math.min(S.maxLen, level.startLen || 7), lv: 0 };
  const br = gear.ballR;
  const ballBody = world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(level.startX, jibY - S.trolley.len).setCcdEnabled(true).setLinearDamping(0.05).setAngularDamping(0.4));
  const ballCol = world.createCollider(R.ColliderDesc.ball(br).setDensity(gear.ballDens).setFriction(0.4).setRestitution(0.15)
    .setActiveEvents(R.ActiveEvents.CONTACT_FORCE_EVENTS).setContactForceEventThreshold(0.5), ballBody);
  S.ball = { body: ballBody, collider: ballCol, r: br, mass: ballBody.mass() };
  let joint = null, jointLen = -1;
  function setRope(len) {
    if (Math.abs(len - jointLen) < 0.04 && joint) return;
    if (joint) world.removeImpulseJoint(joint, true);
    joint = world.createImpulseJoint(R.JointData.rope(len, { x: 0, y: 0 }, { x: 0, y: 0 }), trolley, ballBody, true);
    jointLen = len;
  }
  setRope(S.trolley.len);

  // ---- helpers
  const prevVel = new Map();
  function velOf(body) { const v = prevVel.get(body.handle); return v || { x: 0, y: 0 }; }

  function damage(b, dmg, px, py, source) {
    if (b.broken || dmg <= 0 || S.settling) return;
    const before = b.hp;
    b.hp -= dmg;
    if (dmg > 3) ev({ type: 'hit', mat: b.mat, x: px, y: py, power: Math.min(1, dmg / 80), protect: b.protect, source });
    if (b.protect && before === b.maxHp && dmg > 6) ev({ type: 'protectHit', x: px, y: py });
    if (b.hp <= 0) breakBlock(b, source);
  }

  function markDown(b) {
    if (b.down || S.settling) return;
    b.down = true;
    if (b.kind === 'chunk') return;
    if (b.protect) { S.stats.protHits++; ev({ type: 'protectDown', x: b.body.translation().x, y: b.body.translation().y, n: S.stats.protHits }); return; }
    S.stats.done += b.value;
    const cash = Math.round(b.value * gear.payout);
    S.stats.cash += cash;
    const p = b.body.translation();
    ev({ type: 'cash', x: p.x, y: p.y, cash });
  }

  function removeBlock(b) {
    S.byCollider.delete(b.collider.handle);
    world.removeRigidBody(b.body);
    b.removed = true;
    if (b.kind === 'chunk') S.chunks--;
  }

  function breakBlock(b, source) {
    if (b.broken) return;
    b.broken = true;
    markDown(b);
    const p = b.body.translation(), a = b.body.rotation(), v = b.body.linvel(), av = b.body.angvel();
    const m = MAT[b.mat];
    S.stats.broken++;
    ev({ type: 'break', mat: b.mat, kind: b.kind, x: p.x, y: p.y, w: b.w, h: b.h, a, vx: v.x, vy: v.y, protect: b.protect, style: b.style, seed: b.seed, source });
    removeBlock(b);
    if (m.explode) return explode(p.x, p.y, 5.5, 95);
    if (!m.chunks || b.kind === 'chunk') return;
    // split into 2x2 (or 3x2 for big roofs) rubble pieces that keep the block's motion
    const nx = b.kind === 'roof' ? 3 : 2, ny = 2;
    const cw = b.w / nx, ch = (b.kind === 'roof' ? b.h * 0.6 : b.h) / ny;
    const ca = Math.cos(a), sa = Math.sin(a);
    for (let i = 0; i < nx; i++) for (let j = 0; j < ny; j++) {
      if (S.chunks >= MAX_CHUNKS) { ev({ type: 'dust', x: p.x, y: p.y, mat: b.mat, n: 2 }); continue; }
      if (Math.random() < 0.22) { ev({ type: 'dust', x: p.x, y: p.y, mat: b.mat, n: 1 }); continue; } // some crumble to dust
      const lx = (i + 0.5) * cw - b.w / 2, ly = (j + 0.5) * ch - (b.kind === 'roof' ? b.h * 0.3 : b.h / 2);
      const wx = p.x + lx * ca - ly * sa, wy = p.y + lx * sa + ly * ca;
      const s = 0.72 + Math.random() * 0.22;
      const kick = 1.2 + Math.random() * 1.6;
      const c = addBlock({
        kind: 'chunk', mat: b.mat === 'w' || b.mat === 'b' || b.mat === 'c' || b.mat === 's' ? b.mat : 'r', srcMat: b.mat,
        w: cw * s, h: ch * s, x: wx, y: wy, a: a + (Math.random() - 0.5) * 0.5,
        vx: v.x * 0.8 + lx * kick, vy: v.y * 0.8 + ly * kick + 1, av: av + (Math.random() - 0.5) * 4,
        hpMul: b.mat === 's' ? 0.3 : 0.25, protect: false, style: b.style,
      });
      c.down = true; c.value = 0;
      S.chunks++;
    }
  }

  function explode(x, y, rad, power) {
    ev({ type: 'explode', x, y, r: rad });
    const hits = [];
    for (const b of S.blocks) {
      if (b.removed || b.broken) continue;
      const p = b.body.translation();
      const dx = p.x - x, dy = p.y - y, d = Math.hypot(dx, dy);
      if (d > rad) continue;
      const f = 1 - d / rad;
      b.body.wakeUp();
      const nx = dx / (d || 1), ny = dy / (d || 1);
      b.body.applyImpulse({ x: nx * f * 14 * b.mass, y: (ny * 0.6 + 0.5) * f * 14 * b.mass }, true);
      b.body.applyTorqueImpulse((Math.random() - 0.5) * f * 6 * b.mass, true);
      hits.push([b, power * f * f + 4]);
    }
    const bp = S.ball.body.translation(), bd = Math.hypot(bp.x - x, bp.y - y);
    if (bd < rad) S.ball.body.applyImpulse({ x: (bp.x - x) / bd * 6 * S.ball.mass * (1 - bd / rad), y: 3 * S.ball.mass * (1 - bd / rad) }, true);
    // delay damage a few frames so chain reactions ripple instead of popping at once
    for (const [b, d] of hits) S.pending.push({ at: S.t + 0.06 + Math.random() * 0.08, b, d, x, y });
  }
  S.pending = [];
  S.explode = explode;

  // ---- per-step update
  function control(dt) {
    const T = S.trolley, c = S.ctl;
    const maxV = gear.speed, acc = gear.accel;
    let want = 0;
    if (c.tx != null) {
      const dx = c.tx - T.x;
      // critically-damped approach: slow down before the target
      want = Math.max(-maxV, Math.min(maxV, dx * 4.5));
      if (Math.abs(dx) < 0.03) want = 0;
    } else want = c.kx * maxV;
    const dv = want - T.v;
    T.v += Math.max(-acc * dt, Math.min(acc * dt, dv));
    T.x += T.v * dt;
    const lo = level.minX + 0.5, hi = level.maxX - 0.5;
    if (T.x < lo) { T.x = lo; T.v = Math.max(0, T.v); }
    if (T.x > hi) { T.x = hi; T.v = Math.min(0, T.v); }
    let lwant = 0;
    if (c.tl != null) { const dl = c.tl - T.len; lwant = Math.max(-gear.winch, Math.min(gear.winch, dl * 5)); if (Math.abs(dl) < 0.03) lwant = 0; }
    else lwant = c.kl * gear.winch;
    T.lv += Math.max(-gear.winch * 6 * dt, Math.min(gear.winch * 6 * dt, lwant - T.lv));
    T.len = Math.max(S.minLen, Math.min(S.maxLen, T.len + T.lv * dt));
    // never winch the ball down into the ground: the rope can only go slack, so it is fine
    trolley.setNextKinematicTranslation({ x: T.x, y: jibY });
    setRope(T.len);
  }

  S.step = function () {
    control(STEP);
    // remember velocities to judge impact speeds after the solver has resolved them
    prevVel.clear();
    world.forEachActiveRigidBody(b => { const v = b.linvel(); prevVel.set(b.handle, { x: v.x, y: v.y }); });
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
          const dmg = (vn * vn - 1.5) * 4.2 * gear.power;
          damage(blk, dmg, px, py, 'ball');
          S.lastBallHit = { t: S.t, v: vn };
          ev({ type: 'ballHit', x: px, y: py, v: vn, mat: blk.mat });
        } else if (vn > 4) ev({ type: 'ballGround', x: S.ball.body.translation().x, y: 0, v: vn });
        return;
      }
      const e2 = Math.max(0, vn * vn - 18) * 1.6;
      if (A) damage(A, e2 * Math.min(1.5, m2 / (m1 + m2) * 2), px, py, 'fall');
      if (B) damage(B, e2 * Math.min(1.5, m1 / (m1 + m2) * 2), px, py, 'fall');
      if (!A || !B) { const blk = A || B; if (vn > 5 && !blk.removed) ev({ type: 'land', x: px, y: py, mat: blk.mat, v: vn, kind: blk.kind }); }
    });
    // delayed explosion damage
    if (S.pending.length) {
      const now = S.t, keep = [];
      for (const p of S.pending) { if (p.at <= now) { if (!p.b.removed) damage(p.b, p.d, p.b.body.translation().x, p.b.body.translation().y, 'boom'); } else keep.push(p); }
      S.pending = keep;
    }
    // displacement check (every 6 steps) and rubble clean-up
    if (((S.t / STEP) | 0) % 6 === 0) {
      for (const b of S.blocks) {
        if (b.removed) continue;
        const p = b.body.translation();
        if (!b.down && b.kind !== 'chunk') {
          const moved = Math.hypot(p.x - b.x0, p.y - b.y0);
          const rot = Math.abs(normAng(b.body.rotation()));
          if (moved > TILE_H * 0.6 || (rot > 0.6 && rot < Math.PI * 2 - 0.6)) markDown(b);
        }
        if (p.y < -3 || Math.abs(p.x) > 500) { markDown(b); removeBlock(b); continue; }
        if (b.kind === 'chunk' && S.t - b.born > 3.5 && b.body.isSleeping() && !b.fading) b.fading = S.t;
        if (b.fading && S.t - b.fading > 1.2) removeBlock(b);
      }
      if (S.blocks.length > 600) S.blocks = S.blocks.filter(b => !b.removed);
    }
  };

  // settle the stacks under their own weight before play, then freeze them until touched
  S.settling = true;
  const T = S.trolley;
  for (let i = 0; i < 90; i++) { S.ctl.tx = T.x; S.ctl.tl = T.len; S.step(); }
  S.settling = false; S.t = 0; S.events.length = 0; S.pending.length = 0;
  for (const b of S.blocks) { if (b.removed) continue; const p = b.body.translation(); b.x0 = p.x; b.y0 = p.y; b.down = false; b.body.setLinvel({ x: 0, y: 0 }, false); b.body.setAngvel(0, false); b.body.sleep(); }
  S.stats.done = 0; S.stats.cash = 0; S.stats.protHits = 0; S.stats.broken = 0;
  S.ball.body.setLinvel({ x: 0, y: 0 }, true);

  S.pct = () => S.stats.total ? Math.min(1, S.stats.done / S.stats.total) : 0;
  S.free = () => { try { world.free(); evq.free(); } catch (e) { } };
  return S;
}
function normAng(a) { a %= Math.PI * 2; return a < 0 ? a + Math.PI * 2 : a; }

// Gear stats from upgrade tiers.
export function gearFrom(up) {
  const w = up.ball | 0, m = up.motor | 0, p = up.payout | 0;
  return {
    ballR: 0.85 + w * 0.07,
    ballDens: 7 + w * 2.6,
    power: [1, 1.35, 1.8, 2.35, 3, 3.8][w] || 3.8,
    speed: 6 + m * 1.3,
    accel: 11 + m * 2.6,
    winch: 6 + m * 1.2,
    payout: 1 + p * 0.15,
  };
}
