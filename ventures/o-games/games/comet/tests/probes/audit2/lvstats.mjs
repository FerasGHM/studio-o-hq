const { LEVELS, WORLDS } = await import(process.argv[2] + '/src/levels.js');
const rows = LEVELS.map((lv, i) => {
  const w = WORLDS.findIndex(w => i >= w.from && i < w.to);
  const P = lv.planets;
  const f = [];
  if (P.some(p => p.rev)) f.push('rev'); if (P.some(p => p.path)) f.push('move'); if (P.some(p => p.pulse)) f.push('pulse');
  if (P.some(p => p.r < 17 && !p.goal && P.indexOf(p))) f.push('small');
  if ((lv.mines || []).length) f.push('mine' + lv.mines.length + ((lv.mines || []).some(m => m.path) ? 'm' : ''));
  if ((lv.sweepers || []).length) f.push('sweep' + lv.sweepers.length);
  if ((lv.holes || []).length) f.push('hole' + lv.holes.length); if ((lv.worms || []).length) f.push('worm');
  // shape: sequence of turn angles
  const hd = []; for (let k = 1; k < P.length; k++) hd.push(Math.atan2(P[k].y - P[k-1].y, P[k].x - P[k-1].x));
  return { n: `${w+1}-${i - WORLDS[w].from + 1}`, name: lv.name, hops: P.length - 1, f: f.join(','), span: Math.round(Math.hypot(P.at(-1).x, P.at(-1).y)), hd: hd.map(a => Math.round(a * 57)).join('/') };
});
for (const r of rows) console.log([r.n, r.name, r.hops, r.span, r.f, r.hd].join('\t'));
