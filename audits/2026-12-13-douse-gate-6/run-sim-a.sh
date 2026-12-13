# Auditor gate 6, sim batch A (core 1): literal + curve default seeds
P=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/probes; L=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/logs
G=/tmp/g6new/ventures/o-games/games/douse; O=/tmp/g6old/ventures/o-games/games/douse; SH=/tmp/g6shim
cd $P
node probe-literal.mjs $G 30 1 ABCDEF > $L/probe-literal-1-1-ABCDEF.log 2>&1
for sb in 2 3 5 7 11; do echo "SEEDBASE $sb" >> $L/probe-literal-1-1-DE-seedbases.log; SEEDBASE=$sb node probe-literal.mjs $SH 30 1 DE >> $L/probe-literal-1-1-DE-seedbases.log 2>&1; done
node probe-literal.mjs $G 30 $(seq -s, 1 40) DE > $L/probe-literal-DE-all.log 2>&1
node probe-literal.mjs $O 30 1 DE > $L/probe-literal-1-1-DE-gate5build.log 2>&1
node trace-literal-1-1.mjs $G > $L/trace-literal-1-1.log 2>&1
node trace-literal-E-1-1.mjs $G > $L/trace-literal-E-1-1.log 2>&1
{ time node probe-curve.mjs $G 30 > $L/probe-curve-n30.log 2>&1 ; } 2> $L/probe-curve-n30.time
echo DONE > $L/simA.done
