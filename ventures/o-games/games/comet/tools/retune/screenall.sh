# usage: screenall.sh <gameDir> <outDir> "<sigma-seed list>"  -> per-config jsonl of all levels (memo bot), 4 parallel
G=$1; O=$2; mkdir -p $O; n=$(node -e "import('$G/src/levels.js').then(m=>console.log(m.LEVELS.length))")
for c in $3; do s=${c%-*}; d=${c#*-}; for k in 0 1; do L=$(seq -s, $((k+1)) 2 $n); echo "$s $d $L $k"; done; done | xargs -P 4 -L 1 sh -c 'node '$PWD'/tools/retune/screen.mjs '$G' $0 $1 $2 > '$O'/$0-$1-$3.part'
for c in $3; do cat $O/$c-*.part | sort -t: -k2 -n > $O/$c.jsonl; rm $O/$c-*.part; done
