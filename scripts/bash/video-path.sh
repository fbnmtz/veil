#!/bin/bash

# Resolve the lock video chosen in ~/.config/omarchy/lock.json.
# Usage: video-path.sh <intro|loop|file> <index> [path] [theme-folder]

set -uo pipefail

kind=${1:-intro}
index=${2:-0}
explicit=${3:-}
theme_folder=${4:-}

if [[ $kind == "file" && -n $explicit ]]; then
  printf '%s\n' "${explicit:0:512}"
  exit 0
fi

[[ $index =~ ^[0-9]+$ && ${#index} -le 4 ]] || index=0

case $kind in
  loop) sub_rel="backgrounds/loops" ;;
  intro|*) sub_rel="backgrounds/intros" ;;
esac

dir=""
if [[ -n $theme_folder ]]; then
  if [[ ${#theme_folder} -le 64 && $theme_folder != */* && $theme_folder != .* ]]; then
    for base in \
      "${HOME}/.config/omarchy/themes" \
      "${OMARCHY_PATH:-/usr/share/omarchy}/themes" \
      "/usr/share/omarchy/themes"; do
      if [[ -d "$base/$theme_folder/$sub_rel" ]]; then
        dir="$base/$theme_folder/$sub_rel"
        break
      fi
    done
  fi
else
  dir="${HOME}/.local/state/omarchy/current/theme/${sub_rel}"
fi

[[ -n $dir && -d $dir ]] || exit 0

timeout -k 1 3 find "$dir" -maxdepth 1 -type f \
  \( -iname '*.mp4' -o -iname '*.m4v' -o -iname '*.mov' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.avi' \) \
  -print 2>/dev/null | sort | head -n 200 | sed -n "$((index + 1))p" | head -c 512
