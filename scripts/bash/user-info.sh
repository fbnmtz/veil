#!/bin/bash

# Resolve the current user's display name and default avatar path.
# Output is single-line KEY=VALUE pairs for QML parsing.

set -uo pipefail

uname=${USER:-$(id -un 2>/dev/null || echo user)}
uname=${uname//$'\n'/}
uname=${uname//$'\r'/}

gecos=$(getent passwd "$uname" 2>/dev/null | cut -d: -f5 | cut -d, -f1 || true)
gecos=${gecos//$'\n'/}
gecos=${gecos//$'\r'/}

avatar=""
for candidate in \
  "${HOME}/.face" \
  "${HOME}/.face.icon" \
  "/var/lib/AccountsService/icons/${uname}"; do
  if [[ -f $candidate && -r $candidate ]]; then
    avatar=$(readlink -f -- "$candidate" 2>/dev/null || printf '%s' "$candidate")
    break
  fi
done
avatar=${avatar//$'\n'/}
avatar=${avatar//$'\r'/}

printf 'username=%s\nfullName=%s\navatarPath=%s\n' "$uname" "$gecos" "$avatar"
