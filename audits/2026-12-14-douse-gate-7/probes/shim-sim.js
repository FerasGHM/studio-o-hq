// Auditor gate-5 shim: same sim, but the default fire seed sequence starts from env SEEDBASE (not the builder's fixed base).
import * as M from '/tmp/douse-g5/ventures/o-games/games/douse/src/sim.js';
export * from '/tmp/douse-g5/ventures/o-games/games/douse/src/sim.js';
let k = 0; const base = +(process.env.SEEDBASE || 1);
export function createSim(lv, gear, opts = {}) { return M.createSim(lv, gear, { ...opts, seed: opts.seed ?? ((base * 2654435761 + 104729 * k++) >>> 0) % 2147483646 }); }
