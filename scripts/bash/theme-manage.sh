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
  [[ -n $1 && ${#1} -le 64 && $1 != .* && $1 != */* ]] && (LC_ALL=C; [[ $1 =~ ^[a-zA-Z0-9_][a-zA-Z0-9._+-]*$ ]])
}

valid_repo_url() {
  [[ -n $1 && ${#1} -le 256 ]] && (LC_ALL=C; [[ $1 =~ ^https://[A-Za-z0-9._~:/?#\[\]@!$&\'()*+,;=%-]+$ ]])
}

case $cmd in
  set)
    valid_slug "$arg" || { echo "Invalid theme name" >&2; exit 2; }
    exec timeout -k 2 20 omarchy-theme-set "$arg"
    ;;
  install)
    valid_repo_url "$arg" || { echo "Invalid repository URL (use https://)" >&2; exit 2; }
    export GIT_TERMINAL_PROMPT=0
    exec timeout -k 5 90 omarchy-theme-install "$arg"
    ;;
  remove)
    valid_slug "$arg" || { echo "Invalid theme name" >&2; exit 2; }
    exec timeout -k 2 20 omarchy-theme-remove "$arg"
    ;;
  *)
    echo "usage: theme-manage.sh set <theme> | install <git-url> | remove <theme>" >&2
    exit 2
    ;;
esac
