// node tools/covers/render.cjs [title]  -> covers/<variant>-<format>.png and a thumbnail sheet
const { chromium } = require('playwright'); const { build } = require('esbuild'); const fs = require('fs'); const path = require('path');
(async () => {
  const root = path.resolve(__dirname, '../..'), out = path.join(root, 'covers'); fs.mkdirSync(out, { recursive: true });
  const js = (await build({ entryPoints: [path.join(__dirname, 'cover.js')], bundle: true, write: false, format: 'iife', loader: { '.mp3': 'empty' } })).outputFiles[0].text;
  const font = fs.readFileSync(path.join(root, 'assets/baloo-2-latin-800-normal.woff2')).toString('base64');
  const html = `<!doctype html><style>@font-face{font-family:Baloo;font-weight:800;src:url(data:font/woff2;base64,${font})}body{margin:0;background:#000}</style><canvas id=c></canvas><div style="font:800 10px Baloo">.</div><script>window.TITLE=${JSON.stringify(process.argv[2] || 'Echo Pip')};${js.replace(/<\/script/g, '<\\/script')}</script>`;
  fs.writeFileSync('/tmp/cover.html', html);
  const b = await chromium.launch(); const p = await b.newPage(); p.on('pageerror', e => console.error(e.message));
  await p.goto('file:///tmp/cover.html'); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(300);
  for (const v of ['ping', 'crystal', 'spider']) for (const [f, W, H] of [['land', 1920, 1080], ['port', 800, 1200], ['sq', 800, 800]]) {
    await p.setViewportSize({ width: W, height: H }); await p.evaluate(([v, f, W, H]) => window.renderCover(v, f, W, H), [v, f, W, H]);
    const data = await p.evaluate(() => document.getElementById('c').toDataURL('image/png'));
    fs.writeFileSync(path.join(out, `${v}-${f}.png`), Buffer.from(data.split(',')[1], 'base64'));
  }
  await b.close(); console.log('covers written to', out);
})();
