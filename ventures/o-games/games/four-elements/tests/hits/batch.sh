#!/bin/sh
# Many fights on every core:  tests/hits/batch.sh <folder> <first seed> <how many per core> [seconds] [kind]
cd "$(dirname "$0")/../.." || exit 1
mkdir -p "$1"
cores=$(nproc 2>/dev/null || sysctl -n hw.ncpu)
i=0
while [ $i -lt "$cores" ]; do
	lune run tests/hits/many.luau $(($2 + i * $3)) "$3" "${4:-30}" "${5:--}" "$1/$2-$i.json" &
	i=$((i + 1))
done
wait
python3 -I tests/hits/sum.py "$1"/$2-*.json
