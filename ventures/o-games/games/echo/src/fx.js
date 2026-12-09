// Game feel: particles, shake, flashes, hit-stop and the death tumble.
export function makeFx() {
  const P = [];
  const fx = {
    shake: 0, shakeU: 0, flash: 0, flashCol: '#ffffff', hitstop: 0, deathReveal: 0, scared: 0,
    deadDX: 0, deadDY: 0, deadRot: 0, deadT: 0, batGone: false,
    reset() { P.length = 0; fx.shake = 0; fx.flash = 0; fx.hitstop = 0; fx.deathReveal = 0; fx.deadDX = fx.deadDY = fx.deadRot = fx.deadT = 0; fx.batGone = false; },
    burst(u, v, n, col, spd, life, opts = {}) {
      for (let i = 0; i < n; i++) {
        const a = Math.random() * 6.2832, s = spd * (0.3 + Math.random() * 0.7);
        P.push({ u, v, vu: Math.cos(a) * s + (opts.vu || 0), vv: Math.sin(a) * s + (opts.vv || 0), l: life * (0.6 + Math.random() * 0.4), L: life, col, sz: opts.sz || 2.2, grav: opts.grav || 0, add: opts.add !== false });
      }
    },
    update(dt) {
      for (const p of P) { p.u += p.vu * dt; p.v += p.vv * dt; p.vv += p.grav * dt; p.vu *= 0.985; p.vv *= 0.985; p.l -= dt; }
      for (let i = P.length - 1; i >= 0; i--) if (P[i].l <= 0) P.splice(i, 1);
      fx.shake = Math.max(0, fx.shake - dt * 40); fx.shakeU = fx.shake > 0 ? (Math.random() - 0.5) * fx.shake : 0;
      fx.flash = Math.max(0, fx.flash - dt * 2.6); fx.deathReveal = Math.max(0, fx.deathReveal - dt * 0.35);
      if (fx.deadT > 0) { fx.deadT += dt; fx.deadDY += (40 + fx.deadT * 900) * dt; fx.deadRot += dt * 7; }
    },
    drawWorld(g) {
      for (const p of P) {
        g.globalCompositeOperation = p.add ? 'lighter' : 'source-over';
        g.globalAlpha = Math.max(0, p.l / p.L); g.fillStyle = p.col;
        g.fillRect(p.u - p.sz / 2, p.v - p.sz / 2, p.sz, p.sz);
      }
      g.globalCompositeOperation = 'source-over'; g.globalAlpha = 1;
    },
  };
  return fx;
}
