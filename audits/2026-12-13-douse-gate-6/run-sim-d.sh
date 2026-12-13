# Auditor gate 6, sim batch D (core 4): earlier-gate checks
P=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/probes; L=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/logs
G=/tmp/g6new/ventures/o-games/games/douse; SH=/tmp/g6shim; cd $P
node probe-idle.mjs $G $(seq -s, 1 40) > $L/probe-idle.log 2>&1
node probe-arrival.mjs $G > $L/probe-arrival.log 2>&1
node probe-daily.mjs $G > $L/probe-daily.log 2>&1
node probe-3star.mjs $G 10 > $L/probe-3star.log 2>&1
SEEDBASE=5 node probe-3star.mjs $SH 10 > $L/probe-3star-seedbase5.log 2>&1
SEEDBASE=9 node probe-3star.mjs $SH 10 > $L/probe-3star-seedbase9.log 2>&1
node probe-3star-wide.mjs $G 30 26,16,23 > $L/probe-3star-wide.log 2>&1
SEEDBASE=5 node probe-3star-wide.mjs $SH 30 26 > $L/probe-3star-wide-3-7-seedbase5.log 2>&1
node probe-bookshop.mjs $G 30 > $L/probe-bookshop.log 2>&1
for d in 0 3 10; do node probe-counter.mjs $G $d > $L/probe-counter-d$d.log 2>&1; done
for d in 1 3 8; do node probe-counter-drive.mjs $G $d > $L/probe-counter-drive-d$d.log 2>&1; done
node probe-bdcount.mjs $G 30 > $L/probe-bdcount.log 2>&1
node probe-glass4.mjs $G 200 0.6 > $L/probe-glass4-s0.6.log 2>&1
node probe-glass4.mjs $G 200 1 > $L/probe-glass4-s1.log 2>&1
node probe-novice.mjs $G 30 > $L/probe-novice-n30.log 2>&1
echo DONE > $L/simD.done
