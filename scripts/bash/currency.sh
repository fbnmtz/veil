#!/bin/bash

# Fetch fiat or cryptocurrency exchange rate JSON for the lock screen currency widget.
# Normalizes all providers into Frankfurter-compatible JSON:
#   {"amount":1.0,"base":"FROM","date":"YYYY-MM-DD","rates":{"TO":<rate>}}
# Usage: currency.sh [FROM] [TO]

set -uo pipefail

from=${1:-USD}
to=${2:-BRL}

[[ $from =~ ^[A-Za-z0-9]{2,8}$ ]] || from=USD
[[ $to =~ ^[A-Za-z0-9]{2,8}$ ]] || to=BRL

from=${from^^}
to=${to^^}
today=$(date +%Y-%m-%d)

if [[ $from == "$to" ]]; then
  jq -cn --arg base "$from" --arg to "$to" --arg date "$today" \
    '{amount: 1.0, base: $base, date: $date, rates: {($to): 1}}'
  exit 0
fi

# Prefer Frankfurter (ECB) for 3-letter fiat pairs; if a code is crypto or unsupported,
# fall through cleanly to Coinbase Spot and Kraken Public Ticker.
if [[ $from =~ ^[A-Z]{3}$ && $to =~ ^[A-Z]{3}$ ]]; then
  resp=$(curl -fsSL --proto '=https' --proto-redir '=https' --max-time 4 --max-filesize 16384 --max-redirs 2 \
    "https://api.frankfurter.dev/v1/latest?base=${from}&symbols=${to}" 2>/dev/null \
    | head -c 16384 || true)
  if [[ -n $resp ]] && jq -e --arg to "$to" '.rates[$to] | numbers' <<<"$resp" >/dev/null 2>&1; then
    printf '%s\n' "$resp"
    exit 0
  fi
fi

# Coinbase Spot API covers most crypto-fiat, fiat-crypto, and crypto-crypto pairs.
cb_resp=$(curl -fsSL --proto '=https' --proto-redir '=https' --max-time 4 --max-filesize 16384 --max-redirs 2 \
  "https://api.coinbase.com/v2/prices/${from}-${to}/spot" 2>/dev/null \
  | head -c 16384 || true)
if [[ -n $cb_resp ]]; then
  amount=$(jq -r '.data.amount // empty' <<<"$cb_resp" 2>/dev/null || true)
  if [[ $amount =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    jq -cn --arg base "$from" --arg to "$to" --arg date "$today" --argjson rate "$amount" \
      '{amount: 1.0, base: $base, date: $date, rates: {($to): $rate}}'
    exit 0
  fi
fi

# Fallback: Kraken Public Ticker for coins not listed on Coinbase (e.g. XMR).
kr_resp=$(curl -fsSL --proto '=https' --proto-redir '=https' --max-time 4 --max-filesize 16384 --max-redirs 2 \
  "https://api.kraken.com/0/public/Ticker?pair=${from}${to}" 2>/dev/null \
  | head -c 16384 || true)
if [[ -n $kr_resp ]]; then
  amount=$(jq -r 'if (.error | length) == 0 then (.result | to_entries[0].value.c[0] // empty) else empty end' <<<"$kr_resp" 2>/dev/null || true)
  if [[ $amount =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    jq -cn --arg base "$from" --arg to "$to" --arg date "$today" --argjson rate "$amount" \
      '{amount: 1.0, base: $base, date: $date, rates: {($to): $rate}}'
    exit 0
  fi
fi

exit 1
