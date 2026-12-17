// Builder copy of the gate-2 probe-sdk.cjs with two intended gate-3 changes: the rewarded offer now needs an ad to have
// played first (so #rev is clicked only if shown), and Escape no longer pauses (KeyP is used).
// Auditor probe: CrazyGames SDK v3 call order with a logging stub, saves through the data module, ad placement, touch ping timing.
// node probe-sdk.cjs <gameDir>
const { chromium } = require('playwright'); const path = require('path');
const STUB = `window.__log=[];const L=(...a)=>{window.__log.push([+(performance.now()/1000).toFixed(2),...a]);};const store={};
window.CrazyGames={SDK:{init:async()=>L('init'),environment:'local',
 game:{loadingStart:()=>L('loadingStart'),loadingStop:()=>L('loadingStop'),gameplayStart:()=>L('gameplayStart'),gameplayStop:()=>L('gameplayStop'),happytime:()=>L('happytime'),settings:{muteAudio:false},addSettingsChangeListener:f=>{window.__setf=f;}},
 ad:{requestAd:(t,cb)=>{L('requestAd',t);setTimeout(()=>{cb.adStarted&&cb.adStarted();setTimeout(()=>cb.adFinished&&cb.adFinished(),300);},50);}},
 data:{getItem:k=>{L('data.getItem',k);return store[k]||null;},setItem:(k,v)=>{L('data.setItem',k,v.length);store[k]=v;}},
 user:{systemInfo:{device:{type:'desktop'}}}}};`;
(async () => {
  const dir = process.argv[2]; const b = await chromium.launch();
  for (const touch of [false, true]) {
    const ctx = await b.newContext({ viewport: touch ? { width: 390, height: 844 } : { width: 1280, height: 720 }, hasTouch: touch, isMobile: touch });
    const p = await ctx.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
    await p.route('**/sdk.crazygames.com/**', r => r.fulfill({ contentType: 'application/javascript', body: STUB }));
    const t0 = Date.now(); await p.goto('file://' + path.resolve(dir, 'dist/index.html')); await p.waitForSelector('#play'); const tReady = Date.now() - t0;
    const E = (f, a) => p.evaluate(f, a);
    if (touch) await p.tap('#play'); else await p.click('#play'); await p.waitForTimeout(300);
    // first input
    if (touch) await p.touchscreen.tap(195, 500); else await p.keyboard.press('Space');
    await p.waitForTimeout(300);
    const before = await E(() => window.__echo.S.pingsUsed);
    // a quick tap mid-flight (touch: fires on release), then a 400 ms hold (should not ping), then a second finger
    let tapRes = null;
    if (touch) {
      const cdp = await ctx.newCDPSession(p);
      const tp = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
      await tp('touchStart', [{ x: 195, y: 500, id: 1 }]); const downP = await E(() => window.__echo.S.pingsUsed);
      await p.waitForTimeout(80); await tp('touchEnd', []); await p.waitForTimeout(50); const upP = await E(() => window.__echo.S.pingsUsed);
      await p.waitForTimeout(2500);
      await tp('touchStart', [{ x: 195, y: 500, id: 1 }]); await p.waitForTimeout(400); await tp('touchEnd', []); await p.waitForTimeout(50); const holdP = await E(() => window.__echo.S.pingsUsed);
      await tp('touchStart', [{ x: 195, y: 500, id: 1 }]); await p.waitForTimeout(30); const a = await E(() => window.__echo.S.pingsUsed);
      await tp('touchMove', [{ x: 195, y: 500, id: 1 }, { x: 250, y: 300, id: 2 }]); await tp('touchStart', [{ x: 195, y: 500, id: 1 }, { x: 250, y: 300, id: 2 }]); await p.waitForTimeout(30); const bb = await E(() => window.__echo.S.pingsUsed);
      await tp('touchEnd', []);
      tapRes = { pingsBefore: before, onTouchDown: downP, afterRelease80ms: upP, after400msHold: holdP, secondFingerBefore: a, secondFingerAfter: bb };
    }
    // die (steer into ceiling), check revive offer, retry, die again past 30%, go to map
    const die = async () => { await E(() => { const E = window.__echo; window.__k = setInterval(() => E.setTarget(0), 10); }); await p.waitForFunction(() => window.__echo.state === 'dead', null, { timeout: 30000 }); await E(() => clearInterval(window.__k)); await p.waitForTimeout(600); };
    await die();
    const rev1 = await E(() => !!document.querySelector('#rev'));
    // retry timing: from death to the 'ready' state, then to flying
    const dT = await E(() => new Promise(res => { const t = performance.now(); document.querySelector('.death').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true })); res(performance.now() - t); }));
    const st1 = await E(() => window.__echo.state);
    // fly to >30% with an omni autopilot on 1-1, then die
    await E(() => { const E = window.__echo; E.doPing(); window.__a = setInterval(() => { const S = E.S; if (!S || S.done) return; const c = S.cave, u = S.bat.u + 70; E.setTarget((c.T(u) + c.B(u)) / 2); if (S.t % 1.4 < 0.03) E.doPing(); }, 16); });
    await p.waitForFunction(() => window.__echo.S.bat.u / window.__echo.S.cave.len > 0.4, null, { timeout: 30000 }); await E(() => clearInterval(window.__a));
    await die();
    const rev2 = await E(() => !!document.querySelector('#rev'));
    if (rev2) await p.click('#rev'); await p.waitForTimeout(800); const afterRev = await E(() => window.__echo.state);
    await p.keyboard.press(afterRev === 'play' ? 'KeyP' : 'KeyQ'); await p.waitForTimeout(200); await p.click('#map'); await p.waitForTimeout(800);
    const log = await E(() => window.__log);
    console.log(JSON.stringify({ size: touch ? '390x844 touch' : '1280x720 mouse', titleInteractiveMs: tReady, stateAfterRetryTap: st1, retryHandlerMs: +dT.toFixed(1), reviveOfferedAt10pct: rev1, reviveOfferedPast30pct: rev2, stateAfterRevive: afterRev, touch: tapRes, errors: errs }));
    console.log('SDK log: ' + log.map(x => x.slice(0, 3).join(':')).join(' | '));
    await ctx.close();
  }
  await b.close();
})();
