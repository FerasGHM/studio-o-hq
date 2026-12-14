import { readFileSync, writeFileSync } from 'fs';
import { placeStars, replayRoute, maximin } from '/home/user/studio-o-hq/ventures/o-games/games/comet/tools/lib/eval.mjs';
const [d, name] = [process.argv[2], process.argv[3]];
const { LEVELS } = await import(d + '/src/levels.js');
const L = { ...LEVELS[0], name };
const ps = placeStars(L); if (!ps) throw 'no stars'; L.stars = ps.stars; L.route = ps.route;
const chk = replayRoute(L, ps.route); const mm = maximin(L);
if (!(chk.done && chk.stars.every(Boolean) && mm >= 75)) throw 'check failed ' + mm;
// keep key order: name first
const { name: n, ...rest } = L; writeFileSync(d + '/line.txt', '  ' + JSON.stringify({ name: n, ...rest }) + ',');
console.log(d, name, 'mm', mm);
