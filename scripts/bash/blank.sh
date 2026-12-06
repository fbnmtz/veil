#!/bin/bash

# Turn off keyboard backlight and display when the lock screen blanks.

set -uo pipefail

timeout -k 1 4 omarchy-brightness-keyboard off >/dev/null 2>&1 || true
timeout -k 1 4 omarchy-brightness-display off >/dev/null 2>&1 || true
