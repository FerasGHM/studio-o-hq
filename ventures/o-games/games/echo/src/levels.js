// 40 caves in 4 worlds, plus the daily cave. Segment lists are hand-set; CALIB (from tools/calibrate.mjs) fine-tunes each cave.
export const WORLDS = [
  { id: 0, name: 'Whisper Hollow', sonar: '#b7a6ff', rim: '#d9d0ff', rock: ['#2a2350', '#141029', '#07060f'], bg: '#06060d', accent: '#8f7bff', key: 0 },
  { id: 1, name: 'Drip Grotto', sonar: '#7fe6ff', rim: '#cff6ff', rock: ['#173a4a', '#0b1d27', '#03080c'], bg: '#03080b', accent: '#46c9ef', key: 1 },
  { id: 2, name: 'Crystal Deep', sonar: '#ff9be0', rim: '#ffd6f2', rock: ['#3d1f45', '#1d0f23', '#09040c'], bg: '#08040a', accent: '#ff6fcf', key: 2 },
  { id: 3, name: 'Silk Halls', sonar: '#b4ffb8', rim: '#e5ffe2', rock: ['#2b3a2c', '#141c15', '#060906'], bg: '#050806', accent: '#7fe58a', key: 3 },
];

const W1 = [
  ['First Flight', 'intro open snake open exit'],
  ['Low Ceiling', 'intro open squeeze snake exit'],
  ['Teeth', 'intro open teeth snake exit'],
  ['Two Ways', 'intro snake fork open exit'],
  ['The Throat', 'intro squeeze teeth squeeze snake exit'],
  ['Zigzag', 'intro zig open teeth snake exit'],
  ['Wrong Turn', 'intro fork snake fork exit'],
  ['Long Dark', 'intro snake teeth zig squeeze open exit'],
  ['Needle Row', 'intro teeth squeeze teeth fork exit'],
  ['Hollow Heart', 'intro zig fork teeth squeeze snake fork exit'],
];
const W2 = [
  ['Rainroom', 'intro open drop snake exit'],
  ['Loose Ceiling', 'intro drop squeeze drop exit'],
  ['Puddle Run', 'intro snake drop teeth exit'],
  ['Split Stream', 'intro drop fork snake exit'],
  ['Echo Chamber', 'intro zig drop squeeze drop exit'],
  ['Dripline', 'intro teeth drop fork snake exit'],
  ['Undertow', 'intro squeeze drop zig drop exit'],
  ['Falling Fangs', 'intro drop teeth drop squeeze exit'],
  ['Sump', 'intro snake fork drop zig drop exit'],
  ['Grotto Gate', 'intro drop teeth fork drop squeeze drop exit'],
];
const W3 = [
  ['First Light', 'intro open crystal snake exit'],
  ['Prism', 'intro crystal squeeze crystal exit'],
  ['Geode', 'intro snake crystal teeth exit'],
  ['Shard Fork', 'intro crystal fork snake exit'],
  ['Resonance', 'intro crystal zig crystal squeeze exit'],
  ['Glass Teeth', 'intro teeth crystal drop crystal exit'],
  ['Chime Row', 'intro crystal fork crystal zig exit'],
  ['Amethyst', 'intro squeeze crystal drop teeth crystal exit'],
  ['Mirror Maze', 'intro crystal fork squeeze fork crystal exit'],
  ['Crystal Heart', 'intro crystal teeth crystal zig drop crystal fork exit'],
];
const W4 = [
  ['Cobwebs', 'intro open spider snake exit'],
  ['Hanging On', 'intro spider squeeze spider exit'],
  ['Lurkers', 'intro snake spider teeth exit'],
  ['Silk Fork', 'intro spider fork snake exit'],
  ['Weavers', 'intro spider zig spider crystal exit'],
  ['Dropline', 'intro drop spider teeth spider exit'],
  ['Nest', 'intro spider fork crystal spider exit'],
  ['Long Silk', 'intro squeeze spider zig drop spider exit'],
  ['Queen’s Hall', 'intro spider fork spider crystal squeeze exit'],
  ['Moonrise', 'intro spider teeth crystal drop fork spider zig exit'],
];
const LISTS = [W1, W2, W3, W4];

// Per-world ramps: [first cave, tenth cave]
const RAMP = [
  { speed: [215, 250], fade: [2.7, 2.2], regen: [1.9, 2.4], gap: [[310, 175], [270, 128]] },
  { speed: [232, 265], fade: [2.3, 1.95], regen: [2.1, 2.5], gap: [[290, 160], [265, 124]], drips: true },
  { speed: [245, 280], fade: [2.0, 1.7], regen: [2.2, 2.6], gap: [[285, 150], [260, 120]], drips: false },
  { speed: [255, 292], fade: [1.85, 1.5], regen: [2.3, 2.7], gap: [[280, 150], [255, 118]], drips: true },
];

// Calibration: id -> { ease, par }. par from tools/par.mjs; ease set where the human-model bot (tools/audit/probe-fair.mjs, skill 0.45) fell under 30%. ease > 0 widens, slows and lengthens memory.
export const CALIB = {"1-1":{par:7},"1-2":{par:7},"1-3":{par:7},"1-4":{par:13},"1-5":{par:10},"1-6":{par:10},"1-7":{par:16},"1-8":{par:13},"1-9":{par:15},"1-10":{par:24},"2-1":{par:8},"2-2":{par:8},"2-3":{par:9},"2-4":{par:13},"2-5":{par:12},"2-6":{par:16},"2-7":{par:12},"2-8":{par:12},"2-9":{par:17},"2-10":{ease:0.4,par:21},"3-1":{par:9},"3-2":{par:8},"3-3":{par:10},"3-4":{par:12},"3-5":{par:10},"3-6":{par:12},"3-7":{par:14},"3-8":{par:14},"3-9":{ease:0.7,par:20},"3-10":{par:22},"4-1":{par:9},"4-2":{par:10},"4-3":{par:10},"4-4":{par:14},"4-5":{par:12},"4-6":{par:14},"4-7":{par:16},"4-8":{par:16},"4-9":{ease:0.7,par:18},"4-10":{ease:1.5,par:24}};
export function withEase(L, C = {}) {
  const e = C.ease || 0, o = Object.assign({}, L, { ease: e, par: C.par || L.par || 0, geoSpeed: L.speed });
  o.speed = Math.round(L.speed * (1 - 0.07 * e)); o.fade = +(L.fade * (1 + 0.15 * e)).toFixed(2); o.regen = +(L.regen * (1 - 0.08 * e)).toFixed(2);
  const gm = C.gapMul || 1; o.gap = L.gap.map(x => Math.round(x * gm)); o.clear = Math.round(L.clear * gm); o.wig = (L.wig || 1) / Math.sqrt(gm);
  return o;
}

export const BASE = [];
for (let w = 0; w < 4; w++) for (let i = 0; i < 10; i++) {
  const R = RAMP[w], f = i / 9, m = (a) => a[0] + (a[1] - a[0]) * f;
  const [name, segs] = LISTS[w][i];
  const id = `${w + 1}-${i + 1}`;
  BASE.push(({
    id, w, i, name, segs: segs.split(' '), seed: 1000 + w * 97 + i * 13,
    speed: m(R.speed), fade: m(R.fade), regen: +m(R.regen).toFixed(2),
    gap: [m([R.gap[0][0], R.gap[1][0]]), m([R.gap[0][1], R.gap[1][1]])],
    wig: w === 0 ? 0.6 + 0.4 * f : 1, blocked: id !== '1-4', drips: !!R.drips, lenMul: +(1.3 + f * 0.2).toFixed(2), toothGap: 165 - f * 25, clear: 104 - f * 14, spiderPer: 2.8 - f * 0.5, par: 0,
  }));
}

export const LEVELS = BASE.map(b => withEase(b, CALIB[b.id]));

// Daily cave: one seed per calendar day, a mix of every world's hazards.
export function dailyLevel(date = new Date()) {
  const key = date.getUTCFullYear() * 10000 + (date.getUTCMonth() + 1) * 100 + date.getUTCDate();
  let s = key; const r = () => (s = (s * 1103515245 + 12345) >>> 0) / 4294967296;
  const pool = ['snake', 'teeth', 'squeeze', 'fork', 'zig', 'drop', 'crystal', 'spider'];
  const segs = ['intro']; for (let i = 0; i < 6; i++) segs.push(pool[Math.floor(r() * pool.length)]); segs.push('exit');
  const w = Math.floor(r() * 4);
  return { id: 'daily', w, i: 0, name: 'Daily Cave', segs, seed: key, lenMul: 1.4, speed: 255, fade: 1.9, regen: 2.4, gap: [275, 135], drips: true, toothGap: 150, clear: 96, spiderPer: 2.5, par: 0, key };
}
