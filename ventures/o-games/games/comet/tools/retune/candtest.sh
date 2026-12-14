# usage: candtest.sh <file.json> <idx>
f=$1; i=$2; n=$(basename $f .json)-$i; dd=/tmp/cand-$n; mkdir -p $dd/src; cp /home/user/studio-o-hq/ventures/o-games/games/comet/src/sim.js $dd/src/
python3 -c "
import json;d=json.load(open('$f'));lv=d['cands'][$i]['lv'];lv['name']='$n'
open('$dd/src/levels.js','w').write('export const LEVELS=['+json.dumps(lv)+'];export const WORLDS=[];')"
cd /home/user/studio-o-hq/ventures/o-games/games/comet/tests/probes/audit
for c in "70 4242" "70 9090" "70 777" "45 4242" "45 9090"; do set -- $c; GAME=$dd QUANT=2 N=30 SIGMA=$1 SEED=$2 nohup timeout 6000 node bot-time.mjs 1 > $dd/r-$1-$2.json 2>&1 & done
