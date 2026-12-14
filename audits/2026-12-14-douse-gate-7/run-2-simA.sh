# Auditor gate 7, sim worker A: campaigns (old seeds, fresh seeds), literal, earlier-gate checks. Unmodified probes.
A=/home/user/studio-o-hq/audits/2026-12-14-douse-gate-7; P=$A/probes; L=$A/logs
G=/tmp/g7new/ventures/o-games/games/douse; O=/tmp/g7old/ventures/o-games/games/douse; SH=/tmp/g7shim-new; cd $P
node probe-campaign.mjs $G 0.6 > $L/probe-campaign-0.6.log 2>&1
node probe-campaign.mjs $G 0.4 > $L/probe-campaign-0.4.log 2>&1
node probe-campaign.mjs $O 0.6 > $L/probe-campaign-0.6-gate6build.log 2>&1
for s in $(seq 201 215); do echo "== botseed $s" >> $L/campaign-botseeds.log; node builder-campaign.mjs $G 0.6 $s | tail -1 >> $L/campaign-botseeds.log 2>&1; done
for s in $(seq 201 215); do echo "== botseed $s" >> $L/campaign-botseeds-gate6build.log; node builder-campaign.mjs $O 0.6 $s | tail -1 >> $L/campaign-botseeds-gate6build.log 2>&1; done
for sb in $(seq 21 35); do echo "== seedbase $sb" >> $L/campaign-fireseeds.log; SEEDBASE=$sb node builder-campaign.mjs $SH 0.6 $sb | tail -1 >> $L/campaign-fireseeds.log 2>&1; done
for sb in $(seq 41 80); do echo "== seedbase $sb botseed $sb" >> $L/campaign-fresh.log; SEEDBASE=$sb node builder-campaign.mjs $SH 0.6 $sb | tail -1 >> $L/campaign-fresh.log 2>&1; done
for s in $(seq 501 530); do echo "== botseed $s" >> $L/campaign-fresh-botonly.log; node builder-campaign.mjs $G 0.6 $s | tail -1 >> $L/campaign-fresh-botonly.log 2>&1; done
echo DONE > $L/campaigns.done
node probe-literal.mjs $G 30 1 ABCDEF > $L/probe-literal-1-1-ABCDEF.log 2>&1
for sb in 2 3 5 7 11 19; do echo "SEEDBASE $sb" >> $L/probe-literal-1-1-DE-seedbases.log; SEEDBASE=$sb node probe-literal.mjs $SH 30 1 DE >> $L/probe-literal-1-1-DE-seedbases.log 2>&1; done
node probe-literal.mjs $G 30 $(seq -s, 1 40) DE > $L/probe-literal-DE-all.log 2>&1
FINE='[[0.25,0.1,0.5],[0.25,0.2,0.5],[0.25,0.25,0.5],[0.25,0.3,0.5],[0.5,0.1,0.5],[0.5,0.2,0.5],[0.5,0.25,0.5]]'
for sb in 7 13 23; do echo "SEEDBASE $sb" >> $L/cadence-seedbases.log; SEEDBASE=$sb node probe-literal-cadence.mjs $SH 30 >> $L/cadence-seedbases.log 2>&1; SEEDBASE=$sb GRID="$FINE" node probe-literal-cadence.mjs $SH 30 >> $L/cadence-seedbases.log 2>&1; done
node probe-idle.mjs $G $(seq -s, 1 40) > $L/probe-idle.log 2>&1
node probe-arrival.mjs $G > $L/probe-arrival.log 2>&1
node probe-daily.mjs $G > $L/probe-daily.log 2>&1
node probe-novice.mjs $G 30 > $L/probe-novice-n30.log 2>&1
node probe-bookshop.mjs $G 30 > $L/probe-bookshop.log 2>&1
for d in 0 3 10; do node probe-counter.mjs $G $d > $L/probe-counter-d$d.log 2>&1; done
for d in 1 3 8; do node probe-counter-drive.mjs $G $d > $L/probe-counter-drive-d$d.log 2>&1; done
node probe-bdcount.mjs $G 30 > $L/probe-bdcount.log 2>&1
node probe-glass4.mjs $G 200 0.6 > $L/probe-glass4-s0.6.log 2>&1
node probe-glass4.mjs $G 200 1 > $L/probe-glass4-s1.log 2>&1
echo DONE > $L/simA.done
