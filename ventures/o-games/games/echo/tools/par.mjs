// Ping par per cave: median pings of a skilled bot (skill 0.85) over 9 runs. Prints a CALIB object.
import { LEVELS } from '../src/levels.js';
import { playLevel } from './brain.mjs';
const out = {};
for (const L of LEVELS) { const p = []; for (let s = 1; s <= 9; s++) { const r = playLevel(L, { skill: 0.85, seed: s * 17 + 3 }); if (r.result === 'won') p.push(r.pings); } p.sort((a, b) => a - b); out[L.id] = { par: p.length ? p[p.length >> 1] : Math.ceil(L.speed && 99) }; console.error(L.id, p.join(',')); }
console.log(JSON.stringify(out));
