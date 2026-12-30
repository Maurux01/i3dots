#!/usr/bin/env bash
# i3dots · muestra estado de batería (click en polybar).
set -euo pipefail

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

bat="$(upower -e 2>/dev/null | grep -m1 BAT || true)"
if [[ -z "$bat" ]]; then
  notify -u low "Batería" "No se detectó batería"
  exit 0
fi

info="$(upower -i "$bat" 2>/dev/null | awk -F: '
  /state|percentage|time to|energy-rate|capacity/ {
    gsub(/^[ \t]+|[ \t]+$/, "", $2); gsub(/^[ \t]+/, "", $1);
    print $1 ": " $2
  }')"
notify -u low "Batería" "${info:-Sin datos}"
