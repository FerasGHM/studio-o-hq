#!/bin/sh
cd /tmp/a2
[ -s bot/s$1-$2-$3.json ] && exit 0
NN=15; [ "$1" = 70 ] && NN=8
N=$NN SEED=$2 QUANT=2 SIGMA=$1 GAME=/tmp/ck2/ventures/o-games/games/comet node /tmp/ck2/ventures/o-games/games/comet/tests/probes/audit/bot-time.mjs $3 > bot/s$1-$2-$3.tmp 2> bot/s$1-$2-$3.err && mv bot/s$1-$2-$3.tmp bot/s$1-$2-$3.json
