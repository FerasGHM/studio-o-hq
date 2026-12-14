# usage: btq.sh "<cfg list: sigma-seed>" "<levels>"  -> runs missing bot-time jobs, 3-4 parallel
cd /home/user/studio-o-hq/ventures/o-games/games/comet/tests/probes/audit
for c in $1; do for l in $2; do s=${c%-*}; d=${c#*-}; f=/tmp/bt/s$s-$d-$l.json; if [ ! -s $f ] || ! grep -q '^{' $f; then echo "$s $d $l"; fi; done; done | xargs -P ${P:-4} -L 1 sh -c 'GAME=/home/user/studio-o-hq/ventures/o-games/games/comet QUANT=2 N=30 SIGMA=$0 SEED=$1 timeout 9000 node bot-time.mjs $2 > /tmp/bt/s$0-$1-$2.json 2>&1'
