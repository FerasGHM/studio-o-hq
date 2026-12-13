// Writes src/levels.js from the chosen campaign candidates (/tmp/camp/s<slot>.json, made by tools/campaign.mjs).
// Level 1-1 stays hand-made (it carries the tutorial hold). Stars are placed on the exact-aim route.
// Usage: node tools/assemble.mjs [campDir] [pick.json]   (pick.json: optional {slot: candidateIndex} overrides)
import { readFileSync, writeFileSync, existsSync } from 'fs';
import { placeStars, replayRoute, maximin } from './lib/eval.mjs';
import { PER } from './campaign.mjs';
const dir = process.argv[2] || '/tmp/camp';
const pick = process.argv[3] && existsSync(process.argv[3]) ? JSON.parse(readFileSync(process.argv[3], 'utf8')) : {};
const NAMES = [
  ['First Light', 'Two Step', 'Hop Along', 'Easy Orbit', 'Pebble Path', 'First Mine', 'Mind the Gap', 'Minefield', 'Side Step', 'Thread It',
    'Turnabout', 'Backspin', 'Switchback', 'Zigzag', 'Tight Ring', 'Small World', 'Pinball', 'Long Way Home', 'Spiral In', 'Dawn Gate'],
  ['Drift', 'Ferry', 'Lift', 'Waltz', 'Patrol', 'Crossfire', 'Shuttle Run', 'Rush Hour', 'Guard Dog', 'Watchtower', 'Two Dogs', 'Carousel',
    'Blink', 'Metronome', 'Heartbeat', 'Rose Bloom', 'Thorn Garden', 'Night Market', 'Petal Storm', 'Nebula Heart'],
  ['Pull', 'Hook Shot', 'Detour', 'Twin Pull', 'Wormhole', 'Portal Pair', 'Relay', 'Shortcut', 'Event Horizon', 'Ion Patrol', 'Loop the Hole',
    'Static Storm', 'Gravity Gate', 'Far Side', 'Deep Current', 'Dark Tide', 'Undertow', 'Singularity', 'Last Light', 'Ion Crown'],
];
const out = [];
const tut = "{ name: 'First Light', startAngle: Math.PI, planets: [P(0, 0, 24, 70), G(330, 0)], stars: [[120, -70], [165, -70], [210, -70]], tutorial: true }";
for (let i = 0; i < 3 * PER; i++) {
  const w = Math.floor(i / PER), j = i % PER;
  if (i === 0) { out.push('  ' + tut + ','); continue; }
  const f = `${dir}/s${i + 1}.json`;
  const d = JSON.parse(readFileSync(f, 'utf8'));
  const cands = d.cands; if (!cands.length) throw new Error('no candidate for slot ' + (i + 1));
  let lv = null;
  const order = pick[i + 1] !== undefined ? [pick[i + 1], ...cands.keys()] : [...cands.keys()];
  for (const k of order) { const c = cands[k]; if (!c) continue; const L = { name: NAMES[w][j], ...c.lv }; const ps = placeStars(L); if (ps) { L.stars = ps.stars; L.route = ps.route; const chk = replayRoute(L, ps.route); if (chk.done && chk.stars.every(Boolean) && maximin(L) >= (i < 5 ? 100 : 50)) { lv = L; break; } } }
  if (!lv) throw new Error('no star route for slot ' + (i + 1));
  out.push('  ' + JSON.stringify(lv) + ',');
  if (j === PER - 1 && w < 2) out.push(`\n  // ---------------- World ${w + 2} ----------------`);
}
const head = `// Campaign levels. Units: world px, y grows downward. 1-1 is hand-made (tutorial hold); the rest come from
// tools/gen.mjs, screened by tools/campaign.mjs on the Auditor's fairness lines and assembled by tools/assemble.mjs.
// World 1 teaches mines and arrow rings; world 2 adds motion, patrols and blinking rings; world 3 adds black holes and wormholes.
const P = (x, y, r, o, extra = {}) => ({ x, y, r, o, s: 1, ...extra });
const G = (x, y, r = 30, o = 80, extra = {}) => P(x, y, r, o, { goal: true, ...extra });

export const WORLDS = [
  { id: 0, name: 'Dawn Belt', from: 0, to: ${PER} },
  { id: 1, name: 'Rose Nebula', from: ${PER}, to: ${2 * PER} },
  { id: 2, name: 'Ion Deep', from: ${2 * PER}, to: ${3 * PER} },
];

export const LEVELS = [
  // ---------------- World 1 ----------------
`;
writeFileSync('src/levels.js', head + out.join('\n') + '\n];\n');
console.log('wrote', 3 * PER, 'levels');
