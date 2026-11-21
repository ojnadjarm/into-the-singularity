#!/bin/bash
# sheet.sh <out.jpg> <cols> <img>...: a contact sheet for looking over
o=$1; c=$2; shift 2; n=$#; r=$(( (n + c - 1) / c ))
args=(); for f in "$@"; do args+=(-i "$f"); done
ffmpeg -v error -y "${args[@]}" -filter_complex "$(for i in $(seq 0 $((n-1))); do printf '[%d:v]scale=640:360[a%d];' $i $i; done)$(for i in $(seq 0 $((n-1))); do printf '[a%d]' $i; done)xstack=inputs=$n:layout=$(for i in $(seq 0 $((n-1))); do printf '%d_%d' $(( (i % c) * 640 )) $(( (i / c) * 360 )); [ $i -lt $((n-1)) ] && printf '|'; done)" "$o"
