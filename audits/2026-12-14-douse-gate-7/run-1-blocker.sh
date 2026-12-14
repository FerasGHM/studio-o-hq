# Auditor gate 7, phase 1: gate-6 blocker-1 probes (unmodified) on the current build, quiet machine. Browser runs one at a time.
A=/home/user/studio-o-hq/audits/2026-12-14-douse-gate-7; P=$A/probes; L=$A/logs; S=$A/shots
G=/tmp/g7new/ventures/o-games/games/douse; O=/tmp/g7old/ventures/o-games/games/douse; cd $P
FINE='[[0.25,0.1,0.5],[0.25,0.2,0.5],[0.25,0.25,0.5],[0.25,0.3,0.5],[0.5,0.1,0.5],[0.5,0.2,0.5],[0.5,0.25,0.5]]'
( node probe-literal-cadence.mjs $G 30 > $L/cadence-default.log 2>&1
  GRID="$FINE" node probe-literal-cadence.mjs $G 30 > $L/cadence-fine.log 2>&1
  echo DONE > $L/cadence.done ) &
up() { uptime >> $1; }
for spec in "1280 720 0 desk" "390 844 1 phone" "844 390 1 landscape"; do set -- $spec
  f=$L/literal-browser-$4-arc.log; up $f; node probe-literal-browser.cjs $G $S $1 $2 $3 arc 5 >> $f 2>&1; up $f; done
f=$L/literal-browser-throttle4-desk-arc.log; up $f; RATE=4 node probe-literal-browser-throttle.cjs $G $S/thr 1280 720 0 arc 10 >> $f 2>&1; up $f
f=$L/literal-browser-desk-biggest.log; up $f; node probe-literal-browser.cjs $G $S/big 1280 720 0 biggest 5 >> $f 2>&1; up $f
wait; echo DONE > $L/phase1.done
