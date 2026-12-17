// Bundles the game into a single dist/index.html (fonts and sounds inlined).
import { build } from 'esbuild';
import { readFileSync, writeFileSync, mkdirSync, statSync } from 'fs';
import { gzipSync } from 'zlib';
const r = await build({ entryPoints: ['src/main.js'], bundle: true, minify: !process.env.DEV, format: 'iife', target: ['es2020'], write: false, legalComments: 'none', loader: { '.mp3': 'dataurl' } });
const js = r.outputFiles[0].text;
const f = p => 'data:font/woff2;base64,' + readFileSync(p).toString('base64');
const css = readFileSync('src/style.css', 'utf8').replace('FONTBALOO', f('assets/baloo-2-latin-800-normal.woff2')).replace('FONTN700', f('assets/nunito-latin-700-normal.woff2')).replace('FONTN900', f('assets/nunito-latin-900-normal.woff2'));
const html = readFileSync('src/index.html', 'utf8').replace('/*CSS*/', () => css).replace('/*JS*/', () => js.replace(/<\/script/g, '<\\/script'));
mkdirSync('dist/preview', { recursive: true });
writeFileSync('dist/index.html', html);
const meta = '<meta name="claude:search" content="Echo Pip is a web game about a little bat flying through a pitch-dark cave. Ping your sonar to light the walls for a moment, then fly from memory. Four worlds, forty caves, luna moths to catch and a daily cave.">';
writeFileSync('dist/preview/index.html', html.replace(/<script src="https:\/\/sdk\.crazygames\.com[^>]*><\/script>\n?/, '').replace('</title>', '</title>\n' + meta));
const kb = n => (n / 1024).toFixed(0) + ' KB';
console.log('dist/index.html', kb(statSync('dist/index.html').size), 'gzip', kb(gzipSync(html).length));
