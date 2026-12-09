import { LEVELS } from '../src/levels.js';
import { playLevel } from './brain.mjs';
const skill = +(process.argv[2] || 0.7), N = +(process.argv[3] || 6), only = process.argv[4];
for (const L of LEVELS) {
  if (only && !L.id.startsWith(only)) continue;
  let wins = 0, pct = [], pings = [], ts = [], lun = 0;
  for (let s = 1; s <= N; s++) { const r = playLevel(L, { skill, seed: s * 7 + 1, idle: skill < 0, human: !!process.env.HUMAN }); if (r.result === 'won') { wins++; pings.push(r.pings); lun += r.lunas; } pct.push(r.pct); ts.push(r.t); }
  const med = a => a.length ? a.slice().sort((x, y) => x - y)[a.length >> 1] : '-';
  console.log(L.id.padEnd(5), L.name.padEnd(15), 'win', `${wins}/${N}`.padEnd(6), 'medPct', String(med(pct)).padEnd(4), 'pings', String(med(pings)).padEnd(3), 't', med(ts), 'lunas/win', wins ? (lun / wins).toFixed(1) : '-');
}
