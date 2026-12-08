// usage: node render.js in.html out.pdf [A4|Letter]   or   node render.js in.html out.png --png [width]
const { chromium } = require('playwright');
(async () => {
  const [inp, out, mode, w] = process.argv.slice(2);
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: parseInt(w || '900'), height: 1200 }, deviceScaleFactor: 1 });
  await p.goto('file://' + require('path').resolve(inp));
  await p.evaluate(() => document.fonts.ready);
  if (mode === '--png') await p.screenshot({ path: out, fullPage: true });
  else await p.pdf({ path: out, preferCSSPageSize: true, printBackground: true });
  await b.close();
})();
