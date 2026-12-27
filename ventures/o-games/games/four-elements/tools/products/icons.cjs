// Draws the shop's pictures as 512 by 512 icons. Roblox shows them in a circle, so everything stays inside it.
//   node tools/products/icons.cjs <folder from list.luau> <folder for the pictures>
const fs = require('fs'), path = require('path'), { chromium } = require('playwright');
const [, , from, to] = process.argv;
const rgb = c => `rgb(${c.map(v => Math.min(255, Math.round(v))).join(',')})`;
function line(s, w) {
  if (s[0] === 'l') { const p = []; for (let i = 2; i < s.length; i += 2) p.push(`${s[i]},${s[i + 1]}`); return `<polyline points="${p.join(' ')}" stroke-width="${s[1]}"/>`; }
  if (s[0] === 'o') return `<circle cx="${s[1]}" cy="${s[2]}" r="${s[3]}" stroke-width="${s[4]}"/>`;
  return `<circle cx="${s[1]}" cy="${s[2]}" r="${s[3]}" fill="#fff" stroke="none"/>`;
}
function svg(d) {
  const art = d.faces
    ? `<g transform="translate(256 256) scale(196)" stroke-linejoin="round">${d.faces.sort((a, b) => b.far - a.far).map(f => `<polygon points="${f.points.map(p => p.join(',')).join(' ')}" fill="${rgb(f.color)}" stroke="${rgb(f.color.map(c => c * .8))}" stroke-width=".01"/>`).join('')}</g>`
    : `<g transform="translate(256 256) scale(10.5) translate(-12 -12)" fill="none" stroke="#fff" stroke-linecap="round" stroke-linejoin="round" filter="url(#s)">${d.lines.map(line).join('')}</g>`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512"><defs><linearGradient id="g" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="${rgb(d.tints[0])}"/><stop offset="1" stop-color="${rgb(d.tints[1])}"/></linearGradient><filter id="s" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy=".5" stdDeviation=".5" flood-opacity=".35"/></filter></defs><rect width="512" height="512" fill="url(#g)"/>${art}</svg>`;
}
(async () => {
  const b = await chromium.launch(), pg = await b.newPage({ viewport: { width: 512, height: 512 }, deviceScaleFactor: 1 });
  for (const f of fs.readdirSync(from).filter(f => f.endsWith('.json'))) {
    await pg.setContent(`<body style="margin:0">${svg(JSON.parse(fs.readFileSync(path.join(from, f))))}</body>`);
    await pg.screenshot({ path: path.join(to, f.replace('.json', '.jpg')), type: 'jpeg', quality: 92 });
  }
  await b.close();
})();
