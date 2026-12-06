#!/bin/bash

# Fetch exchange rate JSON for the lock screen currency widget.
# Response size and redirects are bounded to protect shell memory.
# Usage: currency.sh [FROM] [TO]

set -uo pipefail

from=${1:-USD}
to=${2:-BRL}

[[ $from =~ ^[A-Za-z]{3}$ ]] || from=USD
[[ $to =~ ^[A-Za-z]{3}$ ]] || to=BRL

from=${from^^}
to=${to^^}

curl -fsSL --max-time 4 --max-filesize 8192 --max-redirs 2 \
  "https://api.frankfurter.dev/v1/latest?base=${from}&symbols=${to}" 2>/dev/null \
  | head -c 8192
