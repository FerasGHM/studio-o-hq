#!/bin/sh
# Runs every fight experiment in parallel with the rules in final.rules.  ./all.sh [scale]  (1 = about 25,000 matches)
cd "$(dirname "$0")"; mkdir -p out; rm -f out/*.jsonl
S=${1:-1}; R=${RULES-$(tr '\n' ' ' < final.rules)}
job() { # name job count [rules]
  n=$1; j=$2; c=$(python3 -c "print(max(1,int($3*$S/8)))"); shift 3
  for k in 0 1 2 3 4 5 6 7; do echo "lune run run $j $((k*c+1)) $c $R $* > out/$n.$k.jsonl"; done
}
{
job pop pop 6400
job sets sets 3200
job sets6 sets 1600 ENERGY_REGEN=6
job basic basic 2400
job elements elements 2400
job styles styles 3200
job theme theme 1600
job lead lead 1200
job ladder ladder 1600
job team2 team2 640
job team3 team3 480
job brawl brawl 48
job quick quick 1600
job open open 1600
job quick2 quick2 480
job open2 open2 480
} | xargs -P 4 -I{} sh -c '{}'
