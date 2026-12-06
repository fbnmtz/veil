#!/bin/bash

# Resolve the current user's display name and default avatar path.
# Output is single-line KEY=VALUE pairs for QML parsing.

set -uo pipefail

uname=${USER:-$(id -un 2>/dev/null || echo user)}
uname=${uname//$'\n'/}
uname=${uname//$'\r'/}
uname=${uname:0:128}

gecos=$(timeout -k 1 3 getent passwd "$uname" 2>/dev/null | cut -d: -f5 | cut -d, -f1 || true)
gecos=${gecos//$'\n'/}
gecos=${gecos//$'\r'/}
gecos=${gecos:0:256}

avatar=""
for candidate in \
  "${HOME}/.face" \
  "${HOME}/.face.icon" \
  "/var/lib/AccountsService/icons/${uname}"; do
  if [[ -f $candidate && -r $candidate ]]; then
    avatar=$(timeout -k 1 3 readlink -f -- "$candidate" 2>/dev/null || printf '%s' "$candidate")
    break
  fi
done
avatar=${avatar//$'\n'/}
avatar=${avatar//$'\r'/}
avatar=${avatar:0:512}

printf 'username=%s\nfullName=%s\navatarPath=%s\n' "$uname" "$gecos" "$avatar"
