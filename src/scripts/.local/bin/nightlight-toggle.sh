#!/usr/bin/env bash
# i3dots · filtro de luz nocturna simple con xrandr (sin compositor).
set -euo pipefail

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/i3dots"
state_file="$state_dir/nightlight"
mkdir -p -- "$state_dir"

notify() {
  if command -v notify-send >/dev/null 2>&1; then command notify-send "$@" 2>/dev/null || true
  elif command -v dunstify >/dev/null 2>&1; then command dunstify "$@" 2>/dev/null || true
  fi
}

outputs=()
while IFS= read -r line; do outputs+=("$line"); done < <(xrandr --query 2>/dev/null | awk '/ connected/{print $1}')

if (( ${#outputs[@]} == 0 )); then
  notify -u low "Night light" "No se detectaron pantallas"
  exit 1
fi

if [[ -f "$state_file" ]]; then
  rm -f -- "$state_file"
  for o in "${outputs[@]}"; do xrandr --output "$o" --gamma 1:1:1 --brightness 1.0 2>/dev/null || true; done
  notify -u low "Night light" "Desactivado"
else
  printf 'on\n' > "$state_file"
  for o in "${outputs[@]}"; do xrandr --output "$o" --gamma 1.0:0.90:0.80 --brightness 0.95 2>/dev/null || true; done
  notify -u low "Night light" "Activado (tono cálido)"
fi
