#!/bin/bash

# Probe PAM fingerprint enrollment for the lock screen.
# Keeps fprintd errors distinguishable from an explicit empty enrollment.

set -uo pipefail

if [[ -f /etc/pam.d/omarchy-lock-fingerprint ]] && command -v fprintd-list >/dev/null 2>&1; then
  LC_ALL=C timeout -k 1 4 fprintd-list "${USER:-}" 2>&1 | head -c 4096
else
  echo no
fi
