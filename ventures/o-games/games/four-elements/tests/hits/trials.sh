#!/bin/sh
# Every move in small steps, on every core:  tests/hits/trials.sh <folder> <first seed> <how many per core> [move]
cd "$(dirname "$0")/../.." || exit 1
mkdir -p "$1"
cores=$(nproc 2>/dev/null || sysctl -n hw.ncpu)
i=0
while [ $i -lt "$cores" ]; do
	lune run tests/hits/trials.luau $(($2 + i * $3)) "$3" "$1/$2-$i.json" $4 &
	i=$((i + 1))
done
wait
python3 -I tests/hits/sum.py "$1"/$2-*.json
