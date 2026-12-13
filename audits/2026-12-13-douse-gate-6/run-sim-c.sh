# Auditor gate 6, sim batch C (core 3): campaigns, skill 0.6; bot seeds 201-215 default fires, plus fire seed bases 21-35 (bot seed 1)
P=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/probes; L=/home/user/studio-o-hq/audits/2026-12-13-douse-gate-6/logs
G=/tmp/g6new/ventures/o-games/games/douse; SH=/tmp/g6shim; cd $P
node probe-campaign.mjs $G 0.6 > $L/probe-campaign-0.6.log 2>&1
node probe-campaign.mjs $G 0.4 > $L/probe-campaign-0.4.log 2>&1
for s in $(seq 201 215); do echo "== botseed $s" >> $L/campaign-botseeds.log; node builder-campaign.mjs $G 0.6 $s | tail -1 >> $L/campaign-botseeds.log 2>&1; done
for sb in $(seq 21 35); do echo "== seedbase $sb" >> $L/campaign-fireseeds.log; SEEDBASE=$sb node builder-campaign.mjs $SH 0.6 $sb | tail -1 >> $L/campaign-fireseeds.log 2>&1; done
echo DONE > $L/simC.done
