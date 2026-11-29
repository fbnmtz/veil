#!/bin/bash

# Resolve the lock video chosen in ~/.config/omarchy/lock.json.
# Usage: video-path.sh <intro|loop|file> <index> [path]

set -uo pipefail

kind=${1:-intro}
index=${2:-0}
explicit=${3:-}
theme="${HOME}/.local/state/omarchy/current/theme/backgrounds"

if [[ $kind == "file" && -n $explicit ]]; then
  printf '%s\n' "$explicit"
  exit 0
fi

[[ $index =~ ^[0-9]+$ ]] || index=0

case $kind in
  loop) dir="${theme}/loops" ;;
  intro|*) dir="${theme}/intros" ;;
esac

[[ -d $dir ]] || exit 0

find "$dir" -maxdepth 1 -type f \
  \( -iname '*.mp4' -o -iname '*.m4v' -o -iname '*.mov' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.avi' \) \
  -print 2>/dev/null | sort | sed -n "$((index + 1))p"
