#!/bin/sh
# The files for the public game, in build/public: the same source with LAUNCHED on (content/Looks), so without
# ALL POWERS and START OVER. The finished files are opened again to prove it.
# tests/game/run_released.luau plays this version.
set -e
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r src places "$work/"
sed -i 's/^local LAUNCHED = false/local LAUNCHED = true/' "$work/src/shared/content/Looks.luau"
mkdir -p build/public
for p in lobby match; do rojo build "$work/places/$p/default.project.json" -o "build/public/$p.rbxl" >/dev/null; done
lune run tools/release-check.luau
