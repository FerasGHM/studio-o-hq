# Auditor gate 6, sim batch B (core 2): curve on two fresh seed bases
P=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/probes; L=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/logs
SH=/tmp/g6shim; cd $P
SEEDBASE=2 node probe-curve.mjs $SH 30 > $L/probe-curve-n30-seedbase2.log 2>&1
SEEDBASE=13 node probe-curve.mjs $SH 30 > $L/probe-curve-n30-seedbase13.log 2>&1
echo DONE > $L/simB.done
