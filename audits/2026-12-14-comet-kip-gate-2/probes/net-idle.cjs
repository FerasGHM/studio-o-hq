// Auditor probe: network requests on load and 60 s idle on 1-1 in the browser (no input): scene, Kip state, console errors.
const { chromium } = require('playwright');
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  const req = []; const errs = []; p.on('request', r => req.push(r.url().slice(0, 80))); p.on('console', m => m.type() === 'error' && errs.push(m.text())); p.on('pageerror', e => errs.push(String(e)));
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.goto('file://' + process.argv[2]); await p.waitForTimeout(60000);
  const s = await p.evaluate(() => ({ scene: window.__game.scene, mode: window.__game.st.mode, dead: window.__game.st.dead, done: window.__game.st.done, held: window.__game.held, cue: window.__game.cue }));
  console.log(JSON.stringify({ requests: req, after60sIdle: s, consoleErrors: errs })); await b.close(); })();
