#!/bin/bash

# Check whether an orphaned session lock is active from a prior shell.
# $PPID is the parent shell process so the helper skips the running shell.

set -uo pipefail

exec omarchy-hyprland-session-lock-stranded "$PPID"
