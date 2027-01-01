#!/usr/bin/env bash
# readme-crop.sh DIR: the pictures of readme-steps.sh, cut and put in docs/
set -euo pipefail
in="$(realpath "${1:?the folder with the pictures}")"
out="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/docs/pictures"
mkdir -p "$out"
while read -r id x y w h; do
    [[ -n "$h" ]] && magick "$in/one-$id.png" -crop "$((w + 24))x$((h + 24))+$((x - 12))+$((y - 12))" +repage -strip "$out/$id.png"
done <"$in/frames.txt"
for name in desktop-ember desktop-ocean desktop-forest desktop-paper arrange settings; do
    magick "$in/$name.png" -strip -quality 90 "$out/$name.jpg"
done
