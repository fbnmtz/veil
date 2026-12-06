#!/bin/bash

# List installed Omarchy themes and their background images or videos.
# Usage:
#   themes.sh list
#   themes.sh list-all
#   themes.sh images [theme-folder]
#   themes.sh videos <intro|loop> [theme-folder]

set -uo pipefail

cmd=${1:-list}

resolve_theme_dir() {
  local folder=$1
  local sub=${2:-backgrounds}
  local base
  [[ -n $folder ]] || return 1
  if [[ $folder == */* || $folder == .* ]]; then
    return 1
  fi
  for base in \
    "${HOME}/.config/omarchy/themes" \
    "${OMARCHY_PATH:-/usr/share/omarchy}/themes" \
    "/usr/share/omarchy/themes"; do
    if [[ -n $sub ]]; then
      if [[ -d "$base/$folder/$sub" ]]; then
        printf '%s\n' "$base/$folder"
        return 0
      fi
    elif [[ -d "$base/$folder" ]]; then
      printf '%s\n' "$base/$folder"
      return 0
    fi
  done
  return 1
}

resolve_backgrounds_dir() {
  local folder=${1:-}
  local sub=${2:-backgrounds}
  local theme_dir
  if [[ -z $folder ]]; then
    if [[ $sub == "backgrounds" ]]; then
      printf '%s\n' "${HOME}/.local/state/omarchy/current/theme/backgrounds"
    else
      printf '%s\n' "${HOME}/.local/state/omarchy/current/theme/${sub}"
    fi
    return 0
  fi
  theme_dir=$(resolve_theme_dir "$folder" "$sub") || return 1
  printf '%s\n' "${theme_dir}/backgrounds"
}

format_theme_name() {
  sed -E 's/(^|-)([a-z])/\1\u\2/g; s/-/ /g' <<<"$1"
}

list_themes() {
  local include_all=${1:-0}
  local folders dir name origin
  folders=$({
    if command -v omarchy-theme-list >/dev/null 2>&1; then
      timeout -k 1 4 omarchy-theme-list --folders 2>/dev/null || true
    fi
    timeout -k 1 3 find "${HOME}/.config/omarchy/themes" -mindepth 1 -maxdepth 1 \( -type d -o -type l \) -printf '%f\n' 2>/dev/null || true
    for base in "${OMARCHY_PATH:-/usr/share/omarchy}/themes" "/usr/share/omarchy/themes"; do
      [[ -d $base ]] || continue
      timeout -k 1 3 find "$base" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' 2>/dev/null || true
    done
  } | sort -u | head -n 300)

  while IFS= read -r folder; do
    [[ -n $folder ]] || continue
    if [[ $include_all -eq 1 ]]; then
      dir=$(resolve_theme_dir "$folder" "backgrounds") || dir=$(resolve_theme_dir "$folder" "") || continue
    else
      dir=$(resolve_theme_dir "$folder" "backgrounds") || continue
    fi
    if [[ -d "${HOME}/.config/omarchy/themes/$folder" ]]; then
      origin="user"
    else
      origin="system"
    fi
    name=$(format_theme_name "$folder")
    printf '%s\t%s\t%s\t%s\n' "$folder" "$name" "$dir" "$origin"
  done <<<"$folders"
}

list_images() {
  local bg_dir
  bg_dir=$(resolve_backgrounds_dir "${1:-}" "backgrounds") || exit 0
  [[ -d $bg_dir ]] || exit 0

  while IFS= read -r path; do
    [[ -n $path ]] || continue
    printf '%s\t%s\n' "$path" "${path##*/}"
  done < <(timeout -k 1 3 find "$bg_dir" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
    -print 2>/dev/null | sort | head -n 300)
}

list_videos() {
  local kind=${1:-intro}
  local folder=${2:-}
  local sub_rel bg_dir sub_dir idx=0

  case $kind in
    loop) sub_rel="backgrounds/loops" ;;
    intro|*) sub_rel="backgrounds/intros" ;;
  esac

  bg_dir=$(resolve_backgrounds_dir "$folder" "$sub_rel") || exit 0

  case $kind in
    loop) sub_dir="${bg_dir}/loops" ;;
    intro|*) sub_dir="${bg_dir}/intros" ;;
  esac
  [[ -d $sub_dir ]] || exit 0

  while IFS= read -r path; do
    [[ -n $path ]] || continue
    printf '%s\t%s\t%s\n' "$idx" "${path##*/}" "$path"
    idx=$((idx + 1))
  done < <(timeout -k 1 3 find "$sub_dir" -maxdepth 1 -type f \
    \( -iname '*.mp4' -o -iname '*.m4v' -o -iname '*.mov' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.avi' \) \
    -print 2>/dev/null | sort | head -n 300)
}

case $cmd in
  list) list_themes 0 ;;
  list-all) list_themes 1 ;;
  images) list_images "${2:-}" ;;
  videos) list_videos "${2:-intro}" "${3:-}" ;;
  *)
    echo "usage: themes.sh list | list-all | images [theme-folder] | videos <intro|loop> [theme-folder]" >&2
    exit 2
    ;;
esac
