#!/bin/bash

# Resolve the active background symlink target and its stat signature.
# Usage: background-info.sh <symlink-path>

set -uo pipefail

link=${1:-}
[[ -n $link && ${#link} -le 512 ]] || exit 1

path=$(timeout -k 1 3 readlink -f -- "$link" 2>/dev/null | head -c 512) || exit 1
[[ -n $path ]] || exit 1
sig=$(timeout -k 1 3 stat -Lc '%y:%s:%i' -- "$path" 2>/dev/null | head -c 256 || true)
printf '%s\n%s\n' "$path" "$sig"
