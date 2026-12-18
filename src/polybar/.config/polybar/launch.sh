#!/usr/bin/env bash
# Lanza una sola polybar en el monitor principal (evita duplicados en reload).
set -euo pipefail

pkill -x polybar 2>/dev/null || true
while pgrep -x polybar >/dev/null 2>&1; do
  sleep 0.1
done

LOG="${XDG_CACHE_HOME:-$HOME/.cache}/polybar.log"
mkdir -p -- "$(dirname -- "$LOG")"

monitor=$(xrandr --query 2>/dev/null | awk '/ connected primary/{print $1; exit}')
[[ -n "$monitor" ]] || monitor=$(xrandr --query 2>/dev/null | awk '/ connected/{print $1; exit}')

if [[ -n "$monitor" ]]; then
  MONITOR="$monitor" polybar main >>"$LOG" 2>&1 &
else
  printf 'polybar: no hay monitores conectados; usando detección automática\n' >>"$LOG"
  polybar main >>"$LOG" 2>&1 &
fi
