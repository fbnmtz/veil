#!/bin/bash

# Fetch unread notification count cleanly with bounded output.

set -uo pipefail

timeout -k 1 3 omarchy-shell notifications count 2>/dev/null | head -c 64 || true
