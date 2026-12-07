// Bundles everything into a single dist/index.html (fonts inlined). Output also zipped for upload.
import { build } from 'esbuild';
import { readFileSync, writeFileSync, mkdirSync, statSync } from 'fs';
const r = await build({ entryPoints: ['src/main.js'], bundle: true, minify: true, format: 'iife', target: ['es2019'], write: false, legalComments: 'none' });
const js = r.outputFiles[0].text;
const f = n => 'data:font/woff2;base64,' + readFileSync(`assets/fredoka-latin-${n}-normal.woff2`).toString('base64');
const css = readFileSync('src/style.css', 'utf8').replace('FONT500', f(500)).replace('FONT700', f(700));
const html = readFileSync('src/index.html', 'utf8').replace('/*CSS*/', () => css).replace('/*JS*/', () => js.replace(/<\/script/g, '<\\/script'));
mkdirSync('dist', { recursive: true });
writeFileSync('dist/index.html', html);
// preview build for a private claude.ai artifact: no portal SDK, search description added
const meta = '<meta name="claude:search" content="Comet Kip is a one-tap space arcade game. You circle a planet as a small comet and tap to slingshot along the tangent into the next orbit ring, collecting stars on the way to the flag planet. Pastel planets on deep starry nebula backgrounds; three worlds of levels, unlockable comet skins and an endless mode.">';
mkdirSync('dist/preview', { recursive: true });
writeFileSync('dist/preview/index.html', html.replace(/<script src="https:\/\/sdk\.crazygames\.com[^>]*><\/script>\n?/, '').replace('</title>', '</title>\n' + meta).replace('<title>Comet Kip</title>', '<title>Comet Kip (preview)</title>'));
console.log('dist/index.html', (statSync('dist/index.html').size / 1024).toFixed(1) + ' KB');
// store-cover renderer (not shipped to players)
const rc = await build({ entryPoints: ['src/cover.js'], bundle: true, minify: true, format: 'iife', write: false });
const fontCss = `@font-face{font-family:Fredoka;font-weight:700;src:url(${f(700)}) format('woff2')}body{margin:0}`;
writeFileSync('dist/cover.html', `<!DOCTYPE html><html><head><meta charset="utf-8"><style>${fontCss}</style></head><body><canvas id="c"></canvas><script>${rc.outputFiles[0].text}</script></body></html>`);
