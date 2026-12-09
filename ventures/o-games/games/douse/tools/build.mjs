// Bundles the game into a single dist/index.html (fonts, sounds and the physics engine inlined).
import { build } from 'esbuild';
import { readFileSync, writeFileSync, mkdirSync, statSync } from 'fs';
import { gzipSync } from 'zlib';
const r = await build({ entryPoints: ['src/main.js'], bundle: true, minify: !process.env.DEV, format: 'iife', target: ['es2020'], write: false, legalComments: 'none', loader: { '.mp3': 'dataurl' } });
const js = r.outputFiles[0].text;
const f = p => 'data:font/woff2;base64,' + readFileSync(p).toString('base64');
const css = readFileSync('src/style.css', 'utf8').replace('FONTLILITA', f('assets/lilita-one-latin-400-normal.woff2')).replace('FONT500', f('assets/fredoka-latin-500-normal.woff2')).replace('FONT700', f('assets/fredoka-latin-700-normal.woff2'));
const html = readFileSync('src/index.html', 'utf8').replace('/*CSS*/', () => css).replace('/*JS*/', () => js.replace(/<\/script/g, '<\\/script'));
mkdirSync('dist/preview', { recursive: true });
writeFileSync('dist/index.html', html);
const meta = '<meta name="claude:search" content="Douse is a firefighting web game. Fire spreads room by room through a building cross-section; you aim the hose from a ladder truck, arc water through windows, rescue the cats and save as much of the building as you can. Four districts, forty call-outs, upgrades for the truck.">';
writeFileSync('dist/preview/index.html', html.replace(/<script src="https:\/\/sdk\.crazygames\.com[^>]*><\/script>\n?/, '').replace('</title>', '</title>\n' + meta));
const kb = n => (n / 1024).toFixed(0) + ' KB';
console.log('dist/index.html', kb(statSync('dist/index.html').size), 'gzip', kb(gzipSync(html).length));
