cd /tmp/douse-g5/ventures/o-games/games/douse && node tests/e2e.mjs > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/builder-e2e.log 2>&1
cd /tmp/douse-g5/ventures/o-games/games/douse && for i in 1 2 3 4 5; do node tests/touch-1-9.cjs >> /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/builder-touch.log 2>&1; done
cd /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/probes
node probe-ui3.cjs /tmp/douse-g5/ventures/o-games/games/douse /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/shots > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/probe-ui3.log 2>&1
node probe-portrait.cjs /tmp/douse-g5/ventures/o-games/games/douse > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/probe-portrait.log 2>&1
node probe-tickmeter.cjs /tmp/douse-g5/ventures/o-games/games/douse /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/shots > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/probe-tickmeter.log 2>&1
node probe-firsthint4.cjs /tmp/douse-g5/ventures/o-games/games/douse /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/shots 1280 720 0 > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/probe-firsthint4-desk.log 2>&1
node probe-firsthint4.cjs /tmp/douse-g5/ventures/o-games/games/douse /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/shots 390 844 1 > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/probe-firsthint4-phone.log 2>&1
node probe-catpx.cjs /tmp/douse-g5/ventures/o-games/games/douse /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/shots > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/probe-catpx.log 2>&1
node probe-failing.cjs /tmp/douse-g5/ventures/o-games/games/douse /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/shots 38 > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/probe-failing.log 2>&1
cd /tmp/douse-g5/ventures/o-games/games/douse && node tools/probe-tickdom.cjs > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/builder-tickdom.log 2>&1
echo DONE > /home/user/studio-o-hq/audits/2026-12-12-douse-gate-5/logs/browser1.done
