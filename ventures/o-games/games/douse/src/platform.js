// CrazyGames SDK v3 wrapper with safe fallbacks (works offline, on localhost and on other hosts).
let sdk = null, env = 'disabled';
let playing = false;
const listeners = [];

export async function initPlatform() {
  try {
    if (window.CrazyGames && window.CrazyGames.SDK) {
      await window.CrazyGames.SDK.init();
      env = window.CrazyGames.SDK.environment;
      if (env !== 'disabled') sdk = window.CrazyGames.SDK;
    }
  } catch (e) { sdk = null; }
  if (sdk) {
    try { sdk.game.addSettingsChangeListener(s => listeners.forEach(f => f(s))); } catch (e) {}
  }
  return env;
}
export const platformEnv = () => env;
export function loadingStart() { try { sdk && sdk.game.loadingStart(); } catch (e) {} }
export function loadingStop() { try { sdk && sdk.game.loadingStop(); } catch (e) {} }
export function gameplayStart() { if (playing) return; playing = true; try { sdk && sdk.game.gameplayStart(); } catch (e) {} }
export function gameplayStop() { if (!playing) return; playing = false; try { sdk && sdk.game.gameplayStop(); } catch (e) {} }
export function happytime() { try { sdk && sdk.game.happytime(); } catch (e) {} }
export function sdkMuted() { try { return !!(sdk && sdk.game.settings && sdk.game.settings.muteAudio); } catch (e) { return false; } }
export function onSettings(f) { listeners.push(f); }
export function locale() {
  try { const l = sdk && sdk.user && sdk.user.systemInfo && sdk.user.systemInfo.locale; if (l) return l; } catch (e) {}
  return navigator.language || 'en';
}
// Device type from the CrazyGames SDK's system info ('desktop' | 'tablet' | 'mobile'); off the portal, a coarse pointer
// means a touch device (the same test the game used before the SDK check).
export function deviceType() {
  try { const d = sdk && sdk.user && sdk.user.systemInfo && sdk.user.systemInfo.device; if (d && d.type) return d.type; } catch (e) {}
  return matchMedia('(pointer:coarse)').matches ? 'mobile' : 'desktop';
}
export const touchDevice = () => deviceType() !== 'desktop';

// Midgame ad at a natural break. Resolves when play may continue. Never blocks the game if ads fail.
export function midgameAd(onStart, onEnd) {
  return new Promise(res => {
    if (!sdk) return res(false);
    let started = false;
    const end = ok => { if (started) onEnd && onEnd(); res(ok); };
    try {
      sdk.ad.requestAd('midgame', {
        adStarted: () => { started = true; adState = 'ok'; onStart && onStart(); },
        adFinished: () => end(true),
        adError: e => { adErr(e); end(false); },
      });
    } catch (e) { res(false); }
  });
}

// Save data: SDK data module on CrazyGames (synced to the account), localStorage elsewhere.
const KEY = 'ogames.douse.v1';
export function loadData() {
  try {
    const raw = sdk ? sdk.data.getItem(KEY) : localStorage.getItem(KEY);
    return raw ? JSON.parse(raw) : null;
  } catch (e) { return null; }
}
export function saveData(obj) {
  const raw = JSON.stringify(obj);
  try { if (sdk) sdk.data.setItem(KEY, raw); else localStorage.setItem(KEY, raw); } catch (e) {}
}

// Ad state for this session. Rewarded offers show only once an ad has actually played ('ok'). An adsDisabled or
// adblock error (Basic Launch, ad blockers) switches ads off for the session, so no ad button ever does nothing.
let adState = 'unknown';
const adErr = e => { const c = e && (e.code || e); if (c === 'adsDisabled' || c === 'adblock') adState = 'off'; return c || 'other'; };
export const adsAvailable = () => !!sdk && adState !== 'off';
export const rewardedAvailable = () => !!sdk && adState === 'ok';
export const adStatus = () => adState;
// Rewarded ad: resolves { ok: true } only if the player watched it to the end, else { ok: false, code } (adError code).
export function rewardedAd(onStart, onEnd) {
  return new Promise(res => {
    if (!sdk) return res({ ok: false, code: 'nosdk' });
    let started = false;
    const end = (ok, code) => { if (started) onEnd && onEnd(); res({ ok, code }); };
    try {
      sdk.ad.requestAd('rewarded', { adStarted: () => { started = true; adState = 'ok'; onStart && onStart(); }, adFinished: () => end(true), adError: e => end(false, adErr(e)) });
    } catch (e) { res({ ok: false, code: 'other' }); }
  });
}
