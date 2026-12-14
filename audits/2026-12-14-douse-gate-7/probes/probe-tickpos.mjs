// Auditor probe (gate 4): HUD tick positions (main.js showHud tp[]) against the real star thresholds, all 40 call-outs.
const dir = process.argv[2];
const { LEVELS, prepLevel } = await import(dir + '/src/levels.js');
let off = 0, maxd = 0, rows = [];
LEVELS.forEach((L, i) => { const lv = prepLevel(L, i); const tp = lv.stars.slice();
  for (let k = 1; k < tp.length; k++) tp[k] = Math.max(tp[k], tp[k - 1] + 9); const over = tp[tp.length - 1] - 97; if (over > 0) for (let k = tp.length - 1; k >= 0; k--) tp[k] = Math.min(tp[k], 97 - (tp.length - 1 - k) * 9);
  const d = tp.map((t, k) => t - lv.stars[k]); const m = Math.max(...d.map(Math.abs)); if (m) off++; maxd = Math.max(maxd, m);
  rows.push(`${Math.floor(i / 10) + 1}-${i % 10 + 1} ${L.name.padEnd(18)} stars ${lv.stars.join('/')}  ticks drawn at ${tp.join('/')}  offset ${d.join('/')}  limit keep>${100 - lv.limit}`); });
console.log(rows.join('\n')); console.log(`\ncall-outs with a tick drawn away from its threshold: ${off}/40; largest offset ${maxd} points`);
