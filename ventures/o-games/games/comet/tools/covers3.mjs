// Store covers v3: builds store/src/cover3.js with the game's renderer and screenshots 3 sizes per variant.
// node tools/covers3.mjs [g,h]   -> store/cover-<v>-{landscape,portrait,square}.png (src/ untouched)
import { build } from 'esbuild';
import { readFileSync, writeFileSync, mkdirSync } from 'fs';
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
const f = n => 'data:font/woff2;base64,' + readFileSync(`assets/fredoka-latin-${n}-normal.woff2`).toString('base64');
const rc = await build({ entryPoints: ['store/src/cover3.js'], bundle: true, minify: true, format: 'iife', write: false });
mkdirSync('/tmp/cover3', { recursive: true });
writeFileSync('/tmp/cover3/cover3.html', `<!DOCTYPE html><html><head><meta charset="utf-8"><style>@font-face{font-family:Fredoka;font-weight:700;src:url(${f(700)}) format('woff2')}body{margin:0}</style></head><body><canvas id="c"></canvas><script>${rc.outputFiles[0].text}</script></body></html>`);
const b = await chromium.launch();
for (const v of (process.argv[2] || 'g,h').split(',')) for (const [w, h, n] of [[1920, 1080, 'landscape'], [800, 1200, 'portrait'], [800, 800, 'square']]) {
  const p = await b.newPage({ viewport: { width: w, height: h } });
  await p.goto(`file:///tmp/cover3/cover3.html?w=${w}&h=${h}&v=${v}`); await p.waitForFunction(() => document.title === 'ready');
  await p.locator('#c').screenshot({ path: `store/cover-${v}-${n}.png` }); await p.close();
}
await b.close(); console.log('ok');
