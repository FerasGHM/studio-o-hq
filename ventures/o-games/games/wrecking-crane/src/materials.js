// Material table. hp = damage a block takes before it breaks; dens = physics density;
// value = cash per square metre demolished; chunks = whether it breaks into rubble bodies.
export const MAT = {
  w: { id: 'wood',     hp: 44,  dens: 0.55, fric: 0.7, value: 4,  chunks: true,  sfx: 'wood' },
  b: { id: 'brick',    hp: 92,  dens: 1.15, fric: 0.8, value: 6,  chunks: true,  sfx: 'brick' },
  c: { id: 'concrete', hp: 150, dens: 1.45, fric: 0.85, value: 9, chunks: true,  sfx: 'brick' },
  g: { id: 'glass',    hp: 16,  dens: 0.5,  fric: 0.4, value: 7,  chunks: false, sfx: 'glass' },
  s: { id: 'steel',    hp: 330, dens: 2.2,  fric: 0.5, value: 12, chunks: true,  sfx: 'metal' },
  x: { id: 'gas',      hp: 4,   dens: 0.6,  fric: 0.6, value: 10, chunks: false, sfx: 'gas', explode: true },
  p: { id: 'prop',     hp: 14,  dens: 0.7,  fric: 0.7, value: 0,  chunks: false, sfx: 'metal' },
  r: { id: 'rubble',   hp: 9,   dens: 1.0,  fric: 0.9, value: 0,  chunks: false, sfx: 'brick' },
};
export const TILE_W = 2, TILE_H = 2.4;
