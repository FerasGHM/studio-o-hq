# Auditor gate 9 (delta): gate-7 probes re-run UNMODIFIED on the 0efbc0e build (same script as gate-8 delta, paths changed).
A=/home/user/studio-o-hq/audits/2026-12-16-douse-gate-9-delta; P=/home/user/studio-o-hq/audits/2026-12-14-douse-gate-7/probes; L=$A/logs; S=/tmp/g9shots
G=/home/user/studio-o-hq/ventures/o-games/games/douse; mkdir -p $S; cd $P
sha256sum probe-literal-cadence.mjs probe-literal-browser.cjs probe-literal-browser-throttle.cjs probe-tickall.cjs probe-portrait.cjs probe-load.cjs probe-firsthint4.cjs probe-idle.mjs > $L/probe-sha256-used.txt
( node probe-literal-cadence.mjs $G 30 > $L/cadence-default.log 2>&1; node probe-idle.mjs $G $(seq -s, 1 40) > $L/probe-idle.log 2>&1 ) &
for spec in "1280 720 0 desk" "390 844 1 phone" "844 390 1 landscape"; do set -- $spec
  f=$L/literal-browser-$4-arc.log; uptime > $f; node probe-literal-browser.cjs $G $S $1 $2 $3 arc 5 >> $f 2>&1; uptime >> $f; done
f=$L/literal-browser-throttle4-desk-arc.log; uptime > $f; RATE=4 node probe-literal-browser-throttle.cjs $G $S/thr 1280 720 0 arc 10 >> $f 2>&1; uptime >> $f
node probe-tickall.cjs $G > $L/probe-tickall.log 2>&1
node probe-portrait.cjs $G > $L/probe-portrait.log 2>&1
node probe-firsthint4.cjs $G $S 1280 720 0 > $L/probe-firsthint4-desk.log 2>&1
node probe-firsthint4.cjs $G $S 390 844 1 > $L/probe-firsthint4-phone.log 2>&1
uptime > $L/probe-load.log; node probe-load.cjs $G >> $L/probe-load.log 2>&1
cd $G && node tests/e2e.mjs > $L/builder-e2e.log 2>&1
wait; echo DONE > $L/g7subset.done
