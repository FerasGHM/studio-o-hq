#!/bin/bash
# Gate 8: five interleaved rounds, gate-7 build (12630cb) vs gate-8 build (335df41), 4-10 and 4-8 at 4x and 6x CPU throttle.
export NODE_PATH=/opt/node22/lib/node_modules
NEW=/home/user/studio-o-hq/ventures/o-games/games/wrecking-crane/dist/preview/index.html
OLD=/tmp/g7wt/ventures/o-games/games/wrecking-crane/dist/preview/index.html
C='[[40,4,1280,720,1],[40,6,1280,720,1],[38,4,800,450,2],[38,6,800,450,2]]'
for r in 1 2 3 4 5; do
  if [ $((r%2)) = 1 ]; then A=OLD; B=NEW; else A=NEW; B=OLD; fi
  for which in $A $B; do echo "== round $r build $which"; node perf7.cjs ${!which} "$C"; done
done
