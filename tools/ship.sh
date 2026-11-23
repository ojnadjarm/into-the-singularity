#!/usr/bin/env bash
# Ship the committed HEAD's play build to <dest> (T1829): a clean copy of HEAD, built there; one shipper at a time; <dest>/VERSION is HEAD's hash.
set -euo pipefail
dest=${1:?usage: tools/ship.sh <dest>}
repo=$(cd "$(dirname "$0")/.." && pwd)
exec 9>/tmp/fourd-ship.lock
flock -w 900 9
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" archive "$head" | tar -x -C "$tmp"
ln -s "$repo/node_modules" "$tmp/node_modules"
(cd "$tmp" && OUT=dist node tools/build.mjs >/dev/null)
mkdir -p "$dest"
cp -r "$tmp/dist/play/." "$dest/"
echo "$head" > "$dest/VERSION"
echo "shipped $head to $dest"
