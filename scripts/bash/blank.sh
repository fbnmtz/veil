#!/bin/bash

# Turn off keyboard backlight and display when the lock screen blanks.

set -uo pipefail

omarchy-brightness-keyboard off
omarchy-brightness-display off
