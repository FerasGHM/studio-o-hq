// Layout check: reports any element that spills outside its page body or page. usage: node check.js file.html
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1000, height: 1400 } });
  await p.emulateMedia({ media: 'print' });
  await p.goto('file://' + require('path').resolve(process.argv[2]));
  await p.evaluate(() => document.fonts.ready);
  const res = await p.evaluate(() => {
    const out = [];
    document.querySelectorAll('.page').forEach((pg, i) => {
      const pb = pg.querySelector('.pb') || pg;
      const R = pb.getBoundingClientRect();
      pb.querySelectorAll('*').forEach(el => {
        if (el.closest('svg') && el.tagName.toLowerCase() !== 'svg') return;
        const r = el.getBoundingClientRect();
        if (r.width === 0 || r.height === 0) return;
        if (r.bottom > R.bottom + 1 || r.right > R.right + 1 || r.left < R.left - 1 || r.top < R.top - 1)
          out.push(`page ${i + 1}: <${el.tagName.toLowerCase()} class="${el.className && el.className.baseVal === undefined ? el.className : ''}"> ${(el.textContent || '').trim().slice(0, 40)} overflow b=${(r.bottom - R.bottom).toFixed(1)} r=${(r.right - R.right).toFixed(1)}`);
      });
    });
    return out;
  });
  console.log(res.length ? res.slice(0, 40).join('\n') : 'no overflow');
  await b.close();
})();
