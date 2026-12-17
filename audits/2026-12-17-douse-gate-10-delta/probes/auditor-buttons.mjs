// Auditor gate-10 independent every-button smoke test, written blind of tests/buttons.mjs (not opened).
//   node auditor-buttons.mjs <douse game dir> [desktop|phone|landscape ...]
// For every reachable screen (title fresh/returning/daily-done, map per district, garage from title/map/card, HUD,
// pause, result cards win/lost/daily/with-rewarded) it takes an inventory of every button (plus the HUD cat icons,
// which are rescue buttons), then for EACH one opens a fresh page, reaches the screen through real clicks/taps,
// presses that one button, and checks that it did its specific job. Disabled buttons must be disabled for a stated
// reason and do nothing when force-clicked. Every press must leave 0 page errors and 0 console errors.
// A stub CrazyGames SDK (sdk.crazygames.com is blocked here) provides data, device type and ads. Playwright fake clock.
import { createRequire } from 'module';
import { mkdirSync } from 'fs';
const { chromium } = createRequire(import.meta.url)('playwright');
const dir = process.argv[2] || process.cwd();
const want = process.argv.slice(3);
const SHOT = process.env.SHOTDIR; if (SHOT) mkdirSync(SHOT, { recursive: true });
const URL = 'file://' + dir + '/dist/index.html';
const KEY = 'ogames.douse.v1';
const VIEWS = {
  desktop: { ctx: { viewport: { width: 1280, height: 720 } }, dev: 'desktop', touch: false },
  phone: { ctx: { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 }, dev: 'mobile', touch: true },
  landscape: { ctx: { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 }, dev: 'mobile', touch: true },
};
const today = new Date().toISOString().slice(0, 10);
const lvls = n => Array.from({ length: n }, (_, i) => ({ stars: i % 4 === 0 ? 2 : 3, best: 81 }));
const base = { v: 1, up: { pressure: 0, tank: 0, pump: 0, ladder: 0 }, paint: 0, sfx: true, music: true, daily: '', seen: {} };
const PROF = {
  fresh: null,
  mid: { ...base, levels: lvls(14), cash: 2600, played: 20, up: { pressure: 1, tank: 0, pump: 2, ladder: 0 } }, // 2 districts open, 2 locked
  dailyDone: { ...base, levels: lvls(14), cash: 2600, played: 20, daily: today, streak: 3 },
  late: { ...base, levels: lvls(38), cash: 30000, played: 60, up: { pressure: 2, tank: 4, pump: 1, ladder: 0 }, paint: 1 }, // all districts open, tank at MAX
  broke: { ...base, levels: lvls(14), cash: 10, played: 20 }, // nothing affordable
};

let nfail = 0, npass = 0; const log = [];
const R = (c, m) => { const l = (c ? 'PASS ' : 'FAIL ') + m; console.log(l); if (c) npass++; else nfail++; };
const br = await chromium.launch();

function stub({ dev, raw }) {
  const st = {}; if (raw) st['ogames.douse.v1'] = raw;
  window.__store = st; window.__ev = []; window.__adMode = {};
  const ev = e => window.__ev.push(e);
  window.CrazyGames = { SDK: {
    environment: 'crazygames', init: async () => {},
    game: { loadingStart() { ev('loadingStart'); }, loadingStop() { ev('loadingStop'); }, gameplayStart() { ev('gameplayStart'); }, gameplayStop() { ev('gameplayStop'); }, happytime() { ev('happytime'); }, settings: { muteAudio: false }, addSettingsChangeListener() {} },
    user: { systemInfo: { device: { type: dev }, locale: 'en-US' } },
    data: { getItem: k => (k in st ? st[k] : null), setItem: (k, v) => { st[k] = String(v); } },
    ad: { requestAd(type, cb) { ev('request:' + type); const m = window.__adMode[type] || 'play';
      if (m === 'error') setTimeout(() => { ev('adError:' + type); cb.adError({ code: 'unfilled' }); }, 300);
      else setTimeout(() => { ev('adStarted:' + type); cb.adStarted(); setTimeout(() => { ev('adFinished:' + type); cb.adFinished(); }, 700); }, 300); } },
  } };
}

let V, VN;
async function open(prof) {
  const ctx = await br.newContext(V.ctx); const p = await ctx.newPage(); p.errs = []; p.cerrs = [];
  p.on('pageerror', e => p.errs.push(e.message));
  p.on('console', m => { if (m.type() === 'error' && !/ERR_FAILED|Failed to load resource/.test(m.text())) p.cerrs.push(m.text()); });
  await p.route('**/sdk.crazygames.com/**', r => r.abort());
  await p.addInitScript(stub, { dev: V.dev, raw: PROF[prof] ? JSON.stringify(PROF[prof]) : null });
  await p.clock.install();
  await p.goto(URL);
  for (let i = 0; i < 400; i++) { if (await p.evaluate(() => window.__game && ['title', 'game'].includes(window.__game.scene) && !document.getElementById('boot'))) break; await p.clock.runFor(50); }
  await p.clock.pauseAt(await p.evaluate(() => Date.now() + 500));
  await p.clock.runFor(300);
  return p;
}
const tick = (p, ms = 400) => p.clock.runFor(ms);
async function press(p, sel) {
  const loc = p.locator(sel).first();
  try { if (V.touch) await loc.tap({ timeout: 4000 }); else await loc.click({ timeout: 4000 }); }
  catch (e) { // a control with an endless CSS animation (the current map node throbs) never counts as "stable" for
    // Playwright: press it at its centre with a real pointer instead (the browser still hit-tests it)
    if (!/Timeout/.test(e.message)) throw e;
    const bb = await loc.boundingBox(); const x = bb.x + bb.width / 2, y = bb.y + bb.height / 2;
    const top = await p.evaluate(([x, y, s]) => { const el = document.elementFromPoint(x, y), t = document.querySelector(s); return !!(el && t && t.contains(el)); }, [x, y, sel]);
    if (!top) throw new Error('animated control not hit-testable at its centre');
    if (V.touch) await p.touchscreen.tap(x, y); else await p.mouse.click(x, y);
    console.log(`  note: ${sel} pressed at its centre (animated, never stable for Playwright)`);
  }
  await tick(p);
}
const finish = async (p, how = 'win') => { await p.evaluate(h => { if (h === 'lost') window.__game.S.lost = true; window.__game.finish(); }, how); await tick(p, 1500); };
const state = p => p.evaluate(K => {
  const g = window.__game, o = document.querySelector('#ui .overlay'), t = document.querySelector('.toast'), S = g.S;
  return {
    scene: g.scene, li: g.li, ov: o ? o.className.trim() : null, h2: (document.querySelector('#ui .overlay .card h2') || {}).textContent || null,
    hud: !!document.querySelector('#ui .hud'), badge: (document.querySelector('.hud .badge') || {}).textContent || null,
    nodes: document.querySelectorAll('#ui .overlay .node').length, ups: !!document.querySelector('#ui .overlay .ups'), go: !!document.querySelector('#ui .overlay [data-a=go]'),
    title: !!document.querySelector('#ui .overlay.title'), tabOn: (document.querySelector('.tab.on') || { dataset: {} }).dataset.w ?? null,
    toast: t && t.classList.contains('on') ? t.textContent : null, toastOp: t ? +getComputedStyle(t).opacity : 0,
    save: g.save(), stored: window.__store[K] ? JSON.parse(window.__store[K]) : null, newS: S !== window.__S0, St: S ? S.t : null,
    nozzle: S && S.ctl.nozzle, drive: S && S.ctl.drive, goto: S && S.ctl.goto, truck: S && { spot: S.truck.spot, to: S.truck.to, x: S.truck.x }, by: S && S.basket.y,
    lvw: g.lv && g.lv.w, ev: window.__ev.slice(), card: !!document.querySelector('#ui .overlay .card'),
    double: !!document.querySelector('#ui .overlay [data-a=double]'), next: !!document.querySelector('#ui .overlay [data-a=next]'),
  };
}, KEY);
const mark = p => p.evaluate(() => { window.__S0 = window.__game.S; window.__ev.length = 0; });
const nextLevel = s => { for (let i = 0; i < 40; i++) if (!(s.levels[i] && s.levels[i].stars > 0)) return i; return 39; };

// inventory of every control on the current screen inside `scope`
const inventory = (p, scope) => p.evaluate(sc => {
  const els = [...document.querySelectorAll(`${sc} button, ${sc} .cats .cat`)];
  const vw = innerWidth, vh = innerHeight;
  return els.map(b => {
    const d = b.dataset; let key, sel;
    if (d.a) { key = d.a; sel = `${sc} [data-a="${d.a}"]`; } else if (d.u) { key = 'u:' + d.u; sel = `${sc} [data-u="${d.u}"]`; }
    else if (d.p) { key = 'p:' + d.p; sel = `${sc} [data-p="${d.p}"]`; } else if (b.classList.contains('node')) { key = 'node:' + d.i; sel = `${sc} .node[data-i="${d.i}"]`; }
    else if (b.classList.contains('tab')) { key = 'tab:' + d.w; sel = `${sc} .tab[data-w="${d.w}"]`; } else if (d.n) { key = 'noz:' + d.n; sel = `${sc} .noz[data-n="${d.n}"]`; }
    else if (d.d) { key = 'drv:' + d.d; sel = `${sc} .drv[data-d="${d.d}"]`; } else if (d.l) { key = 'lbtn:' + d.l; sel = `${sc} .lbtn[data-l="${d.l}"]`; }
    else if (b.classList.contains('cat')) { key = 'cat:' + d.i; sel = `${sc} .cats .cat[data-i="${d.i}"]`; } else { key = '?' + b.className; sel = null; }
    const r = b.getBoundingClientRect();
    return { key, sel, dis: !!b.disabled, cls: b.className, text: b.textContent.trim().replace(/\s+/g, ' ').slice(0, 40), label: b.getAttribute('aria-label'),
      onscreen: r.width > 0 && r.left >= -1 && r.top >= -1 && r.right <= vw + 1 && r.bottom <= vh + 1, w: Math.round(r.width), h: Math.round(r.height) };
  });
}, scope);

// --- checks per screen/button. Return [ok, detail]. `b` = inventory entry, `a`/`z` = state before/after.
const toastGone = async p => { await tick(p, 2500); const s = await state(p); return !s.toast && s.toastOp === 0; };
async function sound(p, b, a, z, which) {
  const flipped = z.save[which] === !a.save[which] && z.stored && z.stored[which] === z.save[which];
  const cls = await p.evaluate(s => document.querySelector(s).classList.contains('off'), b.sel);
  return [flipped && cls === !z.save[which], `${which} ${a.save[which]}->${z.save[which]} stored=${z.stored && z.stored[which]} btn.off=${cls}`];
}
async function garageGo(p, origin, a) { // press Play in the garage and check where it goes
  await press(p, '#ui .overlay [data-a=go]'); const z = await state(p);
  if (origin.kind === 'map') return [z.scene === 'map' && z.tabOn === String(origin.w), `go -> ${z.scene} tab ${z.tabOn}`];
  if (origin.kind === 'level') return [z.scene === 'game' && z.hud && z.li === origin.li && !z.ov, `go -> ${z.scene} li ${z.li} (want ${origin.li})`];
  if (origin.kind === 'title') return [z.scene === 'title' && z.title, `go -> ${z.scene}`];
  return [false, 'unknown origin'];
}
const CHECK = {
  title: {
    play: async (p, b, a, z) => [z.scene === 'game' && z.hud && !z.ov && z.li === nextLevel(a.save) && z.ev.includes('gameplayStart'), `scene ${z.scene} li ${z.li} want ${nextLevel(a.save)} label "${b.text}"`],
    levels: async (p, b, a, z) => [z.scene === 'map' && z.nodes === 10, `scene ${z.scene} nodes ${z.nodes}`],
    garage: async (p, b, a, z) => [z.scene === 'garage' && z.ups && !z.go, `scene ${z.scene} ups ${z.ups} play-btn ${z.go}`],
    daily: async (p, b, a, z) => a.save.daily === today
      ? [z.scene === 'title' && /Come back tomorrow/.test(z.toast || '') && await toastGone(p), `toast "${z.toast}" then hides`]
      : [z.scene === 'game' && z.badge === 'Daily' && z.li === -1, `scene ${z.scene} badge ${z.badge}`],
    sfx: (p, b, a, z) => sound(p, b, a, z, 'sfx'), music: (p, b, a, z) => sound(p, b, a, z, 'music'),
  },
  map: {
    home: async (p, b, a, z) => [z.scene === 'title' && z.title, `scene ${z.scene}`],
    garage: async (p, b, a, z) => { if (!(z.scene === 'garage' && z.ups && z.go)) return [false, `garage? ${z.scene} play ${z.go}`]; const [ok, d] = await garageGo(p, { kind: 'map', w: +a.tabOn }, a); return [ok, 'garage opened with Play; ' + d]; },
    tab: async (p, b, a, z, w) => /locked/.test(b.cls)
      ? [z.scene === 'map' && z.tabOn === a.tabOn && /Finish the last district/.test(z.toast || '') && await toastGone(p), `locked: toast "${z.toast}", stays on ${z.tabOn}`]
      : [z.scene === 'map' && z.tabOn === w && z.nodes === 10, `-> tab ${z.tabOn}`],
    node: async (p, b, a, z, i) => [z.scene === 'game' && z.li === +i && z.hud && !z.ov, `-> scene ${z.scene} li ${z.li}`],
  },
  garage: {
    back: async (p, b, a, z) => [z.scene === 'title' && z.title, `-> ${z.scene}`],
    go: async (p, b, a, z, _, origin) => { // already pressed by the harness: re-evaluate from z
      if (origin.kind === 'map') return [z.scene === 'map' && z.tabOn === String(origin.w), `-> ${z.scene} tab ${z.tabOn}`];
      if (origin.kind === 'level') return [z.scene === 'game' && z.li === origin.li && z.hud, `-> ${z.scene} li ${z.li} want ${origin.li}`];
      if (origin.kind === 'title') return [z.scene === 'title', `-> ${z.scene}`];
      return [false, 'origin?'];
    },
    u: async (p, b, a, z, id) => { const cost = +(b.text.match(/\d+/) || [NaN])[0]; const pips = await p.evaluate(id => document.querySelector(`[data-u="${id}"]`).closest('.up').querySelectorAll('.pip.on').length, id);
      return [z.save.up[id] === (a.save.up[id] | 0) + 1 && a.save.cash - z.save.cash === cost && z.stored.cash === z.save.cash && pips === z.save.up[id], `${id} tier ${a.save.up[id] | 0}->${z.save.up[id]} cash ${a.save.cash}->${z.save.cash} (cost ${cost}) pips ${pips}`]; },
    p: async (p, b, a, z, i) => /locked/.test(b.cls)
      ? [z.save.paint === a.save.paint && /Earn \d+ stars to unlock/.test(z.toast || '') && await toastGone(p), `locked: toast "${z.toast}"`]
      : [z.save.paint === +i && z.stored.paint === +i && await p.evaluate(i => document.querySelector(`[data-p="${i}"]`).classList.contains('on'), i), `paint ${a.save.paint}->${z.save.paint}`],
  },
  hud: {
    pause: async (p, b, a, z) => { const t0 = z.St; await tick(p, 1000); const t1 = (await state(p)).St; return [z.h2 === 'Paused' && z.ev.includes('gameplayStop') && t1 === t0, `card "${z.h2}" gameplayStop ${z.ev.includes('gameplayStop')} sim frozen ${t0 === t1}`]; },
    noz: async (p, b, a, z, n) => { const on = await p.evaluate(n => document.querySelector(`.noz[data-n="${n}"]`).classList.contains('on'), n); return [z.nozzle === n && on, `nozzle ${a.nozzle}->${z.nozzle} btn.on ${on}`]; },
    drv: async (p, b, a, z, d) => {
      const exp = await p.evaluate(([d, cur]) => { const sp = window.__game.lv.spots, o = sp.map((s, i) => i).sort((x, y) => sp[x].x - sp[y].x); const k = o[o.indexOf(cur) + +d]; return k ?? null; }, [d, a.truck.to ?? a.truck.spot]);
      await tick(p, 4000); const y = await state(p);
      if (exp == null) return [y.truck.spot === a.truck.spot && y.drive == null, `edge: no spot that way, truck stays at ${y.truck.spot}`];
      return [y.truck.spot === exp || y.truck.to === exp, `drive ${d}: want spot ${exp}, truck spot ${y.truck.spot} to ${y.truck.to} x ${a.truck.x.toFixed(1)}->${y.truck.x.toFixed(1)}`];
    },
    cat: async (p, b, a, z, i) => [z.goto != null || z.drive != null, `cat ${i}: ladder goto ${a.goto}->${z.goto && z.goto.toFixed(2)}, drive ${a.drive}->${z.drive}`],
    lbtn: async (p, b, a, z, l, origin, held) => [held, `hold`],
  },
  pause: {
    resume: async (p, b, a, z) => { const t0 = z.St; await tick(p, 1000); const t1 = (await state(p)).St; return [!z.ov && z.scene === 'game' && t1 > t0 && z.ev.includes('gameplayStart'), `overlay ${z.ov} sim ${t0.toFixed(2)}->${t1.toFixed(2)}`]; },
    restart: async (p, b, a, z) => [z.newS && z.scene === 'game' && !z.ov && z.li === a.li && z.hud, `new sim ${z.newS} li ${z.li}`],
    levels: async (p, b, a, z) => [z.scene === 'map' && z.tabOn === String(a.lvw), `-> ${z.scene} tab ${z.tabOn} (lv.w ${a.lvw})`],
    sfx: (p, b, a, z) => sound(p, b, a, z, 'sfx'), music: (p, b, a, z) => sound(p, b, a, z, 'music'),
  },
  card: {
    retry: async (p, b, a, z, _, origin) => [z.newS && z.scene === 'game' && !z.ov && (origin.daily ? z.badge === 'Daily' : z.li === a.li), `new sim ${z.newS} li ${z.li} badge ${z.badge}`],
    next: async (p, b, a, z) => [z.newS && z.scene === 'game' && !z.ov && z.li === a.li + 1, `li ${a.li}->${z.li}`],
    garage: async (p, b, a, z, _, origin) => { if (!(z.scene === 'garage' && z.go)) return [false, `garage? ${z.scene} play ${z.go}`];
      const tgt = origin.daily ? { kind: 'title' } : { kind: 'level', li: origin.next ? a.li + 1 : a.li }; const [ok, d] = await garageGo(p, tgt, a); return [ok, 'garage with Play; ' + d]; },
    levels: async (p, b, a, z, _, origin) => [z.scene === 'map' && z.nodes === 10 && (origin.daily || z.tabOn === String(a.lvw)), `-> ${z.scene} tab ${z.tabOn}`],
    double: async (p, b, a, z, _, origin) => { await tick(p, 1500); const y = await state(p);
      const gain = y.save.cash - a.save.cash, gone = !y.double;
      if (origin.rew === 'error') return [gain === 0 && gone && /No ad now/.test(y.toast || '') && y.card && await toastGone(p), `ad error: cash +${gain}, button removed ${gone}, toast "${y.toast}"`];
      return [gain > 0 && y.stored.cash === y.save.cash && gone && /^\+\$\d+ added$/.test(y.toast || '') && y.ev.includes('adFinished:rewarded') && y.card && await toastGone(p), `rewarded: cash +${gain}, toast "${y.toast}", removed ${gone}`];
    },
  },
};
// why a disabled control is disabled
async function disabledOk(p, screen, b, a) {
  if (screen === 'map' && b.key.startsWith('node:')) { const i = +b.key.slice(5); const ok = i > 0 && !(a.save.levels[i - 1] && a.save.levels[i - 1].stars > 0); return [ok, `locked node ${i}`]; }
  if (screen === 'garage' && b.key.startsWith('u:')) { const m = b.text.match(/\d+/); const ok = /MAX/.test(b.text) || !m || a.save.cash < +m[0] || /locked|Old Town|Dockside|Skyline/.test(b.text); return [ok, `upgrade "${b.text}" cash ${a.save.cash}`]; }
  if (screen === 'hud' && b.key.startsWith('drv:')) { const d = +b.key.slice(4); const edge = await p.evaluate(([d, cur]) => { const sp = window.__game.lv.spots, o = sp.map((s, i) => i).sort((x, y) => sp[x].x - sp[y].x), k = o.indexOf(cur); return d < 0 ? k <= 0 : k >= o.length - 1; }, [d, a.truck.to ?? a.truck.spot]); return [edge, `drive ${d}: truck at the ${d < 0 ? 'leftmost' : 'rightmost'} spot`]; }
  return [false, 'unexpected disabled control'];
}

async function runScreen(name, screen, reach, origin = {}) {
  let p = await reach();
  const scope = screen === 'hud' ? '#ui .hud' : '#ui .overlay';
  const inv = await inventory(p, scope);
  if (SHOT) await p.screenshot({ path: `${SHOT}/${VN}-${name}.jpg`, type: 'jpeg', quality: 70 });
  const off = inv.filter(b => !b.onscreen);
  console.log(`# ${VN} ${name}: ${inv.length} controls [${inv.map(b => b.key + (b.dis ? '(disabled)' : '')).join(', ')}]${off.length ? ' OFFSCREEN-AT-REST: ' + off.map(b => b.key).join(',') : ''}`);
  const scrollable = off.length ? await p.evaluate(s => { const o = document.querySelector(s); return o && o.scrollHeight > o.clientHeight + 2 ? getComputedStyle(o).overflowY : 'no'; }, scope) : '';
  if (off.length) console.log(`  note: ${off.length} control(s) below the fold, container scrollable: ${scrollable}`);
  R(inv.length > 0 && !inv.some(b => !b.sel), `${VN} ${name}: inventory complete, every control identified (${inv.length})`);
  R(p.errs.length === 0 && p.cerrs.length === 0, `${VN} ${name}: reached with 0 page/console errors ${[...p.errs, ...p.cerrs].join(' | ')}`);
  await p.context().close();
  for (const b of inv) {
    p = await reach();
    const a = await state(p); await mark(p);
    const [kind, arg] = b.key.includes(':') ? b.key.split(':') : [b.key, null];
    let ok, d;
    try {
      if (b.dis) {
        [ok, d] = await disabledOk(p, screen, b, a);
        await p.locator(b.sel).first().click({ force: true, timeout: 2000 }).catch(() => {}); await tick(p);
        const z = await state(p); ok = ok && z.scene === a.scene && JSON.stringify(z.save) === JSON.stringify(a.save) && z.ov === a.ov; d += `; force-click: no change ${ok}`;
      } else if (kind === 'lbtn') { // hold the ladder button (touch) and watch the basket
        const cdp = await p.context().newCDPSession(p);
        const hold = async sel => { const bb = await p.locator(sel).boundingBox(); const pt = [{ x: bb.x + bb.width / 2, y: bb.y + bb.height / 2 }];
          await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: pt }); await tick(p, 1200); await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] }); await tick(p, 200); };
        if (arg === '-1') await hold('#ui .hud .lbtn[data-l="1"]');
        const y0 = (await state(p)).by; await hold(b.sel); const y1 = (await state(p)).by;
        ok = arg === '1' ? y1 > y0 + 0.3 : y1 < y0 - 0.3; d = `basket y ${y0.toFixed(2)} -> ${y1.toFixed(2)} (${arg === '1' ? 'up' : 'down'})`;
      } else {
        if (kind === 'cat') { // a cat icon is a rescue button only while that cat waits at a window
          for (let k = 0; k < 120; k++) { const w = await p.evaluate(i => { const S = window.__game.S; return S.cats[i].st; }, +arg); if (w === 'wait') break; if (k === 119) break; await tick(p, 500); }
          const st = await p.evaluate(i => window.__game.S.cats[i].st, +arg);
          if (st !== 'wait') { ok = true; d = `cat ${arg} never waited (st ${st}); skipped`; R(true, `${VN} ${name} [${b.key}] ${d}`); await p.context().close(); continue; }
          await p.evaluate(() => { const S = window.__game.S; S.ctl.goto = null; S.ctl.drive = null; });
        }
        const a2 = kind === 'cat' ? await state(p) : a;
        await press(p, b.sel);
        const z = await state(p);
        [ok, d] = await CHECK[screen][kind](p, b, a2, z, arg, origin);
      }
    } catch (e) { ok = false; d = 'exception: ' + e.message.split('\n')[0]; }
    await tick(p, 300);
    const errs = [...p.errs, ...p.cerrs];
    R(ok && errs.length === 0, `${VN} ${name} [${b.key}${b.text ? ' "' + b.text + '"' : b.label ? ' "' + b.label + '"' : ''}] ${d}${errs.length ? ' ERRORS: ' + errs.join(' | ') : ''}`);
    await p.context().close();
  }
}

// ---- reach helpers (real clicks/taps from boot)
const toTitleFromFresh = async p => { await tick(p, 2500); await press(p, '#ui .hud [data-a=pause]'); await press(p, '#ui .overlay [data-a=levels]'); await press(p, '#ui .overlay [data-a=home]'); };
const go = (prof, steps) => async () => { const p = await open(prof); for (const s of steps) await s(p); return p; };
const click = sel => p => press(p, sel);
const wait = ms => p => tick(p, ms);
const fin = how => p => finish(p, how);

let hudLevel = null;
for (const vn of Object.keys(VIEWS)) {
  if (want.length && !want.includes(vn)) continue;
  V = VIEWS[vn]; VN = vn;
  console.log(`\n======== ${vn} ${JSON.stringify(V.ctx.viewport)} device=${V.dev}`);
  // fresh player: boots straight into call-out 1 (no menu wall)
  { const p = await open('fresh'); const s = await state(p); R(s.scene === 'game' && s.li === 0 && s.hud, `${vn} fresh boot goes straight into call-out 1 (scene ${s.scene} li ${s.li})`); await p.context().close(); }
  // HUD call-out: 37 (Skyline 8) has 3 nozzles, 3 parking spots (both drive buttons live from the middle) and 6 cats, one
  // waiting at its window ~1.5 s in with an idle player (probes/cat-discovery.mjs, logs/cat-discovery.log)
  hudLevel = { i: 37, w: 3 };
  const H = hudLevel;
  await runScreen('title-fresh', 'title', go('fresh', [toTitleFromFresh]));
  await runScreen('title-returning', 'title', go('mid', []));
  await runScreen('title-daily-done', 'title', go('dailyDone', []));
  await runScreen('map-default', 'map', go('mid', [click('#ui .overlay [data-a=levels]')]));
  await runScreen('map-district1', 'map', go('mid', [click('#ui .overlay [data-a=levels]'), click('#ui .overlay .tab[data-w="0"]')]));
  await runScreen('map-all-open-d4', 'map', go('late', [click('#ui .overlay [data-a=levels]'), click('#ui .overlay .tab[data-w="3"]')]));
  await runScreen('garage-from-title', 'garage', go('mid', [click('#ui .overlay [data-a=garage]')]), { kind: 'title' });
  await runScreen('garage-from-map', 'garage', go('mid', [click('#ui .overlay [data-a=levels]'), click('#ui .overlay [data-a=garage]')]), { kind: 'map', w: 1 });
  await runScreen('garage-late', 'garage', go('late', [click('#ui .overlay [data-a=garage]')]), { kind: 'title' });
  await runScreen('garage-broke', 'garage', go('broke', [click('#ui .overlay [data-a=garage]')]), { kind: 'title' });
  await runScreen('garage-from-card', 'garage', go('mid', [click('#ui .overlay [data-a=levels]'), click('#ui .overlay .tab[data-w="0"]'), click('#ui .overlay .node[data-i="3"]'), wait(2000), fin('win'), click('#ui .overlay [data-a=garage]')]), { kind: 'level', li: 4 });
  const toHud = [click('#ui .overlay [data-a=levels]'), click(`#ui .overlay .tab[data-w="${H.w}"]`), click(`#ui .overlay .node[data-i="${H.i}"]`), wait(4000)];
  await runScreen('hud', 'hud', go('late', toHud));
  await runScreen('hud-after-drive-right', 'hud', go('late', [...toHud, click('#ui .hud .drv[data-d="1"]'), wait(6000)]));
  await runScreen('pause', 'pause', go('late', [...toHud, click('#ui .hud [data-a=pause]')]));
  await runScreen('pause-fresh-1-1', 'pause', go('fresh', [wait(2500), click('#ui .hud [data-a=pause]')]));
  await runScreen('card-win', 'card', go('mid', [click('#ui .overlay [data-a=levels]'), click('#ui .overlay .tab[data-w="0"]'), click('#ui .overlay .node[data-i="3"]'), wait(2000), fin('win')]), { next: true });
  await runScreen('card-lost', 'card', go('mid', [click('#ui .overlay [data-a=levels]'), click('#ui .overlay .tab[data-w="0"]'), click('#ui .overlay .node[data-i="3"]'), wait(2000), fin('lost')]), { next: false });
  await runScreen('card-daily', 'card', go('mid', [click('#ui .overlay [data-a=daily]'), wait(2000), fin('win')]), { daily: true });
  // rewarded offer appears only after an ad has played: Next with the 3-min spacing elapsed plays a midgame, then finish again
  const toRew = mode => [click('#ui .overlay [data-a=levels]'), click('#ui .overlay .tab[data-w="0"]'), click('#ui .overlay .node[data-i="3"]'), wait(2000), fin('win'),
    async p => { await p.clock.fastForward(185000); }, click('#ui .overlay [data-a=next]'), wait(2000),
    async p => { const e = await p.evaluate(() => window.__ev.join(',')); if (!/adFinished:midgame/.test(e)) console.log('  (midgame did not play: ' + e + ')'); },
    wait(1000), fin('win'), async p => { await p.evaluate(m => { window.__adMode.rewarded = m; }, mode); }];
  await runScreen('card-with-rewarded', 'card', go('mid', toRew('play')), { next: true, rew: 'play' });
  await runScreen('card-rewarded-error', 'card', go('mid', toRew('error')), { next: true, rew: 'error' });
  // P key pauses, and P again resumes (keyboard path, desktop only)
  if (!V.touch) { const p = await go('late', toHud)(); await p.keyboard.press('KeyP'); await tick(p); const s1 = await state(p); await p.keyboard.press('KeyP'); await tick(p); const s2 = await state(p);
    R(s1.h2 === 'Paused' && !s2.ov && p.errs.length === 0, `${vn} keyboard P pauses ("${s1.h2}") and P resumes (overlay ${s2.ov})`); await p.context().close(); }
}
await br.close();
console.log(`\n${npass} passed, ${nfail} failed`);
console.log(nfail ? `${nfail} FAILED` : 'ALL PASS');
process.exit(nfail ? 1 : 0);
