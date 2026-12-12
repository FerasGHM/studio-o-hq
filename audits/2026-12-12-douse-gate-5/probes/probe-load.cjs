// Auditor probe (gate 5): load time over HTTP and the bar's "first input possible within 5 s of interactive".
// Serves dist/ over a local HTTP server; runs (a) no throttle, (b) "slow 4G" (1.6 Mbps down, 150 ms RTT) + CPU x4.
// Measures bytes transferred, DOMContentLoaded, time to scene 'game' (boot screen gone), time until the truck is parked
// (control), and console/page errors. SDK script blocked (not reachable from the sandbox). node probe-load.cjs <gameDir>
const { chromium } = require('playwright'); const http = require('http'); const fs = require('fs'); const path = require('path');
const dir = process.argv[2];
const srv = http.createServer((q, r) => { const f = path.join(dir, 'dist', decodeURIComponent(q.url.split('?')[0])); if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); r.end(); return; }
  const gz = require('zlib').gzipSync(fs.readFileSync(f)); r.writeHead(200, { 'content-type': 'text/html', 'content-encoding': 'gzip' }); r.end(gz); }).listen(8765);
(async () => {
  const b = await chromium.launch();
  for (const [name, net, cpu] of [['no throttle', null, 1], ['slow 4G + cpu x4', { offline: false, downloadThroughput: 1.6e6 / 8, uploadThroughput: 0.75e6 / 8, latency: 150 }, 4]]) {
    for (let run = 0; run < 3; run++) {
      const ctx = await b.newContext({ viewport: { width: 1280, height: 720 } }); const p = await ctx.newPage(); const errs = []; let bytes = 0;
      p.on('pageerror', e => errs.push(e.message)); p.on('console', m => { if (m.type() === 'error' && !/sdk\.crazygames|ERR_FAILED/.test(m.text())) errs.push(m.text()); });
      await p.route('**/sdk.crazygames.com/**', r => r.abort());
      const cdp = await ctx.newCDPSession(p); await cdp.send('Network.enable');
      cdp.on('Network.loadingFinished', e => { bytes += e.encodedDataLength; });
      if (net) await cdp.send('Network.emulateNetworkConditions', net); if (cpu > 1) await cdp.send('Emulation.setCPUThrottlingRate', { rate: cpu });
      const t0 = Date.now(); await p.goto('http://127.0.0.1:8765/index.html?e2e', { waitUntil: 'domcontentloaded' }); const dcl = Date.now() - t0;
      await p.waitForFunction(() => window.__game && window.__game.scene === 'game' && !document.getElementById('boot'), null, { timeout: 30000, polling: 50 }); const game = Date.now() - t0;
      await p.waitForFunction(() => window.__game.S && window.__game.S.truck.to == null && window.__game.S.t > 0.5, null, { timeout: 30000, polling: 50 }); const ctl = Date.now() - t0;
      console.log(`${name} run ${run}: transferred ${(bytes / 1024).toFixed(0)} KB, DOMContentLoaded ${dcl} ms, game scene (boot gone) ${game} ms, truck parked/control ${ctl} ms (control - DCL ${ctl - dcl} ms), errors ${JSON.stringify(errs)}`);
      await ctx.close();
    }
  }
  await b.close(); srv.close();
})();
