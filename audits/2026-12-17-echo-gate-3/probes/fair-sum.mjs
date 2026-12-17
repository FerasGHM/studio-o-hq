// Summarises probe-fair JSON lines: win curve, campaign time estimate, and death classes.
// Usage: node fair-sum.mjs <file.jsonl>
import { readFileSync } from 'fs';
const rows = readFileSync(process.argv[2], 'utf8').trim().split('\n').map(l => JSON.parse(l));
const by = {}; for (const r of rows) (by[r.id] = by[r.id] || []).push(r);
const W = [[], [], [], []]; let line = '', mins = [0, 0, 0, 0];
for (const id of Object.keys(by)) {
  const rs = by[id], w = rs.filter(r => r.result === 'won'), p = w.length / rs.length, wi = +id[0] - 1; W[wi].push(p);
  const tDie = rs.filter(r => r.result === 'dead').map(r => r.t), tWin = w.map(r => r.t), mean = a => a.length ? a.reduce((x, y) => x + y, 0) / a.length : 0;
  const att = p > 0 ? 1 / p : 50; const sec = (att - 1) * (mean(tDie) + 2.5) + (p > 0 ? mean(tWin) + 4 : 0); mins[wi] += sec / 60;
  line += `${id}:${Math.round(p * 100)} `;
}
console.log('win % per cave:', line);
console.log('world means:', W.map(a => Math.round(a.reduce((x, y) => x + y, 0) / a.length * 100) + '%').join(' / '), ' min/max cave:', W.map(a => Math.round(Math.min(...a) * 100) + '-' + Math.round(Math.max(...a) * 100)).join(' / '));
console.log('estimated minutes to clear each world (1/p attempts, +2.5 s per retry, +4 s per win):', mins.map(m => m.toFixed(1)).join(' / '));
const d = rows.filter(r => r.result === 'dead'); for (const r of d) if (r.litAge !== null && r.litAge > r.t) r.litAge = null; /* -9 sentinel = never lit */ const cnt = {}; for (const r of d) cnt[r.what] = (cnt[r.what] || 0) + 1;
console.log('deaths', d.length, 'by cause', JSON.stringify(cnt));
const never = d.filter(r => r.litAge === null), dark = d.filter(r => r.litAge !== null && r.litAge > r.fade), lit = d.filter(r => r.litAge !== null && r.litAge <= r.fade);
console.log(`killer lit at death (age <= fade): ${lit.length}; seen earlier but faded: ${dark.length}; never lit in that run: ${never.length}`);
const nv = {}; for (const r of never) nv[r.what] = (nv[r.what] || 0) + 1; console.log('never-lit deaths by cause', JSON.stringify(nv));
/* last-lit age, not first-lit */ const tooFresh = d.filter(r => r.litAge !== null && r.litAge < 0.35 && r.what !== 'rock'); console.log('non-rock deaths where the killer was first lit < 0.35 s before contact (lit age < 0.35):', tooFresh.length, JSON.stringify(tooFresh.slice(0, 6).map(r => [r.id, r.what, r.litAge])));
const rk = d.filter(r => r.what === 'rock'); const src = {}; for (const r of rk) src[r.trigSrc] = (src[r.trigSrc] || 0) + 1;
const td = rk.map(r => r.trigDist).filter(x => x != null).sort((a, b) => a - b);
console.log('rock deaths', rk.length, 'trigger source', JSON.stringify(src), 'trigger distance ahead of bat p10/p50/p90', td.length ? [td[Math.floor(td.length * 0.1)], td[td.length >> 1], td[Math.floor(td.length * 0.9)]].join('/') : '-', 'state', JSON.stringify(rk.reduce((o, r) => (o[r.rockState] = (o[r.rockState] || 0) + 1, o), {})));
const sp = d.filter(r => r.what === 'spider' || r.what === 'thread'); console.log('spider/thread deaths', sp.length, 'killer spider never lit by any ring:', sp.filter(r => !r.everLit).length);
const starve = d.filter(r => r.minCharge2s < 1).length; console.log('deaths with < 1 ping charge at some point in the last 2 s:', starve, 'of', d.length);
