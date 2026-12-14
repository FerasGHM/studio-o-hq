// Records CrazyGames preview videos from real gameplay driven by solver routes. node tools/video.cjs
const { chromium } = require('playwright'); const { execSync } = require('child_process'); const fs = require('fs');
// waits come from each level's recorded 3-star route (lv.route, written by tools/assemble.mjs)
const CLIPS = [{ level: 12 }, { level: 45 }, { level: 76 }];
(async () => {
  const b = await chromium.launch();
  for (const [W, H, tag, cover] of [[1920, 1080, 'landscape', 'store/cover-d-landscape.png'], [1080, 1620, 'portrait', 'store/cover-d-portrait.png']]) {
    const parts = [];
    for (const c of CLIPS) {
      const ctx = await b.newContext({ viewport: { width: W, height: H }, recordVideo: { dir: '/tmp/vid', size: { width: W, height: H } } });
      // mark earlier levels done so no first-time hints cover the action
      await ctx.addInitScript(() => { const lv = {}; for (let i = 0; i < 120; i++) lv[i] = { done: true, stars: [false, false, false], best: 100, tries: 1 }; localStorage.setItem('ogames.comet.v1', JSON.stringify({ v: 1, levels: lv, skin: 'spark', endlessBest: 0, sfx: false, music: false, lastLevel: 0 })); });
      const p = await ctx.newPage(); await p.route('**/sdk.crazygames.com/**', r => r.abort());
      const t0 = Date.now();
      await p.goto('file://' + process.cwd() + '/dist/index.html?level=' + c.level);
      await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
      const tStart = (Date.now() - t0) / 1000 + 0.4;
      await p.evaluate(([waits, L]) => new Promise(res => {
        let hop = 0, arrive = 0, wasOrbit = true;
        setTimeout(() => { window.__game.startLevel(L - 1); waits = window.__game.lv.route; window.__game.onStep = st => {
          if (st.mode === 'orbit' && !wasOrbit) arrive = st.t; wasOrbit = st.mode === 'orbit';
          if (st.mode === 'orbit' && hop < waits.length && Math.round((st.t - arrive) * 120) >= waits[hop]) { hop++; window.__game.press(); }
        }; }, 300);
        const chk = () => { const st = window.__game.st; if (st.done) setTimeout(res, 900); else if (st.dead) res(); else requestAnimationFrame(chk); }; setTimeout(chk, 400);
      }), [c.waits, c.level]);
      const ok = await p.evaluate(() => window.__game.st.done);
      const dur = (Date.now() - t0) / 1000;
      await ctx.close(); const vp = await p.video().path();
      console.log(tag, 'level', c.level, ok ? 'cleared' : 'FAILED', dur.toFixed(1) + 's');
      const out = `/tmp/vid/${tag}-${c.level}.mp4`;
      execSync(`ffmpeg -y -loglevel error -ss ${tStart.toFixed(2)} -i ${vp} -t ${Math.min(6.2, dur - tStart).toFixed(2)} -an -vf "fps=30,format=yuv420p" -c:v libx264 -crf 20 ${out}`);
      parts.push(out);
    }
    execSync(`ffmpeg -y -loglevel error -loop 1 -t 1.2 -i ${cover} -vf "scale=${W}:${H},fps=30,format=yuv420p" -c:v libx264 -crf 20 /tmp/vid/${tag}-cover.mp4`);
    fs.writeFileSync('/tmp/vid/list.txt', [`/tmp/vid/${tag}-cover.mp4`, ...parts].map(f => `file '${f}'`).join('\n'));
    execSync(`ffmpeg -y -loglevel error -f concat -safe 0 -i /tmp/vid/list.txt -an -t 20 -c:v libx264 -crf 21 -pix_fmt yuv420p store/preview-${tag}.mp4`);
    console.log('store/preview-' + tag + '.mp4', (fs.statSync('store/preview-' + tag + '.mp4').size / 1e6).toFixed(1) + ' MB');
  }
  await b.close();
})();
