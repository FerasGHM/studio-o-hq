# Auditor gate 7: world 1-2 completion time (bar Content row "10+ min to finish world 1 to 2"), skill 0.6 and 0.4, fresh seeds 41-70.
A=/home/user/studio-o-hq/audits/2026-12-14-douse-gate-7; P=$A/probes; L=$A/logs; SH=/tmp/g7shim-new; cd $P
for sk in 0.6 0.4; do for sb in $(seq 41 70); do echo "== skill $sk seedbase $sb" >> $L/campaign-w12time.log; SEEDBASE=$sb node probe-campaign-w12time.mjs $SH $sk $sb | tail -3 >> $L/campaign-w12time.log 2>&1; done; done
echo DONE > $L/w12.done
