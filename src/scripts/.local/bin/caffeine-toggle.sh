#!/usr/bin/env bash
# i3dots · modo café: evita suspensión/bloqueo de pantalla (X11).
set -euo pipefail

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots"
state_file="$state_dir/caffeine"
mkdir -p -- "$state_dir"

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

if [[ -f "$state_file" ]]; then
  rm -f -- "$state_file"
  xset s on +dpms 2>/dev/null || true
  xset s 600 600 2>/dev/null || true
  notify -u low "Modo café" "Desactivado (ahorro de energía normal)"
else
  printf 'on\n' > "$state_file"
  xset s off -dpms 2>/dev/null || true
  notify -u low "Modo café" "Activado (pantalla sin suspensión automática)"
fi
