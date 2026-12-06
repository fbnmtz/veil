#!/bin/bash

# Manage Omarchy system themes via Omarchy's sanctioned CLI helpers.
# Usage:
#   theme-manage.sh set <theme-folder>
#   theme-manage.sh install <git-repo-url>
#   theme-manage.sh remove <theme-folder>

set -uo pipefail

cmd=${1:-}
arg=${2:-}

valid_slug() {
  [[ -n $1 && $1 != .* && $1 != */* ]] && (LC_ALL=C; [[ $1 =~ ^[a-zA-Z0-9_][a-zA-Z0-9._+-]*$ ]])
}

case $cmd in
  set)
    valid_slug "$arg" || { echo "Invalid theme name" >&2; exit 2; }
    exec omarchy-theme-set "$arg"
    ;;
  install)
    [[ -n $arg ]] || { echo "Missing repository URL" >&2; exit 2; }
    export GIT_TERMINAL_PROMPT=0
    exec omarchy-theme-install "$arg"
    ;;
  remove)
    valid_slug "$arg" || { echo "Invalid theme name" >&2; exit 2; }
    exec omarchy-theme-remove "$arg"
    ;;
  *)
    echo "usage: theme-manage.sh set <theme> | install <git-url> | remove <theme>" >&2
    exit 2
    ;;
esac
