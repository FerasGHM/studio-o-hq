// Headless bot that plays like a careful human: picks a burning cell, then uses the on-screen aim preview
// to find an aim that lands on fire (or breaks the glass in the way), rescues waiting cats, and uses foam on oil.
// node tools/bot.mjs [levelFrom-levelTo] [gear json]   env SKILL (0.4 sloppy .. 1 sharp), QUIET
import { createSim, gearFrom, STEP, BASKET_OFF } from '../src/sim.js';
import { LEVELS, prepLevel } from '../src/levels.js';
import { createRequire } from 'module';
const think = createRequire(import.meta.url)('./brain.cjs');
const [a, b] = (process.argv[2] || '0-39').split('-').map(Number);
const up = JSON.parse(process.argv[3] || '{}');
const skill = +(process.env.SKILL || 1);
let seed = 1; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
export function play(li, up, skill) {
  const lv = prepLevel(LEVELS[li]);
  const S = createSim(lv, gearFrom(up));
  let t = 0; const mem = {};
  const nozzles = lv.nozzles || ['jet'];
    while (!S.done && t < 240) {
    if (t < 1.5) { S.step(); t += STEP; S.events.length = 0; continue; }
    think(S, lv, mem, skill, rnd); const aim = mem.aim;
    if (process.env.TRACE && S.steps % 120 === 0 && S.burning < 6) { const L = []; for (let k = 0; k < S.NX * S.NY; k++) if (S.burn[k] > 0) L.push(`${k % S.NX},${k / S.NX | 0}:t${S.type[k]}`); console.log('   cells', L.join(' ')); }
    if (process.env.TRACE && S.steps % 120 === 0) console.log(`  t${t.toFixed(0)} burn ${S.burning} dmg ${(S.damage() * 100).toFixed(0)}% tank ${S.tank.toFixed(0)} steam ${S.stats.steam.toFixed(1)} aim ${aim ? aim.ay.toFixed(1) : '-'} basket ${S.basket.y.toFixed(1)} smoke ${[...S.smoke].map(v => v.toFixed(1)).join(',')} ${S.cats.map(c => c.st).join(',')}`);
    if (process.env.MAPAT && S.steps % (60 * +process.env.MAPAT) === 0) {
      const ch = k => { const ty = S.type[k]; if (S.burn[k] > 0) return S.burn[k] > 0.6 ? '#' : '*'; if (ty === 0) return ' '; if (ty === 2) return S.fuel[k] < 0.05 && S.maxFuel[k] ? 'x' : '_'; if (ty === 3) return '|'; if (ty === 4) return '!'; if (ty === 5) return S.glass[k] > 0 ? '=' : ' '; if (ty === 6) return '^'; if (ty === 7) return ':'; return S.maxFuel[k] > 0.6 ? (S.fuel[k] < 0.1 ? 'x' : 'o') : S.heat[k] > 0.5 ? 'h' : S.wet[k] > 0.3 ? '~' : '.'; };
      console.log('t', t.toFixed(0), 'basket', S.basket.y.toFixed(1), 'aim', S.ctl.ax.toFixed(1), S.ctl.ay.toFixed(1), 'spray', S.spraying);
      for (let r = S.NY - 1; r >= 0; r--) { let l = ''; for (let c = 0; c < S.NX; c++) l += ch(S.idx(c, r)); if (l.trim()) console.log(String(r).padStart(2), l); }
    }
    S.step(); t += STEP; S.events.length = 0;
  }
  const saved = Math.round(S.saved() * 100), catsTotal = S.cats.length;
  const st = S.lost || !S.done ? 0 : Math.max(1, lv.stars.filter(s => saved >= s).length - (catsTotal - S.stats.saved));
  return { li, name: LEVELS[li].name, res: S.done ? (S.lost ? 'LOST' : 'OUT ') : 'TIME', t, saved, cats: `${S.stats.saved}/${catsTotal}`, glass: S.stats.glass, st, used: S.stats.used };
}
if (process.argv[1].endsWith('bot.mjs')) for (let li = a; li <= (b ?? a); li++) {
  const r = play(li, up, skill);
  console.log(`L${li + 1} ${r.name.padEnd(16)} ${r.res} ${r.t.toFixed(1)}s saved ${r.saved}% cats ${r.cats} glass ${r.glass} stars ${r.st}`);
}
