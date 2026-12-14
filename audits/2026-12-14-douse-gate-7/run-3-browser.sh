# Auditor gate 7, phase 3: earlier-gate browser probes (unmodified) on the current build, after phase 1.
A=/home/user/studio-o-hq/audits/2026-12-14-douse-gate-7; P=$A/probes; L=$A/logs; S=$A/shots
G=/tmp/g7new/ventures/o-games/games/douse; O=/tmp/g7old/ventures/o-games/games/douse
while [ ! -f $L/phase1.done ]; do sleep 10; done
cd $P; uptime > $L/phase3-load.log
node probe-tickall.cjs $G > $L/probe-tickall.log 2>&1
node probe-portrait.cjs $G > $L/probe-portrait.log 2>&1
node probe-ui3.cjs $G $S > $L/probe-ui3.log 2>&1
node probe-tickmeter.cjs $G $S > $L/probe-tickmeter.log 2>&1
node probe-firsthint4.cjs $G $S 1280 720 0 > $L/probe-firsthint4-desk.log 2>&1
node probe-firsthint4.cjs $G $S 390 844 1 > $L/probe-firsthint4-phone.log 2>&1
node probe-catpx.cjs $G $S > $L/probe-catpx.log 2>&1
node probe-failing.cjs $G $S 38 > $L/probe-failing.log 2>&1
node probe-perf.cjs $G > $L/probe-perf.log 2>&1
uptime >> $L/phase3-load.log
node probe-load.cjs $G > $L/probe-load.log 2>&1
cd $G && node tests/e2e.mjs > $L/builder-e2e.log 2>&1
for i in 1 2 3 4 5; do node tests/touch-1-9.cjs >> $L/builder-touch.log 2>&1; done
node tools/probe-tickdom.cjs > $L/builder-tickdom.log 2>&1
rm -rf /tmp/g7loud; node tools/loudness.cjs /tmp/g7loud > $L/loudness-capture.log 2>&1; python3 tools/lufs.py /tmp/g7loud > $L/loudness-rerun.log 2>&1
uptime >> $L/phase3-load.log; echo DONE > $L/phase3.done
