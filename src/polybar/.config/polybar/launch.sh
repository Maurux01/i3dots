#!/usr/bin/env bash
# Lanza polybar en todos los monitores conectados (evita duplicados en reload).
set -euo pipefail

pkill -x polybar 2>/dev/null || true
while pgrep -x polybar >/dev/null 2>&1; do
  sleep 0.1
done

LOG="${XDG_CACHE_HOME:-$HOME/.cache}/polybar.log"
mkdir -p -- "$(dirname -- "$LOG")"

primary=$(xrandr --query 2>/dev/null | awk '/ connected primary/{print $1; exit}')

for monitor in $(xrandr --query 2>/dev/null | awk '/ connected/{print $1}'); do
  bar=main
  [ "$monitor" = "$primary" ] || bar=secondary
  MONITOR="$monitor" polybar "$bar" >>"$LOG" 2>&1 &
done
