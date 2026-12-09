const { chromium } = require('playwright');
const G='/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/index.html';
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 800, height: 450 }, deviceScaleFactor: 2 });
 await p.route('**/sdk.crazygames.com/**', r => r.abort()); await p.goto('file://' + G);
 await p.waitForFunction(() => window.__game && window.__game.scene === 'game');
 await p.evaluate(() => window.__game.startDaily()); await p.waitForTimeout(1500);
 await p.screenshot({ path: '/tmp/a2/shots/daily-800.png' });
 // map district 4 thumbnails with progress unlocked
 await p.evaluate(() => { const s=window.__game.save(); for(let i=0;i<39;i++) s.levels[i]={stars:2,best:80}; window.__game.showMap(3); }); await p.waitForTimeout(400);
 await p.screenshot({ path: '/tmp/a2/shots/map-d4-800.png' });
 await b.close(); })();
