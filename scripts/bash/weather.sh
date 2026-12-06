#!/bin/bash

# Fetch weather status for either the system location (when omitted) or a
# specific city name for multi-city lock screen weather widgets.
# Usage: weather.sh [CITY]

set -uo pipefail

city=${1:-}
city=$(printf '%s' "$city" | tr -d '\r\n\0' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')

if [[ -z $city ]]; then
  curl() {
    command curl -fsS --proto '=https' --proto-redir '=https' --max-time 4 --max-filesize 8192 --max-redirs 2 "$@" 2>/dev/null | head -c 8192
  }
  export -f curl
  timeout -k 1 6 omarchy-weather-status 2>/dev/null | head -c 160 || true
  exit 0
fi

# Reject shell/URI meta-characters and cap city length to 64 chars.
if [[ ${#city} -gt 64 || $city =~ [\`\$\;\&\|\<\>\?\#\/\\] ]]; then
  exit 1
fi

query=$(jq -rn --arg place "$city" '$place | @uri' 2>/dev/null || true)
[[ -n $query ]] || exit 1

weather=$(curl -fsSL --proto '=https' --proto-redir '=https' --max-time 5 --max-filesize 4096 --max-redirs 2 \
  "https://wttr.in/${query}?format=%t|%w" 2>/dev/null \
  | head -c 256 | tr -d '\r\n' || true)

[[ -n $weather && $weather == *"|"* ]] || exit 1

IFS='|' read -r temperature wind <<< "$weather"
temperature=${temperature#+}
temperature=$(printf '%s' "$temperature" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
wind=$(printf '%s' "$wind" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')

[[ -n $temperature ]] || exit 1

if [[ -n $wind ]]; then
  printf '%s: %s, %s\n' "$city" "$temperature" "$wind"
else
  printf '%s: %s\n' "$city" "$temperature"
fi
