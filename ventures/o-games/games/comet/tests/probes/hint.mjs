// Gate probe: follow the on-screen hint literally on level 1-1.
// A simulated player taps a human reaction time (default 250 ms) after "TAP!" appears. N runs, portrait and landscape.
import { createRequire } from 'module';
const { chromium } = createRequire(import.meta.url)('playwright');
import { fileURLToPath } from 'url';
const root = fileURLToPath(new URL('../../', import.meta.url));
const N = +(process.env.N || 30), RT = +(process.env.RT || 250);
const b = await chromium.launch();
let out = {};
for (const [w, h, tag] of [[390, 844, 'portrait'], [1280, 720, 'landscape']]) {
  let wins = 0;
  for (let i = 0; i < N; i++) {
    const p = await b.newPage({ viewport: { width: w, height: h } });
    await p.route('**/sdk.crazygames.com/**', r => r.abort());
    await p.goto('file://' + root + 'dist/index.html');
    await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
    await p.waitForTimeout(200 + Math.random() * 1500); // arrive at a random phase
    await p.waitForFunction(() => window.__game.cue, null, { timeout: 15000, polling: 16 });
    await p.waitForTimeout(RT + (Math.random() - 0.5) * 100);
    await p.mouse.click(w / 2, h / 2);
    const r = await p.waitForFunction(() => { const s = window.__game.st; return s.done ? 'win' : s.dead ? 'dead' : (s.mode === 'orbit' && s.k > 0 ? 'other' : null); }, null, { timeout: 8000, polling: 16 }).then(x => x.jsonValue()).catch(() => 'timeout');
    if (r === 'win') wins++;
    await p.close();
  }
  out[tag] = `${wins}/${N}`;
}
console.log(JSON.stringify({ probe: 'hint-literal', reactionMs: RT, ...out }));
await b.close();
