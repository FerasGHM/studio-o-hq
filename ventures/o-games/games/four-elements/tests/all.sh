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
# One test file per processor core at a time: some tests judge speed, and a crowded machine fails them.
# Last names first, because the story's tests take longest. The time each took stands under its results.
cores=$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 2)
export out
ls tests/${1:-*}/run*.luau | sort -r | xargs -P "$cores" -I{} sh -c '
	n=$(echo "$1" | tr / _)
	start=$(date +%s)
	lune run "$1" >"$out/$n" 2>&1 || echo "$1" >>"$out/failed"
	echo "($(($(date +%s) - start)) s)" >>"$out/$n"
' sh {}
for f in "$out"/tests_*; do echo "== $(basename "$f")"; cat "$f"; done
if [ -f "$out/failed" ]; then echo "FAILED: $(tr '\n' ' ' <"$out/failed")"; rm -r "$out"; exit 1; fi
rm -r "$out"
echo "ALL PASSED"
