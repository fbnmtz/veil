#!/bin/bash

# List available intro videos in a theme backgrounds directory.
# Keep this extension set in sync with video-path.sh so index matches.
# Usage: intro-videos.sh <backgrounds-dir>

set -uo pipefail

dir=${1:-}
[[ -n $dir && -d "$dir/intros" ]] || exit 0

find "$dir/intros" -maxdepth 1 -type f \
  \( -iname '*.mp4' -o -iname '*.m4v' -o -iname '*.mov' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.avi' \) \
  -printf '%f\n' 2>/dev/null | sort
