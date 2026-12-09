// Every cave must be solvable by a bot that sees everything (no pings, so no falling rocks).
import { LEVELS, dailyLevel } from '../src/levels.js';
import { playLevel } from './brain.mjs';
let bad = 0;
const days = [...Array(+(process.argv[2] || 0))].map((_, i) => dailyLevel(new Date(Date.UTC(2026, 11, 9 + i))));
for (const L of LEVELS.concat(days)) { const r = playLevel(L, { skill: 1, omni: true }); if (r.result !== 'won') { bad++; console.log('UNSOLVED', L.id, L.key || '', r.pct, r.what, r.u); } }
console.log(bad ? `${bad} unsolved` : 'all solvable');
