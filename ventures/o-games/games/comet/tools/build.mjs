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
console.log('dist/index.html', (statSync('dist/index.html').size / 1024).toFixed(1) + ' KB');
