#!/bin/bash

# One cheap snapshot for the lock widgets. No sleeps, no network, no writes.
# `omarchy-system-stats --bar-widget` gives cumulative CPU counters and memory
# percent in a single pass over /proc; QML computes the CPU delta.

set -uo pipefail

# Bound every external capture: this runs from the lock-screen shell, where an
# unexpectedly large response would otherwise be buffered in memory first.
snapshot=$(omarchy-system-stats --bar-widget 2>/dev/null | head -c 65536)

cpu_idle=$(printf '%s\n' "$snapshot" | awk -F'\t' '$1 == "cpu" { print $2; exit }')
cpu_total=$(printf '%s\n' "$snapshot" | awk -F'\t' '$1 == "cpu" { print $3; exit }')
memory=$(printf '%s\n' "$snapshot" | awk -F'\t' '$1 == "memory" { print $2; exit }')

[[ -n $cpu_idle ]] || cpu_idle=0
[[ -n $cpu_total ]] || cpu_total=0
[[ -n $memory ]] || memory=0

disk=$(df -P / 2>/dev/null | awk 'NR == 2 { gsub(/%/, "", $5); print $5 }')
[[ -n $disk ]] || disk=0

uptime=$(awk '{ print $1; exit }' /proc/uptime 2>/dev/null)
[[ -n $uptime ]] || uptime=0

host=$(hostname -s 2>/dev/null)
[[ -n $host ]] || host=$(uname -n 2>/dev/null)
[[ -n $host ]] || host=local

load1=$(awk '{ gsub(/,/, "."); print $1; exit }' /proc/loadavg 2>/dev/null)
[[ -n $load1 ]] || load1=0

disk_free=$(df -PB1 / 2>/dev/null | awk 'NR == 2 { print $4 }')
[[ -n $disk_free ]] || disk_free=0

mem_total=$(awk '/^MemTotal:/ { print $2; exit }' /proc/meminfo 2>/dev/null)
mem_avail=$(awk '/^MemAvailable:/ { print $2; exit }' /proc/meminfo 2>/dev/null)
[[ -n $mem_total ]] || mem_total=0
[[ -n $mem_avail ]] || mem_avail=0

# Cumulative interface counters; QML turns the 2 s delta into a rate. Skip lo.
net=$(awk -F: '
  NR > 2 && $1 !~ /lo/ {
    gsub(/^ +| +$/, "", $2)
    split($2, f, / +/)
    rx += f[1]
    tx += f[9]
  }
  END { printf "%s %s", rx+0, tx+0 }
' /proc/net/dev 2>/dev/null)
net_rx=${net%% *}
net_tx=${net##* }
[[ -n $net_rx ]] || net_rx=0
[[ -n $net_tx ]] || net_tx=0

# Optional: only shown when the user explicitly enables the `ip` widget.
address=$(ip -j route get 1.1.1.1 2>/dev/null | head -c 65536 | jq -r '.[0].prefsrc // empty' 2>/dev/null | head -c 255)

printf 'cpu_idle=%s\ncpu_total=%s\nmemory=%s\ndisk=%s\nuptime=%s\nip=%s\n' \
  "$cpu_idle" "$cpu_total" "$memory" "$disk" "$uptime" "$address"
printf 'hostname=%s\nload=%s\ndiskFree=%s\nmemTotal=%s\nmemAvail=%s\nnetRx=%s\nnetTx=%s\n' \
  "$host" "$load1" "$disk_free" "$mem_total" "$mem_avail" "$net_rx" "$net_tx"
