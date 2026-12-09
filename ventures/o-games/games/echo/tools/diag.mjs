import { LEVELS } from '../src/levels.js';
import { playLevel } from './brain.mjs';
const ids = process.argv.slice(3), skill = +process.argv[2];
for (const L of LEVELS) if (!ids.length || ids.includes(L.id)) for (const omni of [true, false]) for (let s = 1; s <= 3; s++) { const r = playLevel(L, { skill, seed: s, omni }); console.log(L.id, omni ? 'omni' : 'real', r.result, r.pct, r.what, r.u, 'pings', r.pings); }
