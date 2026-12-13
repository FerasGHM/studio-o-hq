# Auditor gate 6, browser batch A: gate-5 blockers 1 and 2 (unmodified probes) on the new build, then gate-5 build A/B
P=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/probes; L=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/logs; S=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/shots
G=/tmp/g6new/ventures/o-games/games/douse; O=/tmp/g6old/ventures/o-games/games/douse; cd $P
node probe-literal-browser.cjs $G $S 1280 720 0 arc 5 > $L/probe-literal-browser-desk-arc.log 2>&1
node probe-literal-browser.cjs $G $S 390 844 1 arc 5 > $L/probe-literal-browser-phone-arc.log 2>&1
node probe-literal-browser.cjs $G $S 844 390 1 arc 5 > $L/probe-literal-browser-landscape-arc.log 2>&1
node probe-literal-browser.cjs $G $S 1280 720 0 biggest 5 > $L/probe-literal-browser-desk-biggest.log 2>&1
node probe-tickall.cjs $G > $L/probe-tickall.log 2>&1
node probe-tickall.cjs $O > $L/probe-tickall-gate5build.log 2>&1
echo DONE > $L/browserA.done
