// Screenshot of the idea preview (ideas/2026-12-08/previews/echo.html) 1.2 s after a click, for the signature comparison.
const { chromium } = require('playwright'); const path = require('path');
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  await p.goto('file://' + path.resolve(process.argv[2])); await p.waitForTimeout(800); await p.mouse.click(640, 360); await p.waitForTimeout(1200);
  await p.screenshot({ path: process.argv[3] }); await b.close(); })();
