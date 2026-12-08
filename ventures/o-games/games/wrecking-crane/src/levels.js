// Hand-built contracts. Each building is drawn as rows of material letters, top row first:
// w wood, b brick, c concrete, g glass, s steel, x gas cylinder, . empty.
// protect: true marks a neighbour's building that must not be wrecked.
import { TILE_W, TILE_H } from './materials.js';

export const WORLDS = [
  { id: 'maple', name: 'Maple Street', sub: 'Suburbs', theme: 'day' },
  { id: 'old', name: 'Old Town', sub: 'Brick district', theme: 'golden' },
  { id: 'harbor', name: 'Harbor Yard', sub: 'Docks', theme: 'harbor' },
  { id: 'down', name: 'Downtown', sub: 'Skyline at night', theme: 'night' },
];

const fill = (n, s) => Array.from({ length: n }, () => s);
const B = (x, rows, o = {}) => Object.assign({ x, rows }, o);
const house = (x, w, f, o = {}) => B(x, fill(f, (o.mat || 'w').repeat(w)), Object.assign({ roof: 'gable' }, o));
const tower = (x, w, f, mat, o = {}) => B(x, fill(f, mat.repeat(w)), o);

export const LEVELS = [
  // ---------------- World 1: Maple Street (wood, gentle) ----------------
  { w: 0, name: 'First Swing', time: 40, stars: [50, 75, 95], tip: 'Move to swing',
    buildings: [house(4, 2, 1)] },
  { w: 0, name: 'Two Storeys', time: 40, stars: [50, 75, 95],
    buildings: [house(3, 3, 2)] },
  { w: 0, name: 'The Garage', time: 40, stars: [50, 75, 95],
    buildings: [house(2, 2, 2), B(6.5, ['ww', 'ww'], {})] },
  { w: 0, name: 'Mind the Neighbours', time: 45, stars: [50, 75, 95], tip: 'Spare the green house',
    buildings: [house(3, 3, 2), house(11, 2, 1, { protect: true, roofMat: 'w' })] },
  { w: 0, name: 'Tall Timber', time: 45, stars: [50, 75, 95],
    buildings: [house(4, 2, 4)] },
  { w: 0, name: 'Barbecue Season', time: 45, stars: [50, 75, 92], tip: 'Gas goes boom',
    buildings: [house(3, 3, 2), B(9.5, ['x'], {})] },
  { w: 0, name: 'Row Houses', time: 50, stars: [50, 75, 92],
    buildings: [house(1, 2, 2), house(5.5, 2, 3), house(10, 2, 2)] },
  { w: 0, name: 'Brick Chimney', time: 50, stars: [50, 72, 90],
    buildings: [B(3, ['..b', '..b', 'www', 'www'], { roof: null }), house(10.5, 2, 1, { protect: true })] },
  { w: 0, name: 'Between Fences', time: 50, stars: [50, 72, 90],
    buildings: [house(0, 2, 1, { protect: true }), house(5.5, 3, 3), house(13, 2, 1, { protect: true })] },
  { w: 0, name: 'Cul-de-sac', time: 60, stars: [50, 72, 90],
    buildings: [house(1, 3, 2), B(8, ['x'], {}), house(10, 3, 3), house(17, 2, 2)] },

  // ---------------- World 2: Old Town (brick, chimneys, tighter neighbours) ----------------
  { w: 1, name: 'Red Brick', time: 45, stars: [50, 75, 92], tip: 'Brick is tougher',
    buildings: [tower(3, 3, 3, 'b', { roof: 'gable', roofMat: 'b' })] },
  { w: 1, name: 'Corner Shop', time: 45, stars: [50, 75, 92],
    buildings: [B(2, ['bbb', 'bbb', 'www'], { roof: 'gable' }), house(10, 2, 1, { protect: true })] },
  { w: 1, name: 'Chimney Stack', time: 50, stars: [50, 72, 90],
    buildings: [B(2, ['b..', 'b..', 'bbb', 'bbb'], {}), B(9, ['.b', '.b', '.b', 'bb', 'bb'], {})] },
  { w: 1, name: 'Terrace', time: 55, stars: [50, 72, 90],
    buildings: [tower(1, 2, 3, 'b', { roof: 'gable' }), tower(5, 2, 4, 'b', { roof: 'gable' }), tower(9, 2, 3, 'b', { roof: 'gable' })] },
  { w: 1, name: 'Bakery Gas', time: 50, stars: [50, 75, 92],
    buildings: [B(2, ['bbb', 'bxb', 'bbb'], { roof: 'gable' }), B(10, ['x'], {}), house(13, 2, 1, { protect: true })] },
  { w: 1, name: 'Old Mill', time: 55, stars: [50, 72, 88],
    buildings: [B(3, ['.b.', '.b.', 'bbb', 'bwb', 'bbb'], {}), house(11, 2, 2, { protect: true })] },
  { w: 1, name: 'Narrow Lane', time: 55, stars: [50, 72, 88],
    buildings: [house(0, 2, 2, { protect: true }), tower(5, 2, 5, 'b', { roof: 'gable' }), house(10.5, 2, 2, { protect: true })] },
  { w: 1, name: 'Clock House', time: 60, stars: [50, 72, 88],
    buildings: [B(2, ['..b..', '..b..', '.bbb.', 'bbbbb', 'bbbbb'], {}), B(14, ['x', 'x'], {})] },
  { w: 1, name: 'Twin Chimneys', time: 60, stars: [50, 72, 88],
    buildings: [B(1, ['b...b', 'b...b', 'bbbbb', 'bwwwb', 'bbbbb'], {}), house(13.5, 2, 1, { protect: true })] },
  { w: 1, name: 'Market Square', time: 70, stars: [50, 70, 86],
    buildings: [tower(0, 2, 3, 'b', { roof: 'gable' }), B(5, ['x'], {}), B(7, ['bbb', 'bbb', 'bbb', 'bbb'], { roof: 'gable' }), B(14, ['x'], {}), tower(16, 2, 3, 'b', { roof: 'gable' })] },

  // ---------------- World 3: Harbor Yard (concrete, steel, gas) ----------------
  { w: 2, name: 'Warehouse', time: 50, stars: [50, 72, 90], tip: 'Concrete is heavy',
    buildings: [tower(2, 4, 2, 'c')] },
  { w: 2, name: 'Steel Frame', time: 50, stars: [50, 72, 88], tip: 'Steel needs a big hit',
    buildings: [B(3, ['sss', 'ccc', 'sss', 'ccc'], {})] },
  { w: 2, name: 'Fuel Depot', time: 50, stars: [50, 75, 92],
    buildings: [B(1, ['xx', 'cc', 'cc'], {}), B(7, ['x', 'x'], {}), B(10, ['cc', 'xx', 'cc'], {})] },
  { w: 2, name: 'Grain Silo', time: 55, stars: [50, 72, 88],
    buildings: [tower(2, 2, 6, 'c'), B(8, ['cc', 'cc'], {})] },
  { w: 2, name: 'Dock Office', time: 55, stars: [50, 72, 88],
    buildings: [B(1, ['ggg', 'ccc', 'ccc'], {}), B(9, ['s.s', 's.s', 'sss'], {}), house(16, 2, 1, { protect: true })] },
  { w: 2, name: 'Container Stack', time: 55, stars: [50, 72, 88],
    buildings: [B(2, ['s.s', 'sss', 'sss'], {}), B(9, ['x'], {}), B(11, ['ss', 'ss', 'ss'], {})] },
  { w: 2, name: 'Pump House', time: 60, stars: [50, 72, 88],
    buildings: [B(1, ['c..', 'cxc', 'ccc', 'cxc', 'ccc'], {}), B(9, ['x'], {}), tower(11, 2, 3, 'c')] },
  { w: 2, name: 'Lighthouse Row', time: 60, stars: [50, 70, 86],
    buildings: [house(0, 2, 1, { protect: true }), B(5, ['.g.', '.c.', '.c.', 'ccc', 'ccc', 'ccc'], {}), house(12, 2, 1, { protect: true })] },
  { w: 2, name: 'Refinery', time: 65, stars: [50, 70, 86],
    buildings: [B(0, ['s..s', 'ssss', 'xccx', 'cccc'], {}), B(10, ['x', 'x', 'x'], {}), B(12, ['cc', 'cc', 'cc', 'cc'], {})] },
  { w: 2, name: 'Shipyard', time: 70, stars: [50, 70, 85],
    buildings: [B(0, ['sss', 'sss', 'sss', 'sss', 'sss'], {}), B(7.5, ['x'], {}), B(9.5, ['cccc', 'cxxc', 'cccc', 'cccc'], {}), house(19, 2, 1, { protect: true })] },

  // ---------------- World 4: Downtown (glass towers at night) ----------------
  { w: 3, name: 'Glass Box', time: 50, stars: [50, 75, 92], tip: 'Glass shatters!',
    buildings: [tower(3, 3, 4, 'g')] },
  { w: 3, name: 'Office Block', time: 55, stars: [50, 72, 90],
    buildings: [B(2, ['ggg', 'ggg', 'gcg', 'gcg', 'ccc'], {})] },
  { w: 3, name: 'Twin Towers', time: 60, stars: [50, 72, 88],
    buildings: [tower(1, 2, 6, 'g'), tower(8, 2, 6, 'g')] },
  { w: 3, name: 'Penthouse', time: 60, stars: [50, 72, 88],
    buildings: [B(2, ['.bb.', 'gggg', 'gggg', 'cccc', 'gggg', 'cccc'], {}), house(13, 2, 1, { protect: true })] },
  { w: 3, name: 'Steel Spine', time: 60, stars: [50, 70, 86],
    buildings: [B(3, ['gsg', 'gsg', 'gsg', 'gsg', 'gsg', 'csc'], {})] },
  { w: 3, name: 'Gas Station', time: 60, stars: [50, 72, 88],
    buildings: [B(1, ['ggg', 'ggg', 'ggg', 'ggg'], {}), B(8, ['xx'], {}), B(12, ['ccc', 'gcg', 'gcg', 'ccc'], {})] },
  { w: 3, name: 'Hotel', time: 65, stars: [50, 70, 86],
    buildings: [B(0, ['ccccc', 'ggggg', 'ggggg', 'ccccc', 'ggggg', 'ggggg', 'ccccc'], {})] },
  { w: 3, name: 'Museum Next Door', time: 65, stars: [50, 70, 86],
    buildings: [tower(0, 3, 3, 'b', { protect: true }), B(7.5, ['gg', 'gg', 'cc', 'gg', 'gg', 'cc', 'gg'], {}), tower(13, 3, 2, 'b', { protect: true })] },
  { w: 3, name: 'Twin Plaza', time: 70, stars: [50, 70, 85],
    buildings: [B(0, ['ggg.ggg', 'ggg.ggg', 'ccc.ccc', 'ggg.ggg', 'ggg.ggg', 'ccc.ccc'], {})] },
  { w: 3, name: 'The Big One', time: 80, stars: [50, 68, 84],
    buildings: [B(0, ['..s..', '.ggg.', '.ggg.', 'ccccc', 'ggggg', 'ggggg', 'ccccc', 'gxgxg', 'ccccc'], {}), B(13, ['x'], {}), tower(15, 2, 4, 'g')] },
];

// Fills in bounds, crane height and targets from the building list.
export function prepLevel(L) {
  const lv = Object.assign({}, L);
  lv.buildings = L.buildings.map((b, i) => Object.assign({ style: (i * 2 + L.name.length) % 5 }, b));
  let minX = Infinity, maxX = -Infinity, topY = 0, tMin = Infinity, tMax = -Infinity, tTop = 0;
  for (const b of L.buildings) {
    const w = b.rows[0].length * TILE_W, h = b.rows.length * TILE_H + (b.roof === 'gable' ? 1.7 : 0);
    minX = Math.min(minX, b.x); maxX = Math.max(maxX, b.x + w); topY = Math.max(topY, h);
    if (!b.protect) { tMin = Math.min(tMin, b.x); tMax = Math.max(tMax, b.x + w); tTop = Math.max(tTop, h); }
  }
  lv.minX = Math.min(minX - 7, -6); lv.maxX = maxX + 7;
  lv.topY = tTop; lv.allTop = topY;
  lv.targetMinX = tMin; lv.targetMaxX = tMax;
  lv.jibY = Math.max(11, topY + 6.5);
  lv.startX = lv.minX + 3;
  lv.startLen = Math.min(lv.jibY - 3, 6);
  return lv;
}
