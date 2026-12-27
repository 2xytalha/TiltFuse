#!/usr/bin/env bash
# Materializes the approved, pre-baked AI artwork. No runtime drawing or network calls.
set -euo pipefail
pack="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$pack/../.." && pwd)"
target="${1:-$repo/TiltFuse/Resources/Assets.xcassets}"
command -v magick >/dev/null || { echo "ImageMagick 7 (magick) is required only for this offline import."; exit 1; }
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
expected=200
count=0
while IFS=$'\t' read -r name source x y w h; do
  [[ "$name" == asset ]] && continue
  [[ "$name" =~ ^Glossy[A-Za-z0-9]+$ && "$source" =~ ^(atlases|fields)/[A-Za-z0-9-]+\.(png|jpg)$ && "$x" =~ ^[0-9]+$ && "$y" =~ ^[0-9]+$ && "$w" =~ ^[1-9][0-9]*$ && "$h" =~ ^[1-9][0-9]*$ ]] || { echo "Invalid manifest row: $name"; exit 1; }
  [[ ! -e "$stage/$name.imageset" ]] || { echo "Duplicate asset $name"; exit 1; }
  src="$pack/$source"
  [[ -f "$src" ]] || { echo "Missing source $source"; exit 1; }
  read -r sw sh < <(magick identify -format '%w %h\n' "$src")
  (( x+w<=sw && y+h<=sh )) || { echo "Crop outside source: $name"; exit 1; }
  mkdir -p "$stage/$name.imageset"
  if [[ "$source" == *.jpg ]]; then
    (( x==0 && y==0 && w==sw && h==sh )) || { echo "Unexpected JPEG crop: $name"; exit 1; }
    filename="$name.jpg"
    cp "$src" "$stage/$name.imageset/$filename"
  else
    filename="$name.png"
    magick "$src" -crop "${w}x${h}+${x}+${y}" +repage -depth 8 -strip -define png:compression-level=9 "$stage/$name.imageset/$filename"
  fi
  printf '{"images":[{"filename":"%s","idiom":"universal","scale":"1x"}],"info":{"author":"xcode","version":1}}\n' "$filename" > "$stage/$name.imageset/Contents.json"
  count=$((count+1))
done < "$pack/manifest.tsv"
[[ "$count" == "$expected" ]] || { echo "Expected $expected assets, got $count"; exit 1; }
# Check all existing names BEFORE installing any. Never overwrite existing or user artwork.
for dir in "$stage"/*.imageset; do
  dest="$target/$(basename "$dir")"
  if [[ -e "$dest" ]] && ! diff -qr "$dir" "$dest" >/dev/null; then
    echo "Conflict: $dest (not overwritten)"; exit 1
  fi
done
mkdir -p "$target"
for dir in "$stage"/*.imageset; do
  dest="$target/$(basename "$dir")"
  [[ -e "$dest" ]] || cp -R "$dir" "$dest"
done
echo "PASS: $count named imagesets installed into $target"
