// Writes src/levels.js from the chosen campaign candidates (/tmp/camp/s<slot>.json, made by tools/campaign.mjs).
// Level 1-1 stays hand-made (it carries the tutorial hold). Stars are placed on the exact-aim route.
// Usage: node tools/assemble.mjs [campDir] [pick.json]   (pick.json: optional {slot: candidateIndex} overrides)
import { readFileSync, writeFileSync, existsSync } from 'fs';
import { placeStars, replayRoute, maximin } from './lib/eval.mjs';
const dir = process.argv[2] || '/tmp/camp';
const pick = process.argv[3] && existsSync(process.argv[3]) ? JSON.parse(readFileSync(process.argv[3], 'utf8')) : {};
// Final order per world: slot files from tools/campaign.mjs; 'eN' = an extra level made from slot N's spec (more content).
const LAYOUT = [
  [1, 2, 3, 4, 5, 6, 7, 'e7', 8, 9, 10, 11, 'e11', 12, 13, 14, 15, 'e15', 16, 17, 18, 19, 'e19', 20],
  [21, 22, 23, 24, 'e24', 25, 26, 27, 28, 'e28', 29, 30, 31, 32, 'e32', 33, 34, 35, 36, 'e36', 37, 38, 39, 40],
  [41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60],
];
const NAMES = [
  ['First Light', 'Two Step', 'Hop Along', 'Easy Orbit', 'Pebble Path', 'First Mine', 'Mind the Gap', 'Stepping Stones', 'Minefield', 'Side Step', 'Thread It', 'Turnabout',
    'Crosswind', 'Backspin', 'Switchback', 'Zigzag', 'Ricochet', 'Tight Ring', 'Small World', 'Pinball', 'Long Way Home', 'Spiral In', 'Sunrise Run', 'Dawn Gate'],
  ['Drift', 'Ferry', 'Lift', 'Waltz', 'Tidal Drift', 'Patrol', 'Crossfire', 'Shuttle Run', 'Rush Hour', 'Swing Shift', 'Guard Dog', 'Watchtower', 'Two Dogs', 'Carousel',
    'Lantern Walk', 'Blink', 'Metronome', 'Heartbeat', 'Rose Bloom', 'Rose Window', 'Thorn Garden', 'Night Market', 'Petal Storm', 'Nebula Heart'],
  ['Pull', 'Hook Shot', 'Detour', 'Twin Pull', 'Wormhole', 'Portal Pair', 'Relay', 'Shortcut', 'Event Horizon', 'Ion Patrol', 'Loop the Hole',
    'Static Storm', 'Gravity Gate', 'Far Side', 'Deep Current', 'Dark Tide', 'Undertow', 'Singularity', 'Last Light', 'Ion Crown'],
];
const out = []; const sizes = LAYOUT.map(w => w.length);
const tut = "{ name: 'First Light', startAngle: Math.PI, planets: [P(0, 0, 24, 70), G(330, 0)], stars: [[120, -70], [165, -70], [210, -70]], tutorial: true }";
let gi = 0;
for (let w = 0; w < 3; w++) for (let j = 0; j < LAYOUT[w].length; j++, gi++) {
  const id = LAYOUT[w][j];
  if (id === 1) { out.push('  ' + tut + ','); continue; }
  const f = typeof id === 'string' ? `${dir}/${id}.json` : `${dir}/s${id}.json`;
  const d = JSON.parse(readFileSync(f, 'utf8'));
  const cands = d.cands; if (!cands.length) throw new Error('no candidate for ' + id);
  let lv = null;
  const order = pick[id] !== undefined ? [pick[id], ...cands.keys()] : [...cands.keys()];
  for (const k of order) { const c = cands[k]; if (!c) continue; const L = { name: NAMES[w][j], ...c.lv }; const ps = placeStars(L); if (ps) { L.stars = ps.stars; L.route = ps.route; const chk = replayRoute(L, ps.route); if (chk.done && chk.stars.every(Boolean) && maximin(L) >= (gi < 5 ? 100 : 50)) { lv = L; break; } } }
  if (!lv) throw new Error('no passing candidate for ' + id);
  out.push('  ' + JSON.stringify(lv) + ',');
  if (j === LAYOUT[w].length - 1 && w < 2) out.push(`\n  // ---------------- World ${w + 2} ----------------`);
}
const head = `// Campaign levels. Units: world px, y grows downward. 1-1 is hand-made (tutorial hold); the rest come from
// tools/gen.mjs, screened by tools/campaign.mjs on the Auditor's fairness lines and assembled by tools/assemble.mjs.
// World 1 teaches mines and arrow rings; world 2 adds motion, patrols and blinking rings; world 3 adds black holes and wormholes.
const P = (x, y, r, o, extra = {}) => ({ x, y, r, o, s: 1, ...extra });
const G = (x, y, r = 30, o = 80, extra = {}) => P(x, y, r, o, { goal: true, ...extra });

export const WORLDS = [
  { id: 0, name: 'Dawn Belt', from: 0, to: ${sizes[0]} },
  { id: 1, name: 'Rose Nebula', from: ${sizes[0]}, to: ${sizes[0] + sizes[1]} },
  { id: 2, name: 'Ion Deep', from: ${sizes[0] + sizes[1]}, to: ${sizes[0] + sizes[1] + sizes[2]} },
];

export const LEVELS = [
  // ---------------- World 1 ----------------
`;
writeFileSync('src/levels.js', head + out.join('\n') + '\n];\n');
console.log('wrote', gi, 'levels', sizes);
