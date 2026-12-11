#!/bin/sh
# Usage: encode.sh <frames folder> <output folder>. Needs ffmpeg.
FF="${FFMPEG:-ffmpeg}"
for d in "$1"/*/; do
  n=$(basename "$d")
  "$FF" -y -loglevel error -framerate 30 -i "$d%04d.png" -c:v libx264 -preset veryslow -crf 24 -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -vf "scale=560:560:out_color_matrix=bt709" -movflags +faststart -an "$2/$n.mp4"
  "$FF" -y -loglevel error -i "${d}0000.png" -quality 82 "$2/$n.webp"
done
