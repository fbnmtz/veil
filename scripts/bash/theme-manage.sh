#!/bin/bash

# Manage Omarchy system themes safely without deleting existing local themes.
# Usage:
#   theme-manage.sh set <theme-folder>
#   theme-manage.sh install <git-repo-url>
#   theme-manage.sh remove <theme-folder>

set -uo pipefail

cmd=${1:-}
arg=${2:-}
stage_dir=""

cleanup_stage() {
  if [[ -n ${stage_dir:-} && -d $stage_dir ]]; then
    rm -rf "$stage_dir"
  fi
}

valid_slug() {
  [[ -n $1 && ${#1} -le 64 && $1 != .* && $1 != */* ]] && (LC_ALL=C; [[ $1 =~ ^[a-zA-Z0-9_][a-zA-Z0-9._+-]*$ ]])
}

valid_repo_url() {
  [[ -n $1 && ${#1} -le 256 ]] && (LC_ALL=C; [[ $1 =~ ^https://[A-Za-z0-9._:-]+(/[A-Za-z0-9._~/@+%-]+)$ ]])
}

theme_name_from_url() {
  local path=${1%/}
  local base
  base=$(basename -- "$path")
  LC_ALL=C printf '%s\n' "$base" | tr '[:upper:]' '[:lower:]' | sed -E 's/\.git$//; s/^omarchy-//; s/-theme$//'
}

case $cmd in
  set)
    valid_slug "$arg" || { echo "Invalid theme name" >&2; exit 2; }
    exec timeout -k 2 20 omarchy-theme-set "$arg"
    ;;
  install)
    valid_repo_url "$arg" || { echo "Invalid repository URL (use https://)" >&2; exit 2; }
    command -v omarchy-git-url-check >/dev/null 2>&1 || { echo "omarchy-git-url-check not found" >&2; exit 1; }
    omarchy-git-url-check "$arg" || exit 1

    theme_name=$(theme_name_from_url "$arg")
    valid_slug "$theme_name" || { echo "Repository URL does not yield a valid theme name" >&2; exit 2; }

    themes_dir="${HOME}/.config/omarchy/themes"
    theme_path="${themes_dir}/${theme_name}"
    if [[ -e $theme_path || -L $theme_path ]]; then
      echo "Theme '${theme_name}' is already installed locally; remove it first." >&2
      exit 1
    fi

    mkdir -p "$themes_dir" || { echo "Failed to prepare themes directory" >&2; exit 1; }
    lock_file="${XDG_RUNTIME_DIR:-/tmp}/veil-theme-manage.lock"
    exec 9>"$lock_file"
    flock 9 || { echo "Failed to acquire theme install lock" >&2; exit 1; }

    if [[ -e $theme_path || -L $theme_path ]]; then
      echo "Theme '${theme_name}' is already installed locally; remove it first." >&2
      exit 1
    fi

    trap cleanup_stage EXIT INT TERM
    stage_dir=$(mktemp -d "${themes_dir%/*}/.veil-theme-stage.XXXXXX") || { echo "Failed to create staging directory" >&2; exit 1; }

    export GIT_TERMINAL_PROMPT=0
    if ! timeout -k 5 90 git clone -- "$arg" "${stage_dir}/${theme_name}"; then
      echo "Failed to clone theme repository." >&2
      exit 1
    fi

    if [[ -e $theme_path || -L $theme_path ]]; then
      echo "Theme '${theme_name}' is already installed locally; preserving existing theme." >&2
      exit 1
    fi

    if ! mv -T "${stage_dir}/${theme_name}" "$theme_path"; then
      echo "Failed to move cloned theme into place." >&2
      exit 1
    fi

    exec 9>&-
    trap - EXIT INT TERM
    cleanup_stage
    exec timeout -k 2 20 omarchy-theme-set "$theme_name"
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
