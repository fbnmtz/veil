#!/bin/bash

# One cheap snapshot for enabled lock widgets. No sleeps, no network, no writes.
# Usage: stats.sh [comma-separated-enabled-widgets]
# If omitted, collects all metrics; if explicitly empty (""), exits immediately.

set -uo pipefail

if [[ $# -ge 1 ]]; then
  filter=${1}
  [[ -n $filter ]] || exit 0
  filter=",${filter},"
else
  filter="ALL"
fi

want() {
  [[ $filter == "ALL" || $filter == *",$1,"* ]]
}

if want cpu || want memory || want memoryUsed; then
  snapshot=$(timeout -k 1 3 omarchy-system-stats --bar-widget 2>/dev/null | head -c 65536 || true)
  cpu_idle=$(printf '%s\n' "$snapshot" | awk -F'\t' '$1 == "cpu" { print $2; exit }')
  cpu_total=$(printf '%s\n' "$snapshot" | awk -F'\t' '$1 == "cpu" { print $3; exit }')
  memory=$(printf '%s\n' "$snapshot" | awk -F'\t' '$1 == "memory" { print $2; exit }')
  [[ -n $cpu_idle ]] || cpu_idle=0
  [[ -n $cpu_total ]] || cpu_total=0
  [[ -n $memory ]] || memory=0
  printf 'cpu_idle=%s\ncpu_total=%s\nmemory=%s\n' "$cpu_idle" "$cpu_total" "$memory"
fi

if want disk || want diskFree; then
  if want disk; then
    disk=$(timeout -k 1 3 df -P / 2>/dev/null | awk 'NR == 2 { gsub(/%/, "", $5); print $5 }' || true)
    [[ -n $disk ]] || disk=0
    printf 'disk=%s\n' "$disk"
  fi
  if want diskFree; then
    disk_free=$(timeout -k 1 3 df -PB1 / 2>/dev/null | awk 'NR == 2 { print $4 }' || true)
    [[ -n $disk_free ]] || disk_free=0
    printf 'diskFree=%s\n' "$disk_free"
  fi
fi

if want uptime; then
  uptime=$(awk '{ print $1; exit }' /proc/uptime 2>/dev/null || true)
  [[ -n $uptime ]] || uptime=0
  printf 'uptime=%s\n' "$uptime"
fi

if want hostname; then
  host=$(timeout -k 1 2 hostname -s 2>/dev/null || true)
  [[ -n $host ]] || host=$(uname -n 2>/dev/null || true)
  [[ -n $host ]] || host=local
  printf 'hostname=%s\n' "${host:0:128}"
fi

if want load; then
  read -r load1 load5 load15 _ < <(awk '{ gsub(/,/, "."); print $1, $2, $3; exit }' /proc/loadavg 2>/dev/null || true)
  [[ -n ${load1:-} ]] || load1=0
  [[ -n ${load5:-} ]] || load5=0
  [[ -n ${load15:-} ]] || load15=0
  cpu_cores=$(timeout -k 1 2 nproc 2>/dev/null || true)
  [[ -n $cpu_cores && $cpu_cores -gt 0 ]] || cpu_cores=1
  printf 'load=%s\nload5=%s\nload15=%s\ncpuCores=%s\n' "$load1" "$load5" "$load15" "$cpu_cores"
fi

if want memoryUsed; then
  mem_total=$(awk '/^MemTotal:/ { print $2; exit }' /proc/meminfo 2>/dev/null || true)
  mem_avail=$(awk '/^MemAvailable:/ { print $2; exit }' /proc/meminfo 2>/dev/null || true)
  [[ -n $mem_total ]] || mem_total=0
  [[ -n $mem_avail ]] || mem_avail=0
  printf 'memTotal=%s\nmemAvail=%s\n' "$mem_total" "$mem_avail"
fi

if want network; then
  net=$(awk -F: '
    NR > 2 && $1 !~ /lo/ {
      gsub(/^ +| +$/, "", $2)
      split($2, f, / +/)
      rx += f[1]
      tx += f[9]
    }
    END { printf "%s %s", rx+0, tx+0 }
  ' /proc/net/dev 2>/dev/null || true)
  net_rx=${net%% *}
  net_tx=${net##* }
  [[ -n $net_rx ]] || net_rx=0
  [[ -n $net_tx ]] || net_tx=0
  printf 'netRx=%s\nnetTx=%s\n' "$net_rx" "$net_tx"
fi

if want ip; then
  address=$(timeout -k 1 2 ip -j route get 1.1.1.1 2>/dev/null | head -c 65536 | jq -r '.[0].prefsrc // empty' 2>/dev/null | head -c 255 || true)
  printf 'ip=%s\n' "$address"
fi
