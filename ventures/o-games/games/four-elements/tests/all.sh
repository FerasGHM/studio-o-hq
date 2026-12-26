#!/bin/sh
# Everything the automatic checks run: builds the three places, then every stream's tests.
#   tests/all.sh          all
#   tests/all.sh economy  one stream, without building
cd "$(dirname "$0")/.." || exit 1
if [ -z "$1" ]; then
	mkdir -p build
	for p in lobby match story; do rojo build "places/$p/default.project.json" -o "build/$p.rbxl" >/dev/null || exit 1; done
	rojo build places/match/test.project.json -o build/Test.rbxl >/dev/null || exit 1
fi
out=$(mktemp -d)
for f in tests/${1:-*}/run*.luau; do
	n=$(echo "$f" | tr / _)
	(lune run "$f" >"$out/$n" 2>&1 || echo "$f" >>"$out/failed") &
done
wait
for f in "$out"/tests_*; do echo "== $(basename "$f")"; cat "$f"; done
if [ -f "$out/failed" ]; then echo "FAILED: $(tr '\n' ' ' <"$out/failed")"; rm -r "$out"; exit 1; fi
rm -r "$out"
echo "ALL PASSED"
