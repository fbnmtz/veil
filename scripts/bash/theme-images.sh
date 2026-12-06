#!/bin/bash

# List available still images in a theme backgrounds directory.
# Usage: theme-images.sh <backgrounds-dir>

set -uo pipefail

dir=${1:-}
[[ -n $dir && -d $dir ]] || exit 0

find "$dir" -maxdepth 1 -type f \
  \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
  -printf '%f\n' 2>/dev/null | sort
