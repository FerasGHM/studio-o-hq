// Vector art drawn in code: Pip the bat (6 skins), moths, glows, the far cave layer.
export const SKINS = [
  { id: 'pip', name: 'Pip', stars: 0, body: '#3a2f63', belly: '#6c5aa6', wing: '#2a2148', bone: '#8d7ad1', ear: '#ff9fc4', eye: '#ffffff', sonar: null },
  { id: 'ember', name: 'Ember', stars: 12, body: '#5a2e22', belly: '#b8643a', wing: '#3d1d16', bone: '#e2925c', ear: '#ffc27a', eye: '#fff4e0', sonar: '#ffb36b' },
  { id: 'mint', name: 'Mint', stars: 30, body: '#1f4a45', belly: '#4fa595', wing: '#143430', bone: '#7fd8c4', ear: '#c8fff0', eye: '#ffffff', sonar: '#7dffd8' },
  { id: 'ghost', name: 'Ghost', stars: 50, body: '#cfd3e6', belly: '#ffffff', wing: '#9aa0bf', bone: '#ffffff', ear: '#c9b8ff', eye: '#20243a', sonar: '#ffffff' },
  { id: 'rose', name: 'Rose', stars: 75, body: '#5c2340', belly: '#c4568a', wing: '#3e1630', bone: '#f08fbd', ear: '#ffd1e6', eye: '#ffffff', sonar: '#ff8fc8' },
  { id: 'night', name: 'Nightking', stars: 100, body: '#141a3d', belly: '#2f3b8a', wing: '#0b0f26', bone: '#ffd36e', ear: '#ffd36e', eye: '#ffe9a8', sonar: '#ffd36e' },
];

// Pip, front-facing, drawn at (0,0) with a body about 24 px tall. f = flap phase, pose: 0 normal, >0 pinging, 'dead'.
export function drawBat(g, skin, f, opts = {}) {
  const { ping = 0, blink = false, scared = 0, dead = false, scale = 1 } = opts;
  g.save(); g.scale(scale, scale);
  const w = Math.sin(f), up = -w * 12, lift = w * 2;
  g.lineJoin = 'round'; g.lineCap = 'round';
  // wings
  for (const s of [-1, 1]) {
    g.save(); g.scale(s, 1);
    g.fillStyle = skin.wing; g.strokeStyle = shade(skin.wing, -0.35); g.lineWidth = 1.6;
    g.beginPath();
    g.moveTo(6, -4 + lift);
    g.quadraticCurveTo(16, -14 + up * 0.6, 30, -12 + up);       // leading edge to the wrist
    g.quadraticCurveTo(36, -10 + up * 0.9, 38, -4 + up * 0.7);  // tip
    g.quadraticCurveTo(33, -1 + up * 0.5, 31, 4 + up * 0.45);   // scallop 1
    g.quadraticCurveTo(26, 1 + up * 0.35, 23, 8 + up * 0.3);    // scallop 2
    g.quadraticCurveTo(17, 4 + up * 0.2, 13, 9 + up * 0.1);     // scallop 3
    g.quadraticCurveTo(9, 5, 6, 6);
    g.closePath(); g.fill(); g.stroke();
    // finger bones
    g.strokeStyle = skin.bone; g.globalAlpha = 0.75; g.lineWidth = 1.2;
    g.beginPath();
    g.moveTo(8, -3 + lift); g.lineTo(29, -11 + up);
    g.moveTo(29, -11 + up); g.lineTo(37, -4 + up * 0.7);
    g.moveTo(29, -11 + up); g.lineTo(31, 3 + up * 0.45);
    g.moveTo(29, -11 + up); g.lineTo(23, 7 + up * 0.3);
    g.moveTo(29, -11 + up); g.lineTo(14, 8 + up * 0.1);
    g.stroke(); g.globalAlpha = 1;
    g.restore();
  }
  // ears
  for (const s of [-1, 1]) {
    const perk = ping > 0 ? -3 : 0;
    g.fillStyle = skin.body; g.strokeStyle = shade(skin.body, -0.45); g.lineWidth = 1.5;
    g.beginPath(); g.moveTo(s * 3, -9); g.quadraticCurveTo(s * 6, -22 + perk, s * 9.5, -21 + perk); g.quadraticCurveTo(s * 11, -14, s * 9, -7); g.closePath(); g.fill(); g.stroke();
    g.fillStyle = skin.ear; g.beginPath(); g.moveTo(s * 5, -10); g.quadraticCurveTo(s * 7, -18 + perk, s * 8.6, -17.5 + perk); g.quadraticCurveTo(s * 9.3, -13, s * 8, -9); g.closePath(); g.fill();
  }
  // body
  g.fillStyle = skin.body; g.strokeStyle = shade(skin.body, -0.45); g.lineWidth = 1.6;
  g.beginPath(); g.ellipse(0, 1 + lift * 0.3, 10.5, 12, 0, 0, Math.PI * 2); g.fill(); g.stroke();
  g.fillStyle = skin.belly; g.beginPath(); g.ellipse(0, 5 + lift * 0.3, 6, 6.5, 0, 0, Math.PI * 2); g.fill();
  // fluff tuft
  g.fillStyle = skin.belly; g.beginPath(); g.moveTo(-3, -10); g.quadraticCurveTo(0, -14, 1, -10); g.quadraticCurveTo(2, -13, 4, -10); g.closePath(); g.fill();
  // feet
  g.strokeStyle = shade(skin.body, -0.45); g.lineWidth = 1.4; g.beginPath(); g.moveTo(-3, 12); g.lineTo(-4, 15); g.moveTo(3, 12); g.lineTo(4, 15); g.stroke();
  // face
  if (dead) {
    g.strokeStyle = skin.eye; g.lineWidth = 1.6;
    for (const s of [-1, 1]) { g.beginPath(); g.moveTo(s * 4 - 2, -4); g.lineTo(s * 4 + 2, 0); g.moveTo(s * 4 + 2, -4); g.lineTo(s * 4 - 2, 0); g.stroke(); }
  } else if (blink) {
    g.strokeStyle = skin.eye; g.lineWidth = 1.5;
    for (const s of [-1, 1]) { g.beginPath(); g.moveTo(s * 4 - 2.5, -2); g.quadraticCurveTo(s * 4, -0.5, s * 4 + 2.5, -2); g.stroke(); }
  } else {
    const er = 3.3 + scared * 0.8;
    for (const s of [-1, 1]) {
      g.fillStyle = skin.eye; g.beginPath(); g.ellipse(s * 4, -2, er, er * 1.08, 0, 0, Math.PI * 2); g.fill();
      g.fillStyle = '#120d22'; g.beginPath(); g.arc(s * 4 + 0.7, -1.6, er * 0.55 - scared * 0.4, 0, Math.PI * 2); g.fill();
      g.fillStyle = '#fff'; g.beginPath(); g.arc(s * 4 + 1.5, -2.8, 0.9, 0, Math.PI * 2); g.fill();
    }
  }
  // mouth
  g.fillStyle = '#1a1028'; g.strokeStyle = '#1a1028'; g.lineWidth = 1.1;
  if (ping > 0 && !dead) { g.beginPath(); g.ellipse(0, 4, 2.4, 2.8 * Math.min(1, ping * 4), 0, 0, Math.PI * 2); g.fill(); }
  else { g.beginPath(); g.moveTo(-2, 3.5); g.quadraticCurveTo(0, 5, 2, 3.5); g.stroke(); g.fillStyle = '#fff'; g.beginPath(); g.moveTo(-1.4, 3.9); g.lineTo(-0.8, 5.6); g.lineTo(-0.3, 4.2); g.fill(); g.beginPath(); g.moveTo(1.4, 3.9); g.lineTo(0.8, 5.6); g.lineTo(0.3, 4.2); g.fill(); }
  // blush
  g.fillStyle = 'rgba(255,140,190,0.28)'; g.beginPath(); g.ellipse(-7, 2, 2.2, 1.3, 0, 0, Math.PI * 2); g.ellipse(7, 2, 2.2, 1.3, 0, 0, Math.PI * 2); g.fill();
  g.restore();
}

// Hanging pose for the title screen and the cave start.
export function drawBatHanging(g, skin, t) {
  g.save(); g.rotate(Math.PI + Math.sin(t * 1.3) * 0.06);
  drawBat(g, skin, -1.2, { blink: (t % 4) > 3.85 });
  g.restore();
}

export function glowSprite(color, r, inner = 0.0) {
  const c = document.createElement('canvas'); c.width = c.height = r * 2;
  const g = c.getContext('2d'), gr = g.createRadialGradient(r, r, r * inner, r, r, r);
  gr.addColorStop(0, color); gr.addColorStop(0.35, withA(color, 0.35)); gr.addColorStop(1, withA(color, 0));
  g.fillStyle = gr; g.fillRect(0, 0, r * 2, r * 2); return c;
}

export function drawMoth(g, t, ph, luna) {
  const fl = Math.sin(t * 28 + ph * 5);
  g.save();
  if (luna) {
    g.fillStyle = '#d9ffe9'; g.strokeStyle = '#7fe0b0'; g.lineWidth = 1;
    for (const s of [-1, 1]) {
      g.beginPath(); g.moveTo(0, -1); g.quadraticCurveTo(s * 11, -10 - fl * 3, s * 12, -1); g.quadraticCurveTo(s * 8, 3, 0, 2); g.fill(); g.stroke();
      g.beginPath(); g.moveTo(0, 2); g.quadraticCurveTo(s * 7, 6, s * 5, 16 + fl); g.quadraticCurveTo(s * 2, 9, 0, 3); g.fill(); g.stroke();
      g.fillStyle = '#ffd27a'; g.beginPath(); g.arc(s * 6.5, -3.5, 1.6, 0, 6.29); g.fill(); g.fillStyle = '#d9ffe9';
    }
    g.fillStyle = '#fff8e8'; g.beginPath(); g.ellipse(0, 1, 1.8, 5, 0, 0, 6.29); g.fill();
  } else {
    g.fillStyle = '#fff1c2';
    for (const s of [-1, 1]) { g.beginPath(); g.ellipse(s * 4.2, -1, 4.4, 2.6 + fl * 1.6, s * 0.4, 0, 6.29); g.fill(); }
    g.fillStyle = '#ffe08a'; g.beginPath(); g.ellipse(0, 0, 1.4, 3.6, 0, 0, 6.29); g.fill();
  }
  g.restore();
}

export function withA(hex, a) {
  const n = parseInt(hex.slice(1), 16); return `rgba(${n >> 16},${(n >> 8) & 255},${n & 255},${a})`;
}
export function shade(hex, k) {
  const n = parseInt(hex.slice(1), 16); let r = n >> 16, gg = (n >> 8) & 255, b = n & 255;
  const f = c => Math.max(0, Math.min(255, Math.round(k < 0 ? c * (1 + k) : c + (255 - c) * k)));
  return '#' + ((1 << 24) | (f(r) << 16) | (f(gg) << 8) | f(b)).toString(16).slice(1);
}
export function mix(a, b, t) {
  const p = parseInt(a.slice(1), 16), q = parseInt(b.slice(1), 16);
  const c = (s) => Math.round(((p >> s) & 255) * (1 - t) + ((q >> s) & 255) * t);
  return '#' + ((1 << 24) | (c(16) << 16) | (c(8) << 8) | c(0)).toString(16).slice(1);
}
