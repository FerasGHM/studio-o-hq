// Districts and call-outs. A building is a stack of 3 m floors; each floor lists its rooms (widths in m),
// windows (L = facade facing the truck, R = far side), furniture and hazards (at = metres from the left wall),
// and cats. fires = where it starts: building, floor, metres from the left wall.
export const WORLDS = [
  { id: 'maple', name: 'Maple Lane', sub: 'Suburbs at dusk', theme: 'dusk' },
  { id: 'old', name: 'Old Town', sub: 'Shops and flats', theme: 'evening' },
  { id: 'dock', name: 'Dockside', sub: 'Warehouses at night', theme: 'dock' },
  { id: 'sky', name: 'Skyline', sub: 'High-rises at night', theme: 'night' },
];

// furniture presets: w, h in metres; fuel and value
const F = {
  sofa: { w: 2, h: 1, fuel: 1.6, val: 3 }, bed: { w: 2, h: 0.5, fuel: 1.6, val: 3 }, shelf: { w: 1, h: 2, fuel: 1.8, val: 3 },
  table: { w: 1.5, h: 1, fuel: 1.2, val: 2 }, tv: { w: 1, h: 1, fuel: 1, val: 4 }, fridge: { w: 1, h: 2, fuel: 0.6, val: 3 },
  desk: { w: 1.5, h: 1, fuel: 1.3, val: 3 }, crate: { w: 1, h: 1, fuel: 1.8, val: 1.5 }, pallets: { w: 1.5, h: 1.5, fuel: 2.2, val: 1.5 },
  rack: { w: 1, h: 2, fuel: 1.5, val: 2 }, plant: { w: 0.5, h: 1, fuel: 0.8, val: 1 }, curtain: { w: 0.5, h: 2, fuel: 1.1, val: 1, ign: 0.32 },
  counter: { w: 2, h: 1, fuel: 1.1, val: 3 }, piano: { w: 1.5, h: 1, fuel: 1.6, val: 6 }, boxes: { w: 1, h: 1.5, fuel: 1.7, val: 1 },
  gas: { w: 0.5, h: 1 }, oil: { w: 1, h: 1.5 },
};
const it = (k, at, o) => Object.assign({ k, at }, F[k], o || {});
// floor helper: rooms, windows, items, cats
const fl = (rooms, items = [], cats = [], o = {}) => Object.assign({ rooms, win: o.win || ['L', 'R'], items, cats }, o);
const B = (x, spec) => Object.assign({ x, mat: 'wood', roof: 'gable' }, spec);
const fire = (b, f, at) => ({ b, f, at });

// ---- a few house templates (width 8-10 m)
const cottage = (x, o = {}) => B(x, Object.assign({ w: 8, floors: [fl([4, 4], [it('sofa', 0.8), it('tv', 3), it('table', 5), it('shelf', 6.8)], o.cats0 || [])] }, o));
const twoUp = (x, o = {}) => B(x, Object.assign({
  w: 9, floors: [
    fl([4.5, 4.5], [it('sofa', 0.8), it('plant', 3.3), it('counter', 5), it('fridge', 7.5)], o.cats0 || []),
    fl([4, 5], [it('bed', 0.8), it('curtain', 0.5), it('shelf', 3), it('bed', 5.2), it('desk', 7.2)], o.cats1 || []),
  ],
}, o));

export const LEVELS = [
  // ---------------- Maple Lane: learn the stream, the windows and the cats
  { w: 0, name: 'Kitchen Fire', limit: 70, stars: [40, 70, 88], tip: 'Save the cat upstairs!',
    buildings: [twoUp(12, { cats1: [6.8], floors: [
      fl([4.5, 4.5], [it('counter', 0.6), it('table', 3), it('sofa', 5.2), it('shelf', 7.6)], [], { open: true }), /* tutorial: the kitchen windows are open, so the first jet goes straight in */
      fl([4, 5], [it('bed', 0.8), it('shelf', 3), it('bed', 5.2)], [6.8]),
    ] })], fires: [fire(0, 0, 1.5)] },
  { w: 0, name: 'Whiskers', limit: 70, stars: [40, 68, 86], tip: 'Get the cat out!',
    buildings: [cottage(12, { cats0: [6.5] })], fires: [fire(0, 0, 2)] },
  { w: 0, name: 'Upstairs', limit: 65, stars: [40, 66, 85],
    buildings: [twoUp(12, { cats1: [7] })], fires: [fire(0, 1, 2)] },
  { w: 0, name: 'Back Bedroom', limit: 65, stars: [40, 64, 84], tip: 'Aim through the doorway',
    buildings: [twoUp(12, { cats0: [7.5] })], fires: [fire(0, 1, 6.5), fire(0, 0, 6)] },
  { w: 0, name: 'Garage Sale', limit: 62, stars: [38, 62, 82],
    buildings: [B(12, { w: 10, floors: [fl([5, 5], [it('boxes', 1), it('boxes', 2.2), it('table', 3.4), it('sofa', 5.8), it('shelf', 8.5)], [8], { win: ['L'] })] })], fires: [fire(0, 0, 2), fire(0, 0, 8.5)] },
  { w: 0, name: 'Twin Cats', limit: 62, stars: [38, 62, 82],
    buildings: [twoUp(12, { cats0: [8], cats1: [4] })], fires: [fire(0, 0, 3), fire(0, 1, 7)] },
  { w: 0, name: 'Attic', limit: 60, stars: [36, 60, 80],
    buildings: [B(12, { w: 9, floors: [fl([4.5, 4.5], [it('sofa', 1), it('shelf', 5), it('table', 6.8)]), fl([9], [it('boxes', 1), it('boxes', 2.2), it('bed', 5), it('crate', 7.5)], [6])] })], fires: [fire(0, 1, 2), fire(0, 0, 7)] },
  { w: 0, name: 'Curtains', limit: 60, stars: [36, 60, 80], tip: 'Curtains catch fast',
    buildings: [twoUp(12, { cats1: [8], floors: [
      fl([3, 3, 3], [it('curtain', 0.5), it('sofa', 1), it('curtain', 3.5), it('piano', 4.5), it('table', 7)], []),
      fl([4.5, 4.5], [it('curtain', 0.5), it('bed', 1), it('curtain', 4.8), it('bed', 5.5), it('shelf', 8)], [8]),
    ] })], fires: [fire(0, 0, 7.5)] },
  { w: 0, name: 'Next Door', limit: 58, stars: [35, 58, 78], tip: 'Stop it spreading',
    buildings: [cottage(11, { cats0: [6] }), twoUp(19.5, { cats1: [5] })], fires: [fire(1, 0, 1.5)] },
  { w: 0, name: 'Cul-de-sac', limit: 55, stars: [35, 56, 76],
    buildings: [twoUp(11, { cats0: [7] }), twoUp(20.5, { cats1: [3] })], fires: [fire(0, 1, 6), fire(1, 0, 4)] },

  // ---------------- Old Town: brick, sealed rooms, gas
  { w: 1, name: 'Bakery', limit: 60, stars: [36, 60, 80], tip: 'Cool the gas bottle!',
    buildings: [B(12, { w: 10, mat: 'brick', roof: 'flat', floors: [fl([6, 4], [it('counter', 1), it('table', 3.5), it('gas', 7), it('shelf', 8.6)], [], { win: ['L'] }), fl([5, 5], [it('bed', 1), it('shelf', 4), it('sofa', 6)], [8])] })], fires: [fire(0, 0, 8), fire(0, 1, 2)] },
  { w: 1, name: 'Sealed Flat', limit: 60, stars: [36, 58, 78], tip: 'Smoky rooms flash when opened',
    buildings: [B(12, { w: 10, mat: 'brick', roof: 'flat', floors: [fl([5, 5], [it('sofa', 1), it('table', 6), it('shelf', 8.5)], [3]), fl([10], [it('bed', 2), it('desk', 5), it('shelf', 8)], [], { win: ['L'] })] })], fires: [fire(0, 0, 8), fire(0, 1, 5)] },
  { w: 1, name: 'Bookshop', limit: 58, stars: [35, 58, 78],
    buildings: [B(12, { w: 10, mat: 'brick', roof: 'flat', floors: [fl([10], [it('shelf', 1), it('shelf', 2.2), it('shelf', 3.4), it('table', 5), it('shelf', 7), it('shelf', 8.4)], [9]), fl([5, 5], [it('bed', 1), it('sofa', 6)], [4])] })], fires: [fire(0, 1, 7), fire(0, 0, 3)] },
  { w: 1, name: 'Corner Cafe', limit: 58, stars: [35, 58, 78],
    buildings: [B(12, { w: 11, mat: 'brick', roof: 'flat', floors: [fl([7, 4], [it('table', 1), it('table', 3), it('counter', 5), it('gas', 8), it('fridge', 9.5)]), fl([5.5, 5.5], [it('sofa', 1), it('tv', 4), it('bed', 6.5)], [9]), fl([11], [it('boxes', 2), it('crate', 5), it('boxes', 8)], [], { win: ['L'] })] })], fires: [fire(0, 0, 6), fire(0, 2, 7)] },
  { w: 1, name: 'Three Floors', limit: 56, stars: [34, 56, 76],
    buildings: [B(12, { w: 9, mat: 'brick', roof: 'gable', floors: [fl([4.5, 4.5], [it('counter', 1), it('gas', 6), it('table', 7)]), fl([4.5, 4.5], [it('sofa', 1), it('shelf', 5)], [7.5]), fl([9], [it('bed', 2), it('curtain', 0.5), it('desk', 6)], [3])] })], fires: [fire(0, 0, 7.5), fire(0, 2, 7)] },
  { w: 1, name: 'Tailor', limit: 56, stars: [34, 56, 76],
    buildings: [B(12, { w: 10, mat: 'brick', roof: 'flat', floors: [fl([10], [it('rack', 1), it('rack', 2.2), it('rack', 3.4), it('counter', 6), it('curtain', 9)], [8]), fl([10], [it('boxes', 1), it('boxes', 2.2), it('desk', 5)], [], { win: ['L'] }), fl([5, 5], [it('bed', 1), it('sofa', 6)], [3])] })], fires: [fire(0, 0, 2), fire(0, 1, 6)] },
  { w: 1, name: 'Row Houses', limit: 55, stars: [34, 55, 75],
    buildings: [B(11, { w: 8, mat: 'brick', floors: [fl([4, 4], [it('sofa', 1), it('gas', 5.5)]), fl([8], [it('bed', 2), it('shelf', 6)], [5])] }), B(19, { w: 8, mat: 'brick', floors: [fl([4, 4], [it('table', 1), it('counter', 5)], [2]), fl([8], [it('bed', 3), it('desk', 6)])] })], fires: [fire(0, 0, 6), fire(1, 1, 5)] },
  { w: 1, name: 'Market Day', limit: 55, stars: [33, 55, 75],
    buildings: [B(12, { w: 12, mat: 'brick', roof: 'flat', floors: [fl([4, 4, 4], [it('crate', 0.8), it('crate', 2), it('gas', 3.3), it('counter', 5), it('gas', 9), it('crate', 10.5)], [6.5]), fl([6, 6], [it('sofa', 1), it('table', 4), it('bed', 7.5)], [10])] })], fires: [fire(0, 1, 2), fire(0, 0, 1.5), fire(0, 1, 11)] },
  { w: 1, name: 'Theatre', limit: 54, stars: [33, 54, 74],
    buildings: [B(12, { w: 12, mat: 'brick', roof: 'gable', floors: [fl([12], [it('curtain', 0.6), it('piano', 2), it('table', 5), it('sofa', 7), it('curtain', 11)], [9]), fl([6, 6], [it('rack', 1), it('rack', 2.2), it('desk', 7)], [3], { win: ['L', 'R'] }), fl([12], [it('boxes', 2), it('boxes', 6), it('boxes', 9)], [], { win: ['L'] })] })], fires: [fire(0, 0, 6), fire(0, 2, 5)] },
  { w: 1, name: 'Old Town Hall', limit: 52, stars: [32, 52, 72],
    buildings: [B(11, { w: 12, mat: 'brick', roof: 'gable', floors: [fl([4, 4, 4], [it('desk', 1), it('gas', 5), it('shelf', 6.5), it('desk', 9)], [11]), fl([6, 6], [it('shelf', 1), it('shelf', 2.2), it('table', 7)], [4], { win: ['L'] }), fl([12], [it('boxes', 1), it('boxes', 5), it('piano', 8)], [10])] })], fires: [fire(0, 0, 2), fire(0, 1, 9)] },

  // ---------------- Dockside: oil, big open floors, foam
  { w: 2, name: 'Net Shed', limit: 58, stars: [35, 58, 78], tip: 'Water spatters oil. Use foam!', nozzles: ['jet', 'foam'],
    buildings: [B(12, { w: 12, floors: [fl([12], [it('crate', 1), it('oil', 3), it('crate', 6), it('pallets', 8), it('crate', 10.5)], [10.5], { win: ['L'] })], roof: 'gable' })], fires: [fire(0, 0, 3.5)] },
  { w: 2, name: 'Fish Market', limit: 56, stars: [34, 56, 76], nozzles: ['jet', 'foam'],
    buildings: [B(12, { w: 14, mat: 'brick', roof: 'flat', floors: [fl([7, 7], [it('counter', 1), it('fridge', 3.5), it('oil', 5), it('crate', 8), it('crate', 9.2), it('counter', 11)], [12.5]), fl([14], [it('boxes', 2), it('desk', 6), it('boxes', 10)], [4])] })], fires: [fire(0, 0, 5.5)] },
  { w: 2, name: 'Rope Works', limit: 55, stars: [34, 55, 75], nozzles: ['jet', 'foam'],
    buildings: [B(12, { w: 14, floors: [fl([14], [it('pallets', 1), it('pallets', 3), it('oil', 6), it('pallets', 9), it('rack', 12)], [12.5]), fl([7, 7], [it('crate', 1), it('desk', 8), it('rack', 12)], [3])] })], fires: [fire(0, 0, 2), fire(0, 1, 11)] },
  { w: 2, name: 'Boat Yard', limit: 55, stars: [33, 55, 75], nozzles: ['jet', 'foam'],
    buildings: [B(12, { w: 15, mat: 'concrete', roof: 'flat', floors: [fl([15], [it('oil', 1), it('crate', 3), it('pallets', 5), it('oil', 8), it('crate', 11), it('gas', 13)], [14]), fl([7.5, 7.5], [it('desk', 1), it('shelf', 4), it('sofa', 9)], [6])] })], fires: [fire(0, 0, 8.5)] },
  { w: 2, name: 'Cold Store', limit: 54, stars: [33, 54, 74], nozzles: ['jet', 'foam'],
    buildings: [B(12, { w: 14, mat: 'concrete', roof: 'flat', floors: [fl([7, 7], [it('fridge', 1), it('fridge', 2.2), it('crate', 4), it('oil', 8), it('rack', 11)], [6]), fl([14], [it('boxes', 1), it('boxes', 4), it('boxes', 7), it('boxes', 10)], [12], { win: ['L'] }), fl([7, 7], [it('desk', 2), it('sofa', 8)], [3], { win: ['L'] })] })], fires: [fire(0, 0, 8.5), fire(0, 2, 8), fire(0, 1, 4)] },
  { w: 2, name: 'Twin Sheds', limit: 54, stars: [32, 54, 74], nozzles: ['jet', 'foam'],
    buildings: [B(11, { w: 9, floors: [fl([9], [it('crate', 1), it('oil', 3), it('pallets', 6)], [7.5])] }), B(21.5, { w: 9, floors: [fl([9], [it('pallets', 1), it('oil', 4), it('crate', 7)], [2]), fl([9], [it('boxes', 2), it('rack', 6)], [4])] })], fires: [fire(0, 0, 3.5), fire(1, 0, 4.5)] },
  { w: 2, name: 'Paint Store', limit: 52, stars: [32, 52, 72], nozzles: ['jet', 'foam'],
    buildings: [B(12, { w: 14, mat: 'brick', roof: 'flat', floors: [fl([14], [it('oil', 1), it('oil', 2.5), it('rack', 4.5), it('gas', 6), it('rack', 8), it('oil', 11)], [13]), fl([7, 7], [it('desk', 1), it('shelf', 4), it('gas', 9), it('sofa', 11)], [6]), fl([14], [it('boxes', 3), it('boxes', 9)], [], { win: ['L'] })] })], fires: [fire(0, 1, 9), fire(0, 0, 4.5)] },
  { w: 2, name: 'Harbour Office', limit: 52, stars: [32, 52, 72], nozzles: ['jet', 'foam'],
    buildings: [B(12, { w: 12, mat: 'concrete', roof: 'flat', floors: [fl([6, 6], [it('crate', 1), it('oil', 3.5), it('pallets', 8)], [10.5]), fl([4, 4, 4], [it('desk', 0.8), it('shelf', 2.6), it('desk', 4.8), it('desk', 9)], [6]), fl([6, 6], [it('sofa', 1), it('table', 4), it('bed', 8)], [10], { win: ['L'] }), fl([12], [it('boxes', 2), it('boxes', 7)], [], { win: ['L'] })] })], fires: [fire(0, 0, 4), fire(0, 2, 8), fire(0, 3, 7)] },
  { w: 2, name: 'Fuel Depot', limit: 50, stars: [30, 50, 70], nozzles: ['jet', 'foam'],
    buildings: [B(12, { w: 16, mat: 'concrete', roof: 'flat', floors: [fl([8, 8], [it('oil', 1), it('oil', 2.4), it('gas', 4), it('oil', 5.5), it('crate', 9), it('oil', 11), it('gas', 13), it('oil', 14.5)], [7]), fl([16], [it('desk', 2), it('rack', 6), it('boxes', 10), it('desk', 13)], [14])] })], fires: [fire(0, 0, 2), fire(0, 0, 12)] },
  { w: 2, name: 'Lighthouse Inn', limit: 50, stars: [30, 50, 70], nozzles: ['jet', 'foam'],
    buildings: [B(11, { w: 10, floors: [fl([5, 5], [it('counter', 1), it('oil', 3.5), it('table', 6), it('table', 8)], [9]), fl([5, 5], [it('bed', 1), it('curtain', 0.5), it('bed', 6)], [3]), fl([10], [it('boxes', 2), it('bed', 6)], [8], { win: ['L'] })] }), B(22.5, { w: 8, floors: [fl([8], [it('crate', 1), it('oil', 3), it('pallets', 5)], [6.5])] })], fires: [fire(0, 0, 3.5)] },

  // ---------------- Skyline: tall, wind, fog
  { w: 3, name: 'Night Shift', limit: 56, stars: [34, 56, 76], tip: 'Fog cools a whole room', nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(12, { w: 10, mat: 'concrete', roof: 'flat', floors: [fl([5, 5], [it('desk', 1), it('desk', 6)]), fl([5, 5], [it('desk', 1), it('shelf', 3.5), it('desk', 6.5)], [8.5]), fl([10], [it('desk', 2), it('desk', 5), it('shelf', 8)], [3]), fl([5, 5], [it('sofa', 1), it('table', 7)], [8])] })], fires: [fire(0, 2, 5), fire(0, 1, 2)] },
  { w: 3, name: 'Penthouse', limit: 55, stars: [33, 55, 75], nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(12, { w: 10, mat: 'concrete', roof: 'flat', floors: [fl([10], [it('counter', 2)]), fl([5, 5], [it('desk', 1), it('desk', 6)]), fl([5, 5], [it('desk', 1), it('desk', 6)], [8]), fl([5, 5], [it('desk', 1), it('shelf', 7)]), fl([10], [it('piano', 1), it('sofa', 4), it('curtain', 9.3), it('tv', 7)], [8.5])] })], fires: [fire(0, 4, 5), fire(0, 2, 2), fire(0, 1, 7)] },
  { w: 3, name: 'Windy Corner', limit: 54, stars: [33, 54, 74], wind: 2.2, tip: 'Wind bends the stream', nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(12, { w: 10, mat: 'concrete', roof: 'flat', floors: [fl([5, 5], [it('counter', 1), it('gas', 7)]), fl([5, 5], [it('desk', 1), it('desk', 6)], [8]), fl([5, 5], [it('desk', 1), it('shelf', 7)], [2]), fl([10], [it('sofa', 2), it('curtain', 9.3), it('bed', 6)], [8])] })], fires: [fire(0, 0, 7.5), fire(0, 3, 3)] },
  { w: 3, name: 'Server Room', limit: 54, stars: [32, 54, 74], nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(12, { w: 12, mat: 'concrete', roof: 'flat', floors: [fl([6, 6], [it('desk', 1), it('desk', 7)]), fl([12], [it('rack', 1), it('rack', 2.2), it('rack', 3.4), it('rack', 4.6), it('rack', 6), it('rack', 7.2), it('rack', 8.4)], [10.5], { win: ['L'] }), fl([6, 6], [it('desk', 1), it('sofa', 7)], [3]), fl([4, 4, 4], [it('desk', 1), it('desk', 5), it('desk', 9)], [10])] })], fires: [fire(0, 3, 6), fire(0, 1, 4), fire(0, 2, 8)] },
  { w: 3, name: 'Hotel', limit: 52, stars: [32, 52, 72], nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(12, { w: 12, mat: 'concrete', roof: 'flat', floors: [fl([12], [it('counter', 2), it('sofa', 6), it('plant', 10)]), fl([6, 6], [it('bed', 1), it('bed', 7)], [4]), fl([6, 6], [it('bed', 1), it('curtain', 0.5), it('bed', 7)], [10]), fl([6, 6], [it('bed', 1), it('bed', 7)], [3]), fl([6, 6], [it('bed', 1), it('bed', 7)], [9])] })], fires: [fire(0, 2, 7), fire(0, 1, 9), fire(0, 3, 2)] },
  { w: 3, name: 'Gusty Tower', limit: 52, stars: [31, 52, 72], wind: -2.4, nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(12, { w: 10, mat: 'concrete', roof: 'flat', floors: [fl([5, 5], [it('counter', 1), it('gas', 8)]), fl([5, 5], [it('desk', 1), it('desk', 6)], [8]), fl([5, 5], [it('desk', 1), it('desk', 6)]), fl([5, 5], [it('sofa', 1), it('bed', 6)], [3]), fl([10], [it('boxes', 2), it('boxes', 6)], [8], { win: ['L'] })] })], fires: [fire(0, 0, 8), fire(0, 3, 7)] },
  { w: 3, name: 'Office Block', limit: 50, stars: [30, 50, 70], nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(12, { w: 14, mat: 'concrete', roof: 'flat', floors: [fl([7, 7], [it('desk', 1), it('desk', 3), it('desk', 8), it('desk', 10)]), fl([7, 7], [it('desk', 1), it('shelf', 4), it('desk', 9)], [12]), fl([14], [it('desk', 1), it('desk', 3), it('desk', 6), it('desk', 9), it('desk', 11)], [5], { win: ['L'] }), fl([7, 7], [it('rack', 1), it('rack', 2.2), it('desk', 9)], [12], { win: ['L'] }), fl([7, 7], [it('sofa', 1), it('piano', 9)], [4])] })], fires: [fire(0, 0, 9), fire(0, 3, 2), fire(0, 4, 10)] },
  { w: 3, name: 'Restaurant Row', limit: 50, stars: [30, 50, 70], wind: 1.6, nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(11, { w: 10, mat: 'brick', roof: 'flat', floors: [fl([6, 4], [it('table', 1), it('counter', 4), it('gas', 7), it('oil', 8.3)], [3]), fl([5, 5], [it('bed', 1), it('sofa', 6)], [8]), fl([10], [it('boxes', 3), it('desk', 7)], [5])] }), B(22.5, { w: 9, mat: 'concrete', roof: 'flat', floors: [fl([9], [it('table', 1), it('oil', 4), it('counter', 6)], [8]), fl([9], [it('bed', 2), it('desk', 6)], [3]), fl([9], [it('sofa', 2), it('tv', 6)]), fl([9], [it('bed', 2)], [7])] })], fires: [fire(0, 0, 8), fire(1, 2, 4)] },
  { w: 3, name: 'Sky Lobby', limit: 48, stars: [30, 48, 68], nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(12, { w: 12, mat: 'concrete', roof: 'flat', floors: [fl([12], [it('counter', 2), it('plant', 6), it('sofa', 8)]), fl([6, 6], [it('desk', 1), it('desk', 7)], [10]), fl([6, 6], [it('desk', 1), it('desk', 7)]), fl([12], [it('piano', 2), it('sofa', 5), it('table', 8), it('curtain', 11.3)], [9], { win: ['L'] }), fl([6, 6], [it('bed', 1), it('bed', 7)], [3], { win: ['L'] }), fl([6, 6], [it('bed', 1), it('desk', 7)], [10])] })], fires: [fire(0, 3, 5), fire(0, 1, 9), fire(0, 5, 2)] },
  { w: 3, name: 'The Big Blaze', limit: 46, stars: [28, 46, 66], wind: -1.8, nozzles: ['jet', 'foam', 'fog'],
    buildings: [B(12, { w: 14, mat: 'concrete', roof: 'flat', floors: [fl([7, 7], [it('counter', 1), it('gas', 5), it('oil', 9), it('rack', 12)], [3]), fl([7, 7], [it('desk', 1), it('desk', 4), it('desk', 9)], [12]), fl([14], [it('rack', 1), it('rack', 2.2), it('rack', 3.4), it('desk', 7), it('desk', 10)], [5], { win: ['L'] }), fl([7, 7], [it('bed', 1), it('sofa', 8)], [11]), fl([7, 7], [it('desk', 1), it('gas', 6), it('desk', 9)], [3]), fl([14], [it('piano', 2), it('sofa', 6), it('curtain', 13.3), it('tv', 10)], [9])] })], fires: [fire(0, 0, 9.5), fire(0, 2, 4), fire(0, 5, 11)] },
];

// Fills in bounds and truck position.
export const GAP = 11.5, TRUCK_OFF = 7;
// per-call-out [heat, 3-star %] from tools/calibrate.mjs
const CALIB = { 0: [0.6, 88, 1], 1: [3.3, 61, 1], 2: [4.997, 77, 1], 3: [2.45, 71, 1], 4: [0.545, 60, 1], 5: [1.793, 78, 1], 6: [3.251, 65, 1], 7: [0.903, 82, 1], 8: [2.652, 64, 1, 2], 9: [1.793, 69, 1], 10: [2.7, 69, 1, -3], 11: [4.382, 67, 1, -4], 12: [1.6, 62, 1], 13: [4.333, 57, 1], 14: [3.357, 59, 1], 15: [5.442, 66, 1, 3], 16: [2.75, 67, 1, 3], 17: [0.69, 78, 1, -3], 18: [0.72, 74, 1], 19: [4.854, 70, 0.75, 2], 20: [0.927, 91, 1, -3], 21: [1.323, 65, 1, 4], 22: [1.616, 62, 1], 23: [3.345, 70, 1], 24: [0.741, 62, 1], 25: [0.414, 64, 1], 26: [0.569, 68, 1, 8], 27: [6.325, 61, 1, 15], 28: [1.728, 72, 1], 29: [0.575, 68, 1, 4], 30: [7.899, 64, 1, 3], 31: [1.95, 65, 1, 2], 32: [3.0, 64, 0.75, 1], 33: [1.025, 68, 0.7, 2], 34: [2.4, 74, 1, 1], 35: [2.581, 69, 1, 1], 36: [0.75, 63, 0.75, 1], 37: [1.283, 73, 1, 3], 38: [1.216, 63, 0.75, 1], 39: [0.749, 59, 1, 3] };
export function prepLevel(L, idx) {
  const lv = JSON.parse(JSON.stringify(L));
  lv.wind = lv.wind || 0;
  lv.nozzles = lv.nozzles || ['jet'];
  // the fire's head start before the truck pulls up (seconds); grows through each district
  const li = idx ?? (L.baseIdx ?? LEVELS.indexOf(L)), wi = li % 10;
  if (lv.pre == null) lv.pre = li < 0 ? 4 : 1.5 + wi * 0.35 + L.w * 0.8;
  // loss limit (% of the property that may burn) tightens through the campaign; stars sit between it and a clean save
  // heat: per call-out calibration from tools/calibrate.mjs (scales the fire's head start and its spread)
  const hk = L.heat ?? (CALIB[li] || [1])[0];
  if (lv.catK == null) lv.catK = (CALIB[li] || [])[2] || 1;
  if (lv.preCells == null) lv.preCells = li < 0 ? 50 : Math.round((26 + wi * 3.5 + L.w * 10) * hk);
  if (lv.fireK == null) lv.fireK = (1 + L.w * 0.18 + wi * 0.025) * (0.6 + 0.4 * hk);
  if (lv.lossK == null) { const lim = Math.round(44 - L.w * 3.0 - wi * 0.5) - (L.w === 2 ? 2 : 0) /* harbour: campaign gear made it soft */ + ((CALIB[li] || [])[3] || 0) /* 4th CALIB entry: per-call-out loss-line easing */; lv.limit = lim; lv.stars = [100 - lim, Math.round(100 - lim * 0.6), Math.round(100 - lim * 0.38)]; const s3 = L.s3 ?? (CALIB[li] || [])[1]; if (s3) { lv.stars[2] = Math.max(lv.stars[0] + 9, Math.min(lv.stars[2], s3)); lv.stars[1] = Math.round((lv.stars[0] + lv.stars[2]) / 2); } }
  // space buildings so the truck can park in the gap in front of each one (truck + ladder need ~11 m)
  for (let i = 1; i < lv.buildings.length; i++) { const p = lv.buildings[i - 1], b = lv.buildings[i]; const need = p.x + p.w + GAP; if (b.x < need) { const d = need - b.x; for (let j = i; j < lv.buildings.length; j++) lv.buildings[j].x += d; } }
  let maxX = -Infinity, topY = 0;
  for (const b of lv.buildings) {
    maxX = Math.max(maxX, b.x + b.w);
    const h = b.floors.length * 3 + (b.roof === 'gable' ? b.w / 2.6 : 0.5);
    topY = Math.max(topY, h);
    b.h = b.floors.length * 3;
  }
  const front = lv.buildings[0];
  // parking spots: in front of each building, plus one past the last building facing back
  lv.spots = lv.buildings.map(b => ({ x: b.x - TRUCK_OFF, dir: 1 }));
  const last = lv.buildings[lv.buildings.length - 1];
  if (lv.rear !== false) lv.spots.push({ x: last.x + last.w + TRUCK_OFF, dir: -1 });
  lv.truckX = lv.spots[0].x;
  lv.minX = lv.truckX - 5;
  lv.maxX = maxX + (lv.rear !== false ? TRUCK_OFF + 5 : 3);
  lv.topY = topY;
  return lv;
}

// A date-seeded daily call-out built from the templates.
export function dailyLevel(dateStr) {
  let s = 0; for (const ch of dateStr) s = (s * 31 + ch.charCodeAt(0)) >>> 0;
  const R = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; };
  // the base call-out steps through 4-39 by a stride coprime with 36: 36 different bases before any repeats
  const [y, m, d] = dateStr.split('-').map(Number), day = Math.floor(Date.UTC(y, m - 1, d) / 864e5);
  const bi = 4 + ((day * 17) % 36 + 36) % 36, base = LEVELS[bi];
  const L = JSON.parse(JSON.stringify(base)); L.baseIdx = bi;
  L.name = 'Daily Call-out'; L.w = Math.floor(R() * 4); L.nozzles = ['jet', 'foam', 'fog'];
  L.tip = 'Daily: triple stars cash';
  // move the fires around
  // keep the base call-out's calibrated fires (and its district) and add one more fire somewhere new
  L.w = base.w; const fb = Math.floor(R() * L.buildings.length);
  L.fires = L.fires.concat([{ b: fb, f: Math.floor(R() * L.buildings[fb].floors.length), at: 1 + R() * (L.buildings[fb].w - 2) }]);
  return L;
}
export const CALIB_OF = i => CALIB[i] || [1];
