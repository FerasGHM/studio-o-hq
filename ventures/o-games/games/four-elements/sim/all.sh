#!/bin/sh
# Runs every fight experiment in parallel. ./all.sh [scale]  (1 = about 60,000 matches)
cd "$(dirname "$0")"; mkdir -p out; rm -f out/*.jsonl
S=${1:-1}
job() { # name job count [rules]
  n=$1; j=$2; c=$(python3 -c "print(max(1,int($3*$S/8)))"); shift 3
  for k in 0 1 2 3 4 5 6 7; do echo "lune run run $j $((k*c+1)) $c $* > out/$n.$k.jsonl"; done
}
{
job pop pop 16000
job sets sets 4000
job sets11 sets 2400 ENERGY_REGEN=11
job sets4 sets 2400 ENERGY_REGEN=4
job ladder ladder 6000
job basic basic 4800
job elements elements 3200
job styles styles 5000
job theme theme 5000
job lead lead 3200
job team2 team2 1600
job team3 team3 1200
job team2old team2 800 SHARED_COMBO=false
job team3old team3 800 SHARED_COMBO=false
job brawl brawl 120
job quick quick 4000
job open open 4000
job quick2 quick2 1600
job open2 open2 1600
} | xargs -P 4 -I{} sh -c '{}'
