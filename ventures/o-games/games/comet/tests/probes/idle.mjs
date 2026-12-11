// Gate probe: with no input, no level may be won (60 s of simulated time per level).
import { LEVELS } from '../../src/levels.js';
import { createState, step, DT } from '../../src/sim.js';
let wins = 0, deaths = 0;
for (const lv of LEVELS) { const st = createState(lv); for (let i = 0; i < 60 / DT && !st.done && !st.dead; i++) { st.ev = []; step(lv, st); } if (st.done) wins++; if (st.dead) deaths++; }
console.log(JSON.stringify({ probe: 'idle', levels: LEVELS.length, idleWins: wins, idleDeaths: deaths }));
