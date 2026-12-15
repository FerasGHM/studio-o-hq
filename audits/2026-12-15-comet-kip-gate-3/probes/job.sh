#!/bin/sh
# args: sigma seed level N
o=/tmp/a3/bot/s$1-$2-$3.json
[ -s $o ] && exit 0
N=$4 SEED=$2 QUANT=2 SIGMA=$1 GAME=/tmp/ck3/ventures/o-games/games/comet node /home/user/studio-o-hq/audits/2026-12-13-comet-kip-gate/probes/bot-time.mjs $3 > $o.tmp 2> $o.err && mv $o.tmp $o
