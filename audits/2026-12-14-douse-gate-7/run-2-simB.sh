# Auditor gate 7, sim worker B: curve N=30 (default + fresh seed bases) and 3-star reachability. Unmodified probes.
A=/home/user/studio-o-hq/audits/2026-12-14-douse-gate-7; P=$A/probes; L=$A/logs
G=/tmp/g7new/ventures/o-games/games/douse; SH=/tmp/g7shim-new; cd $P
node probe-curve.mjs $G 30 > $L/probe-curve-n30.log 2>&1; bash curve-sum.sh $L/probe-curve-n30.log > $L/curve-sum-default.txt
for sb in 2 13 17; do SEEDBASE=$sb node probe-curve.mjs $SH 30 > $L/probe-curve-n30-seedbase$sb.log 2>&1; bash curve-sum.sh $L/probe-curve-n30-seedbase$sb.log > $L/curve-sum-seedbase$sb.txt; done
node probe-3star.mjs $G 10 > $L/probe-3star.log 2>&1
for sb in 5 9; do SEEDBASE=$sb node probe-3star.mjs $SH 10 > $L/probe-3star-seedbase$sb.log 2>&1; done
node probe-3star-wide.mjs $G 30 26,16,23,15 > $L/probe-3star-wide.log 2>&1
node probe-3star-extra.mjs $G > $L/probe-3star-extra.log 2>&1
echo DONE > $L/simB.done
