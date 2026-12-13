# Auditor gate 6, browser batch B: earlier-gate browser probes + extra desk literal runs (starts after batch A)
P=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/probes; L=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/logs; S=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/shots
G=/tmp/g6new/ventures/o-games/games/douse; O=/tmp/g6old/ventures/o-games/games/douse
while [ ! -f $L/browserA.done ]; do sleep 10; done
cd $P
node probe-literal-browser.cjs $G $S/extra 1280 720 0 arc 10 > $L/probe-literal-browser-desk-arc-extra10.log 2>&1
node probe-portrait.cjs $G > $L/probe-portrait.log 2>&1
node probe-ui3.cjs $G $S > $L/probe-ui3.log 2>&1
node probe-tickmeter.cjs $G $S > $L/probe-tickmeter.log 2>&1
node probe-firsthint4.cjs $G $S 1280 720 0 > $L/probe-firsthint4-desk.log 2>&1
node probe-firsthint4.cjs $G $S 390 844 1 > $L/probe-firsthint4-phone.log 2>&1
node probe-catpx.cjs $G $S > $L/probe-catpx.log 2>&1
node probe-failing.cjs $G $S 38 > $L/probe-failing.log 2>&1
node probe-load.cjs $G > $L/probe-load.log 2>&1
cd $G && node tests/e2e.mjs > $L/builder-e2e.log 2>&1
for i in 1 2 3 4 5; do node tests/touch-1-9.cjs >> $L/builder-touch.log 2>&1; done
node tools/probe-tickdom.cjs > $L/builder-tickdom.log 2>&1
echo DONE > $L/browserB.done
