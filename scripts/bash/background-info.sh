#!/bin/bash

# Resolve the active background symlink target and its stat signature.
# Usage: background-info.sh <symlink-path>

set -uo pipefail

link=${1:-}
[[ -n $link ]] || exit 1

path=$(readlink -f -- "$link") || exit 1
sig=$(stat -Lc '%y:%s:%i' -- "$path" 2>/dev/null || true)
printf '%s\n%s\n' "$path" "$sig"
