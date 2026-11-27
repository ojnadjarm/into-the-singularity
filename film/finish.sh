#!/bin/bash
# Paint the rendered frames, lay the sound, encode, pair three stills with the target. finish.sh WORK DROP
set -e
W=$1; D=$2; HERE=$(dirname "$(readlink -f "$0")"); PY=~/.local/opt/inkwash/bin/python
$PY $HERE/post.py paint $W/frames/raw $W/frames/paint 6
python3 $HERE/sound.py $W/audio/hero.wav
$PY $HERE/post.py flicker $W/frames/paint 100 148 | tee $W/flicker.txt
mkdir -p $D
ffmpeg -y -v error -framerate 24 -start_number 0 -i $W/frames/paint/f_%04d.png -i $W/audio/hero.wav \
  -c:v libx264 -preset slow -crf 17 -pix_fmt yuv420p -c:a aac -b:a 192k -shortest -movflags +faststart $D/hero.mp4
for f in ${STILLS:-84 300 350}; do
  $PY $HERE/post.py pair $W/frames/paint/f_$(printf %04d $f).png ~/agent-work/evidence/T2010/target-B2.png $D/still-$f-vs-target.jpg
done
