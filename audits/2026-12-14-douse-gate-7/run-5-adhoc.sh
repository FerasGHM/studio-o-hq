# Auditor gate 7: commands run by hand (recorded for reproducibility). Unmodified probes except probe-campaign-w12time.mjs (new).
A=/home/user/studio-o-hq/audits/2026-12-14-douse-gate-7; P=$A/probes; L=$A/logs
G=/tmp/g7new/ventures/o-games/games/douse; O=/tmp/g7old/ventures/o-games/games/douse; SH=/tmp/g7shim-new; cd $P
# /tmp/g7shim-new/src = shim-sim.js as sim.js + levels.js of the new build; tools/brain.cjs copied; /tmp/douse-g5 -> /tmp/g7new
node probe-bookshop.mjs $G 30 13 > $L/probe-bookshop-2-3.log 2>&1
node probe-3star-wide.mjs $G 30 27 > $L/probe-3star-wide-3-7.log 2>&1
SEEDBASE=5 node probe-3star-wide.mjs $SH 30 27 > $L/probe-3star-wide-3-7-seedbase5.log 2>&1
for sb in $(seq 41 50); do echo "== skill 1 seedbase $sb" >> $L/campaign-w12time-skill1.log; SEEDBASE=$sb node probe-campaign-w12time.mjs $SH 1 $sb | tail -3 >> $L/campaign-w12time-skill1.log; done
uptime > $L/perf-ab-load.log; node probe-perf.cjs $G > $L/probe-perf-rerun.log 2>&1; uptime >> $L/perf-ab-load.log
node probe-perf.cjs $O > $L/probe-perf-gate6build.log 2>&1; uptime >> $L/perf-ab-load.log
node probe-load.cjs $G > $L/probe-load-rerun.log 2>&1; node probe-load.cjs $O > $L/probe-load-gate6build.log 2>&1; uptime >> $L/perf-ab-load.log
# covers sheet: PIL resize of store/cover-{a,b,c}-{land,port,sq}-*.png to 240x135 / 120x180 / 110x110 -> shots/covers-thumbsize-sheet.png
