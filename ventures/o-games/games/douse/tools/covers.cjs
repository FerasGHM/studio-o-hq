// Composes CrazyGames covers (1920x1080, 800x1200, 800x800) from real gameplay frames made by cover-frames.cjs.
// Covers carry the title only (portal rule). node tools/covers.cjs [framesdir] [outdir]
const { chromium } = require('playwright'); const fs = require('fs'); const path = require('path');
const src = process.argv[2] || '/tmp/cov3', out = process.argv[3] || path.resolve(__dirname, '../store'), only = process.argv[4];
const font = fs.readFileSync(path.resolve(__dirname, '../assets/lilita-one-latin-400-normal.woff2')).toString('base64');
// crop: [x, y, w] in quarter-size frame pixels (wide frames 960x540, tall 450x675); title: left/top/width as % of the cover
// frames are already at the cover size (cover-frames.cjs renders each kind at its own viewport); title: left/top/width as % of the cover
const T = { land: { x: 3, y: 5, w: 36, rot: -4 }, port: { x: 8, y: 4, w: 84, rot: -4 }, sq: { x: 5, y: 4, w: 56, rot: -4 } };
const V = {
  a: { t: 10, title: { land: { x: 3, y: 4, w: 36, rot: -4 } } }, // cat in peril: orange cat, fire closing in
  b: { t: 7, title: { land: { x: 3, y: 6, w: 34, rot: -4 }, port: { x: 10, y: 84, w: 80, rot: -4 }, sq: { x: 3, y: 4, w: 52, rot: -4 } } }, // firefighter + cat; title on the plain night sky / road
  c: { t: 9, title: { land: { x: 3, y: 5, w: 36, rot: -4 } } }, // night tower: ladder up to the top-floor cat
};
const SIZES = { land: [1920, 1080], port: [800, 1200], sq: [800, 800], ...(process.env.VIDEO ? { pv: [1080, 1620] } : {}) }; // pv: portrait hover-video opening frame (VIDEO=1)
const html = (img, iw, ih, [cx, cy, cw], [W, H], t) => {
  const k = W / (cw * 4); // frames are 4x the quarter-size coordinates
  return `<!doctype html><style>@font-face{font-family:L;src:url(data:font/woff2;base64,${font})}
  html,body{margin:0;width:${W}px;height:${H}px;overflow:hidden;background:#000}
  .bg{position:absolute;left:${-cx * 4 * k}px;top:${-cy * 4 * k}px;width:${iw * k}px;height:${ih * k}px;filter:saturate(1.12) contrast(1.05)}
  .vig{position:absolute;inset:0;background:radial-gradient(ellipse at 50% 45%,transparent 55%,rgba(10,6,24,.45))}
  .t{position:absolute;left:${t.x}%;top:${t.y}%;width:${t.w}%;transform:rotate(${t.rot}deg);transform-origin:left center}
  .t svg{width:100%;height:auto;overflow:visible;display:block}
  </style><img class="bg" src="file://${img}"><div class="vig"></div><div class="t"><svg viewBox="0 0 520 150">
  <defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset=".55" stop-color="#bfeaff"/><stop offset="1" stop-color="#3fa9ef"/></linearGradient></defs>
  <g font-family="L" font-size="150" letter-spacing="4" text-anchor="start">
    <text x="6" y="128" fill="#22202e" stroke="#22202e" stroke-width="34" stroke-linejoin="round">DOUSE</text>
    <text x="6" y="118" fill="#ffc531" stroke="#ffc531" stroke-width="22" stroke-linejoin="round">DOUSE</text>
    <text x="6" y="118" fill="url(#g)" stroke="#22202e" stroke-width="9" stroke-linejoin="round" paint-order="stroke">DOUSE</text>
  </g></svg></div>`;
};
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  for (const [v, cv] of Object.entries(V)) for (const kind of Object.keys(SIZES)) {
    if (only && !only.split(',').includes(v)) continue;
    const [W, H] = SIZES[kind], img = `${src}/${v}-${kind}-${cv.t}.png`, o = { crop: [0, 0, W / 4], t: cv.title[kind === 'pv' ? 'port' : kind] || T[kind === 'pv' ? 'port' : kind] };
    const { width: iw, height: ih } = await (async () => { const p = await b.newPage(); await p.goto('file://' + img); const r = await p.evaluate(() => ({ width: document.images[0].naturalWidth, height: document.images[0].naturalHeight })); await p.close(); return r; })();
    const p = await b.newPage({ viewport: { width: W, height: H } });
    const hf = `${src}/_cover.html`; fs.writeFileSync(hf, html(img, iw, ih, o.crop, [W, H], o.t)); await p.goto('file://' + hf); await p.evaluate(() => document.fonts.ready);
    await p.waitForTimeout(200);
    await p.screenshot({ path: `${out}/cover-${v}-${kind}-${W}x${H}.png` });
    await p.close();
  }
  await b.close();
})();
