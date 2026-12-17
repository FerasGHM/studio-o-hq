#!/bin/sh
# Encode a hover video: 1.2 s of the cover, then the captured gameplay frames. H.264, no audio stream.
# tools/hover-encode.sh <frames dir> <cover png> <WxH> <out.mp4>
set -e
F=$1; C=$2; S=$3; O=$4
ffmpeg -y -loglevel error -loop 1 -t 1.2 -framerate 30 -i "$C" -framerate 30 -i "$F/f%04d.png" \
  -filter_complex "[0:v]scale=$S:flags=lanczos,setsar=1,format=yuv420p[a];[1:v]scale=$S:flags=lanczos,setsar=1,format=yuv420p[b];[a][b]concat=n=2:v=1:a=0[v]" \
  -map "[v]" -an -c:v libx264 -preset slow -crf 22 -movflags +faststart "$O"
