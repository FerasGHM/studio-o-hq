// Hand-built contracts. Each building is drawn as rows of material letters, top row first:
// w wood, b brick, c concrete, g glass, s steel, x gas cylinder, . empty.
// An UPPERCASE letter marks a target block that must come down to pass.
// protect: true marks a neighbour's building that must not be wrecked (3 strikes voids the contract).
// hits: N limits the contract to N ball strikes.
import { TILE_W, TILE_H } from './materials.js';

export const WORLDS = [
  { id: 'maple', name: 'Maple Street', sub: 'Suburbs', theme: 'day', props: ['crate', 'pot'] },
  { id: 'old', name: 'Old Town', sub: 'Brick district', theme: 'golden', props: ['tank', 'ac', 'pot'] },
  { id: 'harbor', name: 'Harbor Yard', sub: 'Docks', theme: 'harbor', props: ['crate', 'ac', 'antenna'] },
  { id: 'down', name: 'Downtown', sub: 'Skyline at night', theme: 'night', props: ['ac', 'antenna', 'sign', 'tank'] },
];

const fill = (n, s) => Array.from({ length: n }, () => s);
const B = (x, rows, o = {}) => Object.assign({ x, rows }, o);
const house = (x, w, f, o = {}) => B(x, fill(f, (o.mat || 'w').repeat(w)), Object.assign({ roof: 'gable' }, o));
const tower = (x, w, f, mat, o = {}) => B(x, fill(f, mat.repeat(w)), o);
const nb = (x, w = 2, f = 1) => house(x, w, f, { protect: true });

export const LEVELS = [
  // ---------------- District 1: Maple Street ----------------
  { w: 0, name: 'First Swing', dmgK: 4.5, hpK: 0.45, startY: 1.6, time: 40, stars: [50, 75, 95], tip: 'Swing into the house',
    buildings: [house(4, 3, 1)] },
  { w: 0, name: 'Two Storeys', time: 40, stars: [50, 75, 95],
    buildings: [house(3, 3, 2)] },
  { w: 0, name: 'Garage Sale', time: 45, stars: [50, 75, 92], tip: 'Smash the marked blocks',
    buildings: [house(1, 3, 2), B(10, ['WW', 'ww'])] },
  { w: 0, name: 'Mind the Neighbours', time: 45, stars: [50, 75, 92], tip: 'Spare the green house',
    buildings: [house(3, 3, 2), nb(13)] },
  { w: 0, name: 'Tall Timber', time: 50, stars: [50, 72, 90],
    buildings: [house(4, 2, 5), nb(11.5)], tip: 'Mind where it falls' },
  { w: 0, name: 'Barbecue Season', time: 45, stars: [50, 75, 92], tip: 'Gas goes boom',
    buildings: [house(2, 3, 3), B(10, ['x'])] },
  { w: 0, name: 'Six Swings', time: 60, hits: 6, stars: [50, 72, 90], tip: 'Only 6 swings!',
    buildings: [house(3, 4, 2)] },
  { w: 0, name: 'Row Houses', time: 55, stars: [50, 72, 90],
    buildings: [house(0, 2, 3), house(5, 2, 4), house(10, 2, 3)] },
  { w: 0, name: 'Between Fences', time: 55, stars: [50, 72, 88],
    buildings: [nb(-1), house(6, 3, 3), nb(15)] },
  { w: 0, name: 'Cul-de-sac', time: 65, stars: [50, 70, 88],
    buildings: [house(0, 3, 3), B(7.5, ['x']), house(10, 3, 4), house(18, 2, 2)] },

  // ---------------- District 2: Old Town ----------------
  { w: 1, name: 'Red Brick', time: 45, stars: [50, 72, 90], tip: 'Brick is tougher',
    buildings: [tower(3, 3, 3, 'b', { roof: 'gable', roofMat: 'b' })] },
  { w: 1, name: 'Corner Shop', time: 50, stars: [50, 72, 90],
    buildings: [tower(2, 3, 3, 'b'), nb(12)] },
  { w: 1, name: 'Chimney Stack', time: 50, stars: [50, 72, 88], tip: 'Topple the chimney',
    buildings: [B(2, ['B...', 'b...', 'bbbb', 'bbbb', 'bbbb'])] },
  { w: 1, name: 'Terrace', time: 60, stars: [50, 70, 88],
    buildings: [tower(0, 2, 4, 'b', { roof: 'gable' }), tower(5, 2, 5, 'b', { roof: 'gable' }), tower(10, 2, 4, 'b', { roof: 'gable' })] },
  { w: 1, name: 'Bakery Gas', time: 55, stars: [50, 72, 90],
    buildings: [B(2, ['bbb', 'bxb', 'bbb', 'bbb']), B(10, ['x']), nb(14)] },
  { w: 1, name: 'Eight Swings', time: 70, hits: 8, stars: [50, 70, 88], tip: 'Only 8 swings!',
    buildings: [tower(3, 4, 3, 'b')] },
  { w: 1, name: 'Narrow Lane', time: 60, stars: [50, 70, 86],
    buildings: [nb(-1, 2, 2), tower(6, 2, 6, 'b'), nb(12, 2, 2)] },
  { w: 1, name: 'Clock Tower', time: 60, stars: [50, 70, 86], tip: 'Bring down the clock',
    buildings: [B(2, ['..B..', '..b..', '..b..', '.bbb.', 'bbbbb', 'bbbbb'])] },
  { w: 1, name: 'Twin Chimneys', time: 60, stars: [50, 70, 86],
    buildings: [B(1, ['b...b', 'b...b', 'bbbbb', 'bbbbb', 'bbbbb']), nb(14.5)] },
  { w: 1, name: 'Market Square', time: 75, stars: [50, 68, 85],
    buildings: [tower(0, 2, 4, 'b'), B(5.5, ['x']), tower(8, 4, 4, 'b', { roof: 'gable' }), B(17, ['x']), tower(19, 2, 4, 'b')] },

  // ---------------- District 3: Harbor Yard ----------------
  { w: 2, name: 'Warehouse', time: 50, stars: [50, 72, 90], tip: 'Concrete is heavy',
    buildings: [tower(2, 5, 2, 'c')] },
  { w: 2, name: 'Steel Frame', time: 55, stars: [50, 70, 88], tip: 'Steel needs a big hit',
    buildings: [B(3, ['ssss', 'cccc', 'ssss', 'cccc'])] },
  { w: 2, name: 'Fuel Depot', time: 50, stars: [50, 72, 90],
    buildings: [B(1, ['xx', 'cc', 'cc', 'cc']), B(7, ['x', 'x']), B(10, ['cc', 'xx', 'cc', 'cc'])] },
  { w: 2, name: 'Grain Silo', time: 60, stars: [50, 70, 86],
    buildings: [tower(2, 2, 7, 'c'), tower(9, 3, 2, 'c')] },
  { w: 2, name: 'Dock Office', time: 60, stars: [50, 70, 86],
    buildings: [B(0, ['ggg', 'ccc', 'ccc', 'ccc']), B(9, ['s.s', 's.s', 'sss']), nb(17)] },
  { w: 2, name: 'Container Stack', time: 60, stars: [50, 70, 86],
    buildings: [B(1, ['s.s', 'sss', 'sss', 'sss']), B(9, ['x']), tower(11, 2, 4, 's')] },
  { w: 2, name: 'Ten Swings', time: 75, hits: 10, stars: [50, 68, 85], tip: 'Only 10 swings!',
    buildings: [B(2, ['cccc', 'cxxc', 'cccc', 'cccc'])] },
  { w: 2, name: 'Lighthouse Row', time: 60, stars: [50, 70, 86], tip: 'Knock out the lamp',
    buildings: [nb(-2), B(5, ['.G.', '.c.', '.c.', 'ccc', 'ccc', 'ccc']), nb(15)] },
  { w: 2, name: 'Refinery', time: 70, stars: [50, 68, 85],
    buildings: [B(0, ['s..s', 'ssss', 'xccx', 'cccc', 'cccc']), B(11, ['x']), tower(13, 2, 5, 'c')] },
  { w: 2, name: 'Shipyard', time: 80, stars: [50, 68, 84],
    buildings: [tower(0, 3, 5, 's'), B(7.5, ['x']), B(9.5, ['cccc', 'cxxc', 'cccc', 'cccc', 'cccc']), nb(21)] },

  // ---------------- District 4: Downtown ----------------
  { w: 3, name: 'Glass Box', hpK: 2.75, time: 45, stars: [60, 80, 92], tip: 'Glass shatters!',
    buildings: [B(3, ['ggg', 'ggg', 'ccc', 'ggg', 'csc', 'ggg', 'scs'])] },
  { w: 3, name: 'Office Block', time: 55, stars: [50, 70, 88],
    buildings: [B(2, ['gggg', 'gggg', 'gccg', 'gccg', 'cccc', 'cccc'])] },
  { w: 3, name: 'Glass Duo', hpK: 0.8, time: 60, stars: [60, 80, 92],
    buildings: [B(0, ['gg', 'gg', 'gg', 'cc', 'gg', 'gg', 'cc']), B(7, ['ggg', 'ggg', 'ccc', 'ggg', 'ccc']), nb(16.5)] },
  { w: 3, name: 'Penthouse', time: 60, stars: [50, 70, 86], tip: 'Take out the penthouse',
    buildings: [B(2, ['.BB.', 'gggg', 'gggg', 'cccc', 'gggg', 'cccc', 'gggg']), nb(14)] },
  { w: 3, name: 'Steel Spine', hpK: 1.6, time: 65, stars: [50, 68, 85],
    buildings: [B(3, ['gsg', 'gsg', 'gsg', 'gsg', 'gsg', 'gsg', 'csc'])] },
  { w: 3, name: 'Gas Station', time: 65, stars: [50, 70, 86],
    buildings: [tower(0, 3, 5, 'g'), B(7.5, ['xx']), B(12.5, ['ccc', 'gcg', 'gcg', 'ccc', 'ccc'])] },
  { w: 3, name: 'Hotel', hpK: 1.3, time: 70, stars: [50, 68, 85],
    buildings: [B(0, ['ccccc', 'ggggg', 'ggggg', 'ccccc', 'ggggg', 'ggggg', 'ccccc', 'ggggg'])] },
  { w: 3, name: 'Museum Next Door', time: 70, stars: [55, 66, 74],
    buildings: [tower(-2, 3, 3, 'b', { protect: true, skin: 'museum' }), B(6.5, ['gg', 'gg', 'cc', 'gg', 'gg', 'cc', 'gg', 'cc']), tower(13.5, 3, 3, 'b', { protect: true, skin: 'museum' })] },
  { w: 3, name: 'Twelve Swings', time: 80, hits: 12, stars: [60, 78, 90], tip: 'Only 12 swings!',
    buildings: [B(1, ['ggg.ggg', 'ggg.ggg', 'ccc.ccc', 'ggg.ggg', 'ggg.ggg', 'ccc.ccc'])] },
  { w: 3, name: 'The Big One', hpK: 1.25, time: 90, stars: [68, 78, 86],
    buildings: [B(0, ['..S..', '.ggg.', '.ggg.', 'ccccc', 'ggggg', 'ggggg', 'cscsc', 'ggggg', 'scccs']), B(13, ['x']), tower(15, 2, 5, 'g'), nb(22.5)] },
];

// Fills in bounds, crane height, props and targets from the building list.
export function prepLevel(L) {
  const lv = Object.assign({}, L);
  lv.buildings = L.buildings.map((b, i) => Object.assign({ style: (i * 2 + L.name.length) % 5 }, b));
  lv.props = lv.props || (WORLDS[lv.w] || WORLDS[0]).props;
  lv.skin = (WORLDS[lv.w] || WORLDS[0]).id;
  // later districts are built sturdier, so upgrades matter without trivialising contracts
  const wi = LEVELS.filter(x => x.w === lv.w).indexOf(L);
  const hpMul = ([1, 1.15, 1.5, 2.6][lv.w] || 1) * (1 + [0, 0, 0.02, 0.09][lv.w] * Math.max(0, wi)) * (L.hpK || 1);
  lv.buildings.forEach(b => { if (b.hpMul == null) b.hpMul = hpMul; if (b.protect && lv.w >= 2 && b.roof === 'gable') b.roof = null; });
  let minX = Infinity, maxX = -Infinity, topY = 0, tMin = Infinity, tMax = -Infinity, tTop = 0;
  for (const b of lv.buildings) {
    if (!b.skin) b.skin = lv.skin;
    const w = b.rows[0].length * TILE_W, h = b.rows.length * TILE_H + (b.roof === 'gable' ? 1.7 : 0);
    minX = Math.min(minX, b.x); maxX = Math.max(maxX, b.x + w); topY = Math.max(topY, h);
    if (!b.protect) { tMin = Math.min(tMin, b.x); tMax = Math.max(tMax, b.x + w); tTop = Math.max(tTop, h); }
  }
  lv.minX = Math.min(minX - 7, -6); lv.maxX = maxX + 7;
  lv.topY = tTop; lv.allTop = topY;
  lv.targetMinX = tMin; lv.targetMaxX = tMax;
  lv.jibY = Math.max(11, topY + 6.5);
  // start the ball just left of the site, unless a neighbour stands there
  const near = tMin - 1.9, clear = lv.buildings.every(b => b.x + b.rows[0].length * TILE_W < near - 1.4 || b.x > near + 1.4);
  lv.startX = clear ? near : lv.minX + 3;
  // hang the ball at the upper middle of the site so a plain sideways swing connects
  lv.startLen = L.startY ? lv.jibY - L.startY : Math.min(lv.jibY - 2.2, Math.max(6, lv.jibY - tTop * 0.55 - 0.9));
  lv.keepSigns = lv.buildings.map((b, bi) => [b, bi]).filter(([b]) => b.protect).map(([b, bi]) => ({ bi, x: b.x + b.rows[0].length * TILE_W / 2, y: b.rows.length * TILE_H + (b.roof === 'gable' ? 1.9 : 0.3) }));
  lv.targets = lv.buildings.reduce((n, b) => n + b.rows.join('').replace(/[^A-Z]/g, '').length, 0);
  return lv;
}

// Daily demolition: a contract generated from the date, the same for everyone that day.
export function dailyLevel(dateStr) {
  let s = 0; for (const c of dateStr) s = (s * 31 + c.charCodeAt(0)) >>> 0;
  const r = () => ((s = (s * 1103515245 + 12345) >>> 0) / 4294967296);
  const w = (r() * 4) | 0;
  const mats = [['w', 'w', 'w'], ['b', 'b', 'w'], ['c', 'c', 's'], ['g', 'g', 'c']][w];
  const buildings = [];
  let x = 0;
  const n = 2 + ((r() * 2) | 0);
  for (let i = 0; i < n; i++) {
    const cols = 2 + ((r() * 3) | 0), floors = 2 + ((r() * (w + 3)) | 0);
    const rows = [];
    for (let f = 0; f < floors; f++) { let row = ''; for (let c = 0; c < cols; c++) row += r() < 0.06 ? 'x' : mats[(r() * 3) | 0]; rows.push(row); }
    if (r() < 0.5) rows[0] = rows[0].toUpperCase().replace(/X/g, 'x');
    buildings.push(B(x, rows, { roof: w === 0 && r() < 0.7 ? 'gable' : undefined }));
    x += cols * TILE_W + 2 + r() * 3;
  }
  if (r() < 0.5) buildings.push(nb(x + 2));
  return { w, name: 'Daily Demolition', time: 60 + n * 10, stars: [50, 70, 88], buildings, daily: true, seed: s % 100000 };
}
