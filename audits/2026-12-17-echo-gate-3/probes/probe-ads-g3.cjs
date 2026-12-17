// Auditor probe (gate 3), independent of tests/adbreak.cjs: CrazyGames ad rules with a logging stub SDK, real time.
// No test hooks are used to make an ad due: the harness wins two caves by flying them, then offsets performance.now and
// the rAF timestamps by +200 s (frame dt unchanged), so the game's own 180 s / 2-cave spacing is met.
// Hooks used only to open a cave and place the bat: __echo.playLevel, __echo.S, __echo.setTarget, __echo.state.
// The AudioContext is wrapped so its state can be read during the ad.
// node probe-ads-g3.cjs <gameDir>
const { chromium } = require('playwright'); const path = require('path');
const dir = process.argv[2]; const LOAD = 900, PLAY = 1600;
const fails = []; let passes = 0; const ok = (c, m) => { if (c) passes++; else fails.push(m); console.log((c ? 'PASS ' : 'FAIL ') + m); };
const init = ({ LOAD, PLAY }) => {
  const pn = performance.now.bind(performance); window.__poff = 0; performance.now = () => pn() + window.__poff;
  const raf = window.requestAnimationFrame.bind(window); window.requestAnimationFrame = cb => raf(t => cb(t + window.__poff));
  const AC = window.AudioContext; window.__acs = []; window.AudioContext = function (...a) { const c = new AC(...a); window.__acs.push(c); return c; }; window.AudioContext.prototype = AC.prototype;
  window.__log = []; const L = (...a) => window.__log.push([Math.round(pn()), ...a]); const store = {};
  window.__mode = { midgame: 'play', rewarded: 'play' };
  window.CrazyGames = { SDK: { environment: 'crazygames', init: async () => L('init'),
    game: { loadingStart: () => L('loadingStart'), loadingStop: () => L('loadingStop'), gameplayStart: () => L('gameplayStart'), gameplayStop: () => L('gameplayStop'), happytime: () => L('happytime'), settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: window.__dev || 'desktop' } } },
    data: { getItem: k => store[k] ?? null, setItem: (k, v) => { store[k] = v; } },
    ad: { requestAd: (type, cb) => { const m = window.__mode[type]; L('request', type);
      setTimeout(() => {
        if (m === 'play' || m === 'starterr') { L('adStarted', type); window.__acDuring = []; cb.adStarted && cb.adStarted();
          setTimeout(() => { if (m === 'play') { L('adFinished', type); cb.adFinished && cb.adFinished(); } else { L('adError', type, 'other'); cb.adError && cb.adError({ code: 'other' }); } }, PLAY); }
        else { L('adError', type, m); cb.adError && cb.adError({ code: m }); }
      }, LOAD); } } } };
};
let b;
async function open(dev, touch) {
  const ctx = await b.newContext(touch ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
  const p = await ctx.newPage(); p.errs = []; p.on('pageerror', e => p.errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/ERR_FAILED/.test(m.text())) p.errs.push(m.text()); }); // the blocked SDK URL logs ERR_FAILED
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(d => { window.__dev = d; }, dev); await p.addInitScript(init, { LOAD, PLAY });
  await p.goto('file://' + path.resolve(dir, 'dist/index.html') + '?e2e'); await p.waitForSelector('#play');
  if (touch) await p.tap('#play'); else await p.click('#play'); await p.waitForTimeout(300);
  return p;
}
const st = p => p.evaluate(() => window.__echo.state);
async function win(p, idx = 0) {
  await p.evaluate(i => { const E = window.__echo; E.playLevel(E.LEVELS[i]); const S = E.S, c = S.cave; E.doPing(); S.bat.u = c.len - 40; S.bat.v = (c.T(S.bat.u) + c.B(S.bat.u)) / 2; E.setTarget(S.bat.v); }, idx);
  await p.waitForFunction(() => window.__echo.state === 'won', null, { timeout: 10000 }); await p.waitForSelector('#ui .overlay #again', { timeout: 5000 }); await p.waitForTimeout(250);
}
async function die(p, frac = 0.6, idx = 2) {
  await p.waitForTimeout(500); await p.evaluate(([i, f]) => { clearInterval(window.__k2); const E = window.__echo; E.playLevel(E.LEVELS[i]); E.doPing(); const S = E.S; S.bat.u = S.cave.len * f; window.__k = setInterval(() => { if (E.S && !E.S.done) E.setTarget(0); }, 10); }, [idx, frac]);
  await p.waitForFunction(() => window.__echo.state === 'dead', null, { timeout: 10000 }); await p.evaluate(() => clearInterval(window.__k)); await p.waitForSelector('#ui .overlay.death', { timeout: 5000 }); await p.waitForTimeout(150);
}
async function makeDue(p) { await win(p, 0); await win(p, 1); await p.evaluate(() => { window.__poff += 200000; }); }
async function openCard(p, kind) {
  if (kind === 'win') await win(p, 3); // third win: levelsSinceAd >= 2 already
  else if (kind === 'death') await die(p);
  else { await p.evaluate(() => { const E = window.__echo; E.playLevel(E.LEVELS[4]); E.doPing(); }); await p.waitForTimeout(300); await p.keyboard.press('KeyP'); await p.waitForSelector('#ui .overlay #res'); }
}
async function barrage(p, touch) {
  for (const s of ['#next', '#again', '#map', '#rev', '#res', '#rst']) { const e = await p.$(s); if (e) { if (touch) await e.tap({ force: true, timeout: 300 }).catch(() => {}); else await e.click({ force: true, timeout: 300 }).catch(() => {}); } }
  if (touch) { await p.touchscreen.tap(195, 300); await p.touchscreen.tap(195, 300); } else { await p.mouse.click(640, 200); await p.mouse.dblclick(640, 200); }
  for (const k of ['Space', 'Enter', 'KeyR', 'KeyP', 'Escape', 'ArrowUp', 'KeyX']) await p.keyboard.press(k);
}
const audioState = p => p.evaluate(() => (window.__acs[0] || {}).state || 'none');
async function midgameTrial(kind, btn, how, touch, mode) {
  const name = `midgame ${mode}: ${kind} card ${btn} by ${how}${touch ? ' (touch)' : ''}`;
  const p = await open(touch ? 'mobile' : 'desktop', touch); await makeDue(p); await openCard(p, kind);
  const st0 = await st(p), lvl0 = await p.evaluate(() => window.__echo.S.L.id);
  await p.evaluate(m => { window.__log.length = 0; window.__S0 = window.__echo.S; window.__mode.midgame = m; }, mode);
  const sel = '#' + btn;
  if (how === 'dblclick') await p.dblclick(sel);
  else if (how === 'dbltap') { await p.tap(sel); await p.tap(sel, { force: true, timeout: 300 }).catch(() => {}); }
  else { await p.focus(sel); await p.keyboard.press(how); await p.keyboard.press(how); }
  const t0 = Date.now(); let under = false, gone = false, aStates = new Set(), samples = 0;
  const end = LOAD + (mode === 'play' || mode === 'starterr' ? PLAY : 0);
  while (Date.now() - t0 < end - 200) {
    if (samples === 1 || samples === 8) await barrage(p, touch);
    const s = await p.evaluate(() => ({ newS: window.__echo.S !== window.__S0, st: window.__echo.state, card: !!document.querySelector('#ui .overlay'), started: window.__log.some(x => x[1] === 'adStarted'), ended: window.__log.some(x => x[1] === 'adFinished' || x[1] === 'adError') }));
    if (s.ended) break;
    if (s.newS || s.st !== st0) under = true; if (!s.card) gone = true;
    if (s.started) aStates.add(await audioState(p));
    samples++; await p.waitForTimeout(90);
  }
  await p.waitForTimeout(900);
  const log = await p.evaluate(() => window.__log); const after = await p.evaluate(() => ({ st: window.__echo.state, id: window.__echo.S && window.__echo.S.L.id }));
  const reqs = log.filter(x => x[1] === 'request').length;
  const iEnd = log.findIndex(x => x[1] === 'adFinished' || x[1] === 'adError'); const gsUnder = log.slice(0, iEnd < 0 ? log.length : iEnd).filter(x => x[1] === 'gameplayStart').length;
  const want = btn === 'map' ? { st: 'map' } : btn === 'next' ? { st: 'ready', id: '1-5' } : { st: 'ready', id: lvl0 };
  ok(reqs === 1, `${name}: 1 ad request (${reqs})`);
  ok(!under && !gone && gsUnder === 0, `${name}: card stays and nothing starts under the ad (under ${under}, card gone ${gone}, gameplayStart before end ${gsUnder})`);
  ok(after.st === want.st && (!want.id || after.id === want.id), `${name}: moves on once to ${JSON.stringify(want)} (got ${JSON.stringify(after)})`);
  if (mode === 'play') ok(!aStates.has('running'), `${name}: game audio stays suspended during the ad after the input barrage (states seen ${[...aStates].join(',') || 'none'})`);
  ok(p.errs.length === 0, `${name}: 0 page/console errors ${p.errs.join(' | ')}`);
  await p.context().close();
  return { name, log: log.map(x => x[1] + (x[2] ? ':' + x[2] : '')).join(' > ') };
}
(async () => {
  b = await chromium.launch(); const logs = [];
  // A. midgame breaks: every card button that leads to a break, every input kind, desktop and touch
  const T = [];
  for (const how of ['dblclick', 'Enter', 'Space']) { T.push(['win', 'next', how, 0], ['win', 'again', how, 0], ['win', 'map', how, 0], ['death', 'map', how, 0], ['pause', 'map', how, 0]); }
  for (const c of [['win', 'next'], ['win', 'again'], ['win', 'map'], ['death', 'map'], ['pause', 'map']]) T.push([...c, 'dbltap', 1]);
  for (const t of T) logs.push(await midgameTrial(...t, 'play'));
  for (const t of [['win', 'next', 'dblclick', 0], ['death', 'map', 'dbltap', 1], ['pause', 'map', 'Enter', 0]]) logs.push(await midgameTrial(...t, 'unfilled'));
  logs.push(await midgameTrial('win', 'next', 'dblclick', 0, 'starterr'));
  // B. rewarded rules
  { const p = await open('desktop', 0);
    await die(p, 0.6); ok(!(await p.$('#rev')), 'R1 no "Keep flying" past 30% before any ad has played');
    await makeDue(p); await p.click('#map'); await p.waitForTimeout(LOAD + PLAY + 600);
    ok(await st(p) === 'map', 'R1b the midgame ad played and the game went to the map');
    await die(p, 0.15); ok(!(await p.$('#rev')), 'R6 no offer below 30% even after an ad');
    await die(p, 0.6); ok(!!(await p.$('#rev')), 'R2 offer appears past 30% once an ad has played');
    // rewarded plays: barrage during it must not retry or leave
    await p.evaluate(() => { window.__log.length = 0; window.__S0 = window.__echo.S; });
    await p.click('#rev'); await p.waitForTimeout(300); await barrage(p, 0); const mid1 = await st(p); await p.waitForTimeout(LOAD + 200); const midA = await audioState(p); await barrage(p, 0); await p.waitForTimeout(250); const mid2 = await st(p); const midA2 = await audioState(p);
    await p.evaluate(() => { const E = window.__echo; window.__k2 = setInterval(() => { const S = E.S; if (S && !S.done) { const c = S.cave, u = S.bat.u + 60; E.setTarget((c.T(u) + c.B(u)) / 2); } }, 10); }); // after a revive, steer down the passage (die() aimed the bat at the ceiling)
    await p.waitForTimeout(PLAY + 400);
    const r2 = await p.evaluate(() => ({ st: window.__echo.state, same: window.__echo.S === window.__S0, revived: window.__echo.S.revived, log: window.__log.map(x => x[1]).join('>') }));
    ok(mid1 === 'dead' && mid2 === 'dead', `R2 nothing happens under the rewarded ad (states ${mid1}/${mid2})`);
    ok(r2.st === 'play' && r2.same, `R2 a watched rewarded ad revives the same run (${JSON.stringify(r2)})`);
    ok(midA !== 'running' && midA2 !== 'running', `R2 game audio suspended during the rewarded ad, also after key presses (${midA}/${midA2})`);
    // failed rewarded
    await die(p, 0.7, 3); const hasRev = !!(await p.$('#rev'));
    await p.evaluate(() => { window.__mode.rewarded = 'unfilled'; window.__S0 = window.__echo.S; }); if (hasRev) await p.click('#rev'); await p.waitForTimeout(LOAD + 300);
    const r3 = await p.evaluate(() => ({ st: window.__echo.state, rev: !!document.querySelector('#rev'), toast: (document.querySelector('.toast') || {}).textContent, revived: !!window.__echo.S.revived }));
    ok(hasRev && r3.st === 'dead' && !r3.rev && r3.toast === 'No ad right now' && !r3.revived, `R3 unfilled rewarded: no revive, button gone, "No ad right now" (${JSON.stringify(r3)})`);
    await p.waitForTimeout(400); await p.mouse.click(640, 200); await p.waitForTimeout(300); ok(['play', 'ready'].includes(await st(p)), 'R3 the death card still retries afterwards');
    // started then errored
    await die(p, 0.7, 3); await p.evaluate(() => { window.__mode.rewarded = 'starterr'; window.__S0 = window.__echo.S; }); const hr = !!(await p.$('#rev')); if (hr) await p.click('#rev'); await p.waitForTimeout(LOAD + PLAY + 400);
    const r4 = await p.evaluate(() => ({ st: window.__echo.state, revived: !!window.__echo.S.revived, toast: (document.querySelector('.toast') || {}).textContent }));
    ok(hr && r4.st === 'dead' && !r4.revived, `R4 rewarded that starts then errors never revives (${JSON.stringify(r4)})`);
    ok(p.errs.length === 0, 'R 0 page errors ' + p.errs.join(' | ')); await p.context().close(); }
  // C. adsDisabled / adblock: from a midgame break and from a rewarded request
  for (const code of ['adsDisabled', 'adblock']) {
    const p = await open('desktop', 0); await p.evaluate(c => { window.__mode.midgame = c; }, code); await makeDue(p); await p.click('#map'); await p.waitForTimeout(LOAD + 500);
    const s1 = await p.evaluate(() => window.__echo.adStatus ? window.__echo.adStatus() : '?'); await die(p, 0.6); const rev = !!(await p.$('#rev'));
    await p.evaluate(() => { window.__log.length = 0; window.__poff += 400000; }); await win(p, 5); await win(p, 6); await p.click('#map'); await p.waitForTimeout(LOAD + 500);
    const reqs = await p.evaluate(() => window.__log.filter(x => x[1] === 'request').length); const s2 = await st(p);
    ok(!rev && reqs === 0 && s2 === 'map', `C ${code} on a midgame: ads off for the session (status ${s1}, offer ${rev}, later requests ${reqs}, went to ${s2})`);
    await p.context().close();
    // rewarded path: an ad plays first, then the rewarded request reports the code
    const q = await open('desktop', 0); await makeDue(q); await q.click('#map'); await q.waitForTimeout(LOAD + PLAY + 600); await die(q, 0.6);
    await q.evaluate(c => { window.__mode.rewarded = c; window.__mode.midgame = 'play'; }, code); await q.click('#rev'); await q.waitForTimeout(LOAD + 300);
    const t = await q.evaluate(() => (document.querySelector('.toast') || {}).textContent);
    await q.evaluate(() => { window.__log.length = 0; window.__poff += 400000; }); await win(q, 5); await win(q, 6); await q.click('#map'); await q.waitForTimeout(LOAD + 500);
    const reqs2 = await q.evaluate(() => window.__log.filter(x => x[1] === 'request').length); await die(q, 0.6); const rev2 = !!(await q.$('#rev'));
    ok(t === 'No ad right now' && reqs2 === 0 && !rev2, `C ${code} on a rewarded: toast, then ads off for the session (toast ${t}, later requests ${reqs2}, offer ${rev2})`);
    await q.context().close();
  }
  // D. device type drives the touch UI; Escape not bound; P pauses; pause button on screen
  for (const [dev, touch, block, want] of [['mobile', 0, 0, 'Tap'], ['tablet', 0, 0, 'Tap'], ['desktop', 1, 0, 'Click'], ['desktop', 0, 0, 'Click'], ['nosdk', 1, 1, 'Tap'], ['nosdk', 0, 1, 'Click']]) {
    const ctx = await b.newContext(touch ? { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } });
    const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
    await p.route('**/sdk.crazygames.com/**', r => r.abort()); await p.addInitScript(d => { window.__dev = d; }, dev); if (!block) await p.addInitScript(init, { LOAD, PLAY });
    await p.goto('file://' + path.resolve(dir, 'dist/index.html') + '?e2e'); await p.waitForSelector('#play'); await p.click('#play'); await p.waitForTimeout(300);
    const hint = await p.evaluate(() => (document.querySelector('.hint') || {}).textContent || '');
    await die(p, 0.2); const tap = await p.evaluate(() => (document.querySelector('.death .tap') || {}).textContent || '');
    ok(hint.startsWith(want) && tap.startsWith(want), `D device ${dev}${touch ? ' on a touch phone' : ' on desktop'}: UI says "${want}" (hint "${hint}", card "${tap}")`);
    await p.evaluate(() => { const E = window.__echo; E.playLevel(E.LEVELS[0]); E.doPing(); }); await p.waitForTimeout(300);
    await p.keyboard.press('Escape'); await p.waitForTimeout(150); const s1 = await st(p);
    const pb = await p.evaluate(() => { const e = document.querySelector('#pause'); if (!e) return null; const r = e.getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width, h: r.height, vw: innerWidth, vh: innerHeight }; });
    await p.keyboard.press('KeyP'); await p.waitForTimeout(150); const s2 = await st(p); await p.keyboard.press('Escape'); await p.waitForTimeout(150); const s3 = await st(p); await p.keyboard.press('KeyP'); await p.waitForTimeout(150); const s4 = await st(p);
    ok(s1 === 'play' && s2 === 'paused' && s3 === 'paused' && s4 === 'play', `D ${dev}: Escape does nothing in play (${s1}) or pause (${s3}); P pauses (${s2}) and resumes (${s4})`);
    ok(pb && pb.w >= 24 && pb.x >= 0 && pb.y >= 0 && pb.x + pb.w <= pb.vw && pb.y + pb.h <= pb.vh, `D ${dev}: on-screen pause button inside the viewport (${JSON.stringify(pb)})`);
    if (touch) { await p.tap('#pause'); await p.waitForTimeout(200); ok(await st(p) === 'paused', `D ${dev}: tapping the pause button pauses`); }
    ok(errs.length === 0, `D ${dev}: 0 page errors ${errs.join(' | ')}`); await ctx.close();
  }
  // E. what un-suspends the game audio during a midgame ad: one input of each kind, state read before and after
  for (const [label, act, touch] of [['one key (KeyX) press', p => p.keyboard.press('KeyX'), 0], ['one ArrowUp press', p => p.keyboard.press('ArrowUp'), 0], ['one mouse click on the card backdrop', p => p.mouse.click(640, 60), 0], ['one tap on the card backdrop', p => p.touchscreen.tap(195, 60), 1], ['no input', async () => {}, 0]]) {
    const p = await open(touch ? 'mobile' : 'desktop', touch); await makeDue(p); await openCard(p, 'win');
    await p.evaluate(() => { window.__log.length = 0; }); if (touch) await p.tap('#map'); else await p.click('#map');
    await p.waitForFunction(() => window.__log.some(x => x[1] === 'adStarted'), null, { timeout: 5000 }); await p.waitForTimeout(200);
    const a0 = await audioState(p); await act(p); await p.waitForTimeout(250); const a1 = await audioState(p);
    ok(a1 !== 'running', `E midgame ad playing, ${label}: game AudioContext ${a0} -> ${a1}`); await p.context().close();
  }
  console.log('\nSDK logs per midgame trial:'); for (const l of logs) console.log(l.name + ': ' + l.log);
  await b.close(); console.log(`\n${passes} PASS, ${fails.length} FAIL`); if (fails.length) console.log('FAILED:\n' + fails.join('\n'));
})();
