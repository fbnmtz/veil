#!/bin/bash

# Wake the display/input subsystems when the lock screen wakes or unlocks.

set -uo pipefail

exec omarchy-system-wake
