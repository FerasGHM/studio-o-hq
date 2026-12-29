#!/bin/sh
# Tries a rule change: ./fixes.sh <name> <job> <count> rule=value ...   then python3 fixes.py
cd "$(dirname "$0")"; mkdir -p out/fix
n=$1; j=$2; c=$(($3/4)); shift 3
for k in 0 1 2 3; do echo "lune run run $j $((k*c+50001)) $c $* > out/fix/$n@$j.$k.jsonl"; done
