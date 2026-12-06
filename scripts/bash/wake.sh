#!/bin/bash

# Wake the display/input subsystems when the lock screen wakes or unlocks.

set -uo pipefail

exec timeout -k 1 4 omarchy-system-wake
